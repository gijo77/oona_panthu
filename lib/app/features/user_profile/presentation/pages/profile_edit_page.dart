import 'dart:developer';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/result/result.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../infra/providers/user_profile_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../widgets/player_role_selector.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Entry — loads existing profile then hands off to the form
// ─────────────────────────────────────────────────────────────────────────────

class ProfileEditPage extends ConsumerWidget {
  const ProfileEditPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final profileAsync = ref.watch(userProfileProvider(user.uid));
    return profileAsync.when(
      loading: () => const _LoadingScaffold(),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error loading profile: $e')),
      ),
      data: (UserProfileEntity? profile) => _EditForm(existingProfile: profile, uid: user.uid),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Edit form (StatefulWidget so controllers persist across rebuilds)
// ─────────────────────────────────────────────────────────────────────────────

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.existingProfile, required this.uid});
  final UserProfileEntity? existingProfile;
  final String uid;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameFocus = FocusNode();
  final _mobileFocus = FocusNode();
  final _locationFocus = FocusNode();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _locationCtrl;

  bool _loading = false;
  PlayerRole _role = PlayerRole.allRounder;
  bool _saved = false;
  String? _error;
  int _activeField = -1;

  // Avatar state
  /// URL after a successful upload (not yet persisted to Firestore).
  String? _pendingAvatarUrl;
  bool _avatarUploading = false;

  // Stagger-in animation
  late final AnimationController _staggerCtrl;
  late final List<Animation<double>> _fades;
  late final List<Animation<Offset>> _slides;

  // Shimmer on save button
  late final AnimationController _shimmerCtrl;

  // Avatar scale pulse
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();

    // Pre-fill from existing profile
    _nameCtrl = TextEditingController(
        text: widget.existingProfile?.playerName ?? '');
    _mobileCtrl = TextEditingController(
        text: widget.existingProfile?.mobileNumber ?? '');
    _locationCtrl = TextEditingController(
        text: widget.existingProfile?.location ?? '');
    _role = widget.existingProfile?.role ?? PlayerRole.allRounder;

    // ── Stagger ─────────────────────────────────────────────
    _staggerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fades = List.generate(4, (i) {
      final s = i * 0.16;
      final e = (s + 0.35).clamp(0.0, 1.0);
      return CurvedAnimation(
          parent: _staggerCtrl, curve: Interval(s, e, curve: Curves.easeOut));
    });
    _slides = List.generate(4, (i) {
      final s = i * 0.16;
      final e = (s + 0.35).clamp(0.0, 1.0);
      return Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
          .animate(CurvedAnimation(
              parent: _staggerCtrl,
              curve: Interval(s, e, curve: Curves.easeOutCubic)));
    });

    // ── Shimmer ──────────────────────────────────────────────
    _shimmerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat();

    // ── Avatar pulse ─────────────────────────────────────────
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.97, end: 1.03)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Focus listeners
    _nameFocus.addListener(() => _onFocus(0, _nameFocus));
    _mobileFocus.addListener(() => _onFocus(1, _mobileFocus));
    _locationFocus.addListener(() => _onFocus(2, _locationFocus));

    WidgetsBinding.instance
        .addPostFrameCallback((_) => _staggerCtrl.forward());
  }

  void _onFocus(int index, FocusNode node) {
    if (node.hasFocus) {
      setState(() => _activeField = index);
    } else if (_activeField == index) {
      setState(() => _activeField = -1);
    }
  }

  @override
  void dispose() {
    _staggerCtrl.dispose();
    _shimmerCtrl.dispose();
    _pulseCtrl.dispose();
    _nameFocus.dispose();
    _mobileFocus.dispose();
    _locationFocus.dispose();
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  String get _initials {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return '?';
    final parts =
        name.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.substring(0, math.min(2, name.length)).toUpperCase();
  }

  bool get _isDirty {
    final p = widget.existingProfile;
    if (p == null) return true;
    if (_pendingAvatarUrl != null) return true;
    return _nameCtrl.text.trim() != p.playerName ||
        _mobileCtrl.text.trim() != p.mobileNumber ||
        _locationCtrl.text.trim() != p.location ||
        _role != p.role;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _loading = true;
      _saved = false;
    });

    final profile = UserProfileEntity(
      uid: widget.uid,
      playerName: _nameCtrl.text.trim(),
      mobileNumber: _mobileCtrl.text.trim(),
      location: _locationCtrl.text.trim(),
      avatarUrl: _pendingAvatarUrl ?? widget.existingProfile?.avatarUrl,
      createdAt: widget.existingProfile?.createdAt, // preserve original date
      role: _role,
    );

    final result =
        await ref.read(userProfileRepositoryProvider).saveProfile(profile);

    if (!mounted) return;
    setState(() => _loading = false);

    switch (result) {
      case Success():
        setState(() => _saved = true);
        // Invalidate so home page / other consumers see fresh data
        ref.invalidate(userProfileProvider(widget.uid));
        ref.invalidate(profileExistsProvider(widget.uid));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 18),
                SizedBox(width: 10),
                Text('Profile updated successfully!',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 400));
        if (mounted) context.pop();
      case Failure(:final message):
        setState(() => _error = message);
    }
  }

  Future<void> _pickAvatar() async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        // maxWidth: 512,
        // maxHeight: 512,
        // imageQuality: 85,
      );
    } on PlatformException catch (e) {
      // Handles channel-error on simulator or permission denial
      if (!mounted) return;
      setState(() => _error = 'Could not open photo library: ${e.message}');
      log('$_error');
      return;
    }
    if (file == null) return; // user cancelled

    setState(() => _avatarUploading = true);
    final bytes = await file.readAsBytes();

    final result = await ref
        .read(userProfileRepositoryProvider)
        .uploadAvatar(uid: widget.uid, bytes: bytes);

    if (!mounted) return;
    switch (result) {
      case Success(:final data):
        setState(() {
          _pendingAvatarUrl = data;
          _avatarUploading = false;
        });
      case Failure(:final message):
        setState(() {
          _error = message;
          _avatarUploading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: Stack(
        children: [
          // ── Background circles ───────────────────────────────
          Positioned(
              top: -60, right: -50,
              child: _Circle(size: 180, opacity: 0.07)),
          Positioned(
              top: 80, left: -60,
              child: _Circle(size: 140, opacity: 0.05)),
          Positioned(
              bottom: 100, right: -30,
              child: _Circle(size: 110, opacity: 0.04)),

          // ── Main content ─────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // ── Gradient header ──────────────────────────────
                BroadcastHeader(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 42),
                  child: Column(
                    children: [
                      // Nav row
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => context.pop(),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.arrow_back_rounded,
                                  color: Colors.white, size: 20),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.editProfile,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  l.editProfileSubtitle,
                                  style: TextStyle(
                                    color:
                                        Colors.white.withValues(alpha: 0.65),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Tappable avatar in header
                          GestureDetector(
                            onTap: _avatarUploading ? null : _pickAvatar,
                            child: ScaleTransition(
                              scale: _pulseAnim,
                              child: _AvatarCircle(
                                size: 52,
                                avatarUrl: _pendingAvatarUrl ??
                                    widget.existingProfile?.avatarUrl,
                                initials: _initials,
                                uploading: _avatarUploading,
                                showEditBadge: true,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // ── Change indicator ────────────────────────
                      if (widget.existingProfile != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 300),
                            opacity: _isDirty ? 1.0 : 0.0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color:
                                        Colors.white.withValues(alpha: 0.25)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.edit_rounded,
                                      size: 12,
                                      color: Colors.white.withValues(alpha: 0.9)),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Unsaved changes',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Scrollable form ──────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Stats card ────────────────────────────
                        _StatsCard(uid: widget.uid),
                        const SizedBox(height: 16),

                        // Error banner
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (c, a) =>
                              SizeTransition(sizeFactor: a, child: c),
                          child: _error != null
                              ? _ErrorBanner(
                                  key: const ValueKey('err'),
                                  message: _error!)
                              : const SizedBox.shrink(key: ValueKey('no-err')),
                        ),

                        // ── Info card (last updated) ───────────────
                        if (widget.existingProfile?.createdAt != null)
                          FadeTransition(
                            opacity: _fades[0],
                            child: SlideTransition(
                              position: _slides[0],
                              child: _InfoCard(
                                  profile: widget.existingProfile!),
                            ),
                          ),

                        const SizedBox(height: 20),

                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              // Name
                              FadeTransition(
                                opacity: _fades[1],
                                child: SlideTransition(
                                  position: _slides[1],
                                  child: _FieldCard(
                                    isActive: _activeField == 0,
                                    icon: Icons.person_rounded,
                                    label: l.playerNameLabel,
                                    child: TextFormField(
                                      controller: _nameCtrl,
                                      focusNode: _nameFocus,
                                      decoration: _fieldDecoration(
                                          l.playerNameHint),
                                      style: _fieldTextStyle,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) => setState(() {}),
                                      onFieldSubmitted: (_) =>
                                          FocusScope.of(context)
                                              .requestFocus(_mobileFocus),
                                      validator: (v) =>
                                          (v == null || v.trim().isEmpty)
                                              ? l.enterPlayerName
                                              : null,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              // Mobile
                              FadeTransition(
                                opacity: _fades[2],
                                child: SlideTransition(
                                  position: _slides[2],
                                  child: _FieldCard(
                                    isActive: _activeField == 1,
                                    icon: Icons.phone_rounded,
                                    label: l.mobileNumberLabel,
                                    prefix: _CountryPrefix(),
                                    child: TextFormField(
                                      controller: _mobileCtrl,
                                      focusNode: _mobileFocus,
                                      decoration: _fieldDecoration(
                                          l.mobileNumberHint),
                                      style: _fieldTextStyle.copyWith(
                                          letterSpacing: 1.2),
                                      keyboardType: TextInputType.phone,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(10),
                                      ],
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) =>
                                          FocusScope.of(context)
                                              .requestFocus(_locationFocus),
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) {
                                          return l.enterValidMobile;
                                        }
                                        if (v.trim().length != 10) {
                                          return l.enterValidMobile;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),

                              // Location
                              FadeTransition(
                                opacity: _fades[3],
                                child: SlideTransition(
                                  position: _slides[3],
                                  child: _FieldCard(
                                    isActive: _activeField == 2,
                                    icon: Icons.location_on_rounded,
                                    label: l.locationLabel,
                                    child: TextFormField(
                                      controller: _locationCtrl,
                                      focusNode: _locationFocus,
                                      decoration:
                                          _fieldDecoration(l.locationHint),
                                      style: _fieldTextStyle,
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _save(),
                                      validator: (v) =>
                                          (v == null || v.trim().isEmpty)
                                              ? l.enterLocation
                                              : null,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 14),
                              PlayerRoleSelector(
                                value: _role,
                                onChanged: (r) => setState(() => _role = r),
                              ),

                              SizedBox(height: size.height * 0.04),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Sticky save bar ──────────────────────────────
                Container(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    12,
                    24,
                    MediaQuery.paddingOf(context).bottom + 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.bgLight,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: _SaveButton(
                    loading: _loading,
                    saved: _saved,
                    isDirty: _isDirty,
                    shimmerCtrl: _shimmerCtrl,
                    label: l.saveChanges,
                    onTap: _loading ? null : _save,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile info card (shows current values as context)
// ─────────────────────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.profile});
  final UserProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded,
              size: 16, color: AppTheme.primary.withValues(alpha: 0.7)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Editing profile for ${profile.playerName}',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.primary.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Save button with shimmer + saved checkmark state
// ─────────────────────────────────────────────────────────────────────────────

class _SaveButton extends StatefulWidget {
  const _SaveButton({
    required this.loading,
    required this.saved,
    required this.isDirty,
    required this.shimmerCtrl,
    required this.label,
    required this.onTap,
  });
  final bool loading;
  final bool saved;
  final bool isDirty;
  final AnimationController shimmerCtrl;
  final String label;
  final VoidCallback? onTap;

  @override
  State<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<_SaveButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 80));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.loading && widget.isDirty;
    return GestureDetector(
      onTap: enabled ? widget.onTap : null,
      onTapDown: enabled ? (_) => _pressCtrl.forward() : null,
      onTapUp: enabled ? (_) => _pressCtrl.reverse() : null,
      onTapCancel: enabled ? () => _pressCtrl.reverse() : null,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressCtrl, widget.shimmerCtrl]),
        builder: (_, __) => Transform.scale(
          scale: 1.0 - _pressCtrl.value * 0.02,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: !enabled
                    ? [
                        AppTheme.primary.withValues(alpha: 0.4),
                        AppTheme.primaryMid.withValues(alpha: 0.4),
                      ]
                    : [AppTheme.primary, AppTheme.primaryMid],
              ),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : [],
            ),
            child: Stack(
              children: [
                // Shimmer
                if (enabled)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AnimatedBuilder(
                      animation: widget.shimmerCtrl,
                      builder: (_, __) {
                        final p = widget.shimmerCtrl.value;
                        return ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (rect) => LinearGradient(
                            begin: Alignment(p * 3 - 1.5, 0),
                            end: Alignment(p * 3 - 0.5, 0),
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0.18),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ).createShader(rect),
                          child: Container(color: Colors.white),
                        );
                      },
                    ),
                  ),
                // Label
                Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (c, a) => FadeTransition(
                        opacity: a,
                        child: ScaleTransition(scale: a, child: c)),
                    child: widget.loading
                        ? const _LoadingDots(key: ValueKey('dots'))
                        : Row(
                            key: const ValueKey('label'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.saved
                                    ? Icons.check_rounded
                                    : Icons.save_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                widget.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small reusable widgets (self-contained for this page)
// ─────────────────────────────────────────────────────────────────────────────

InputDecoration _fieldDecoration(String hint) => InputDecoration(
      hintText: hint,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      fillColor: Colors.transparent,
      hintStyle: TextStyle(color: AppTheme.faint, fontSize: 15),
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
    );

TextStyle get _fieldTextStyle => TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: AppTheme.ink,
    );

// ─────────────────────────────────────────────────────────────────────────────
// Avatar circle — shows photo, initials fallback, upload spinner + edit badge
// ─────────────────────────────────────────────────────────────────────────────

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({
    required this.size,
    required this.initials,
    this.avatarUrl,
    this.uploading = false,
    this.showEditBadge = false,
  });

  final double size;
  final String initials;
  final String? avatarUrl;
  final bool uploading;
  final bool showEditBadge;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Main circle
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: ClipOval(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: uploading
                  ? Container(
                      key: const ValueKey('loading'),
                      color: Colors.white.withValues(alpha: 0.15),
                      child: Center(
                        child: SizedBox(
                          width: size * 0.38,
                          height: size * 0.38,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                    )
                  : avatarUrl != null
                      ? Image.network(
                          avatarUrl!,
                          key: ValueKey(avatarUrl),
                          width: size,
                          height: size,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _InitialsCircle(
                            size: size,
                            initials: initials,
                          ),
                          loadingBuilder: (_, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              color: Colors.white.withValues(alpha: 0.15),
                              child: Center(
                                child: SizedBox(
                                  width: size * 0.38,
                                  height: size * 0.38,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    value: progress.cumulativeBytesLoaded /
                                        (progress.expectedTotalBytes ?? 1),
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      : _InitialsCircle(
                          key: const ValueKey('initials'),
                          size: size,
                          initials: initials,
                        ),
            ),
          ),
        ),

        // Camera edit badge
        if (showEditBadge)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                size: 12,
                color: AppTheme.primary,
              ),
            ),
          ),
      ],
    );
  }
}

class _InitialsCircle extends StatelessWidget {
  const _InitialsCircle({super.key, required this.size, required this.initials});
  final double size;
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: Colors.white.withValues(alpha: 0.15),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.32,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _FieldCard extends StatelessWidget {
  const _FieldCard({
    required this.isActive,
    required this.icon,
    required this.label,
    required this.child,
    this.prefix,
  });
  final bool isActive;
  final IconData icon;
  final String label;
  final Widget child;
  final Widget? prefix;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isActive
              ? AppTheme.primary.withValues(alpha: 0.6)
              : Colors.transparent,
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: isActive
                ? AppTheme.primary.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: isActive ? 20 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.primary.withValues(alpha: 0.12)
                      : AppTheme.bgLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon,
                    size: 16,
                    color: isActive
                        ? AppTheme.primary
                        : AppTheme.muted),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color:
                      isActive ? AppTheme.primary : AppTheme.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          if (prefix != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                prefix!,
                const SizedBox(width: 6),
                Expanded(child: child),
              ],
            )
          else
            child,
        ],
      ),
    );
  }
}

class _CountryPrefix extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.bgLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🇮🇳', style: TextStyle(fontSize: 14)),
          SizedBox(width: 5),
          Text(
            '+91',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.dangerTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: Colors.redAccent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, this.opacity = 0.08});
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.primary.withValues(alpha: opacity),
      ),
    );
  }
}

class _LoadingDots extends StatefulWidget {
  const _LoadingDots({super.key});

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with TickerProviderStateMixin {
  final List<AnimationController> _ctrls = [];
  final List<Animation<double>> _anims = [];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 3; i++) {
      final ctrl = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 600));
      final anim = Tween<double>(begin: 0, end: -8).animate(
          CurvedAnimation(parent: ctrl, curve: Curves.easeInOut));
      _ctrls.add(ctrl);
      _anims.add(anim);
      Future.delayed(Duration(milliseconds: i * 150),
          () { if (mounted) ctrl.repeat(reverse: true); });
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _anims[i],
          builder: (_, __) => Transform.translate(
            offset: Offset(0, _anims[i].value),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  color: AppTheme.surface, shape: BoxShape.circle),
            ),
          ),
        );
      }),
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: Center(child: CircularProgressIndicator(color: AppTheme.primary)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats card (P2-03) — shown in profile edit page above form fields
// ─────────────────────────────────────────────────────────────────────────────

class _StatsCard extends ConsumerWidget {
  const _StatsCard({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final statsAsync = ref.watch(playerStatsProvider(uid));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded,
                  size: 16, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(
                l.myStats,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          statsAsync.when(
            loading: () => AppShimmer(
              child: Row(
                children: List.generate(
                  4,
                  (_) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ShimmerBox(width: null, height: 52, radius: 12),
                    ),
                  ),
                ),
              ),
            ),
            error: (_, __) => const SizedBox.shrink(),
            data: (stats) {
              if (stats.matchesPlayed == 0) {
                return Center(
                  child: Text(
                    l.noMatchesYet2,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.muted,
                    ),
                  ),
                );
              }
              return Row(
                children: [
                  _StatBox(label: l.matchesPlayed, value: '${stats.matchesPlayed}'),
                  _StatBox(label: l.won, value: '${stats.matchesWon}'),
                  _StatBox(
                    label: l.winRate,
                    value: '${stats.winRate.toStringAsFixed(0)}%',
                  ),
                  _StatBox(label: l.pointsFor, value: '${stats.totalPointsFor}'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
