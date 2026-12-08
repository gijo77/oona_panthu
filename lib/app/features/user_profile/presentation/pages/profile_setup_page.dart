import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result/result.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../infra/providers/user_profile_providers.dart';
import '../widgets/player_role_selector.dart';

class ProfileSetupPage extends ConsumerStatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  ConsumerState<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends ConsumerState<ProfileSetupPage>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameFocus = FocusNode();
  final _mobileFocus = FocusNode();
  final _locationFocus = FocusNode();

  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();

  bool _loading = false;
  PlayerRole _role = PlayerRole.allRounder;
  String? _error;

  // Stagger animations
  late final AnimationController _staggerCtrl;
  late final List<Animation<double>> _fieldFades;
  late final List<Animation<Offset>> _fieldSlides;

  // Avatar pulse
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  // Button shimmer
  late final AnimationController _shimmerCtrl;

  // Active field tracker for floating card glow
  int _activeField = -1;

  @override
  void initState() {
    super.initState();

    // ── Stagger ────────────────────────────────────────────
    _staggerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fieldFades = List.generate(4, (i) {
      final start = i * 0.18;
      final end = (start + 0.35).clamp(0.0, 1.0);
      return CurvedAnimation(
        parent: _staggerCtrl,
        curve: Interval(start, end, curve: Curves.easeOut),
      );
    });
    _fieldSlides = List.generate(4, (i) {
      final start = i * 0.18;
      final end = (start + 0.35).clamp(0.0, 1.0);
      return Tween<Offset>(
        begin: const Offset(0, 0.4),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: _staggerCtrl,
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      ));
    });

    // ── Avatar pulse ───────────────────────────────────────
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.97, end: 1.03).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    // ── Button shimmer ─────────────────────────────────────
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    // ── Focus listeners ────────────────────────────────────
    _nameFocus.addListener(() => _onFocusChange(0, _nameFocus));
    _mobileFocus.addListener(() => _onFocusChange(1, _mobileFocus));
    _locationFocus.addListener(() => _onFocusChange(2, _locationFocus));

    // Start stagger after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _staggerCtrl.forward();
    });
  }

  void _onFocusChange(int index, FocusNode node) {
    if (node.hasFocus) {
      setState(() => _activeField = index);
    } else if (_activeField == index) {
      setState(() => _activeField = -1);
    }
  }

  @override
  void dispose() {
    _staggerCtrl.dispose();
    _pulseCtrl.dispose();
    _shimmerCtrl.dispose();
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
    final parts = name.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, math.min(2, name.length)).toUpperCase();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _error = null;
      _loading = true;
    });

    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() {
        _loading = false;
        _error = 'Session expired. Please sign in again.';
      });
      return;
    }

    final profile = UserProfileEntity(
      uid: user.uid,
      playerName: _nameCtrl.text.trim(),
      mobileNumber: _mobileCtrl.text.trim(),
      location: _locationCtrl.text.trim(),
      createdAt: DateTime.now(),
      role: _role,
    );

    final result =
        await ref.read(userProfileRepositoryProvider).saveProfile(profile);

    if (!mounted) return;
    setState(() => _loading = false);

    switch (result) {
      case Success():
        if (mounted) context.go('/home');
      case Failure(:final message):
        setState(() => _error = message);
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
          // ── Background decoration ──────────────────────────
          Positioned(
            top: -80,
            right: -60,
            child: _GreenCircle(size: 220),
          ),
          Positioned(
            top: 60,
            left: -80,
            child: _GreenCircle(size: 160, opacity: 0.06),
          ),
          Positioned(
            bottom: 120,
            right: -40,
            child: _GreenCircle(size: 120, opacity: 0.05),
          ),

          // ── Content ────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                    child: Column(
                      children: [
                        // Avatar
                        FadeTransition(
                          opacity: _fieldFades[0],
                          child: SlideTransition(
                            position: _fieldSlides[0],
                            child: _AvatarSection(
                              initials: _initials,
                              pulseAnim: _pulseAnim,
                              nameCtrl: _nameCtrl,
                              onChanged: () => setState(() {}),
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Title
                        FadeTransition(
                          opacity: _fieldFades[0],
                          child: SlideTransition(
                            position: _fieldSlides[0],
                            child: Column(
                              children: [
                                Text(
                                  l.profileSetupTitle,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.ink,
                                    letterSpacing: 0.2,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l.profileSetupSubtitle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.muted,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Error banner
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, anim) => SizeTransition(
                              sizeFactor: anim, child: child),
                          child: _error != null
                              ? _ErrorBanner(
                                  key: const ValueKey('err'),
                                  message: _error!)
                              : const SizedBox.shrink(
                                  key: ValueKey('no-err')),
                        ),

                        // Form
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              // Name field
                              FadeTransition(
                                opacity: _fieldFades[1],
                                child: SlideTransition(
                                  position: _fieldSlides[1],
                                  child: _FieldCard(
                                    isActive: _activeField == 0,
                                    icon: Icons.person_rounded,
                                    label: l.playerNameLabel,
                                    child: TextFormField(
                                      controller: _nameCtrl,
                                      focusNode: _nameFocus,
                                      decoration: InputDecoration(
                                        hintText: l.playerNameHint,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        fillColor: Colors.transparent,
                                        hintStyle: TextStyle(
                                          color: AppTheme.faint,
                                          fontSize: 15,
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 0, vertical: 10),
                                      ),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.ink,
                                      ),
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.next,
                                      onChanged: (_) => setState(() {}),
                                      onFieldSubmitted: (_) => FocusScope.of(
                                              context)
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

                              // Mobile field
                              FadeTransition(
                                opacity: _fieldFades[2],
                                child: SlideTransition(
                                  position: _fieldSlides[2],
                                  child: _FieldCard(
                                    isActive: _activeField == 1,
                                    icon: Icons.phone_rounded,
                                    label: l.mobileNumberLabel,
                                    prefix: _CountryPrefix(),
                                    child: TextFormField(
                                      controller: _mobileCtrl,
                                      focusNode: _mobileFocus,
                                      decoration: InputDecoration(
                                        hintText: l.mobileNumberHint,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        fillColor: Colors.transparent,
                                        hintStyle: TextStyle(
                                          color: AppTheme.faint,
                                          fontSize: 15,
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 0, vertical: 10),
                                      ),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.ink,
                                        letterSpacing: 1.2,
                                      ),
                                      keyboardType: TextInputType.phone,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(10),
                                      ],
                                      textInputAction: TextInputAction.next,
                                      onFieldSubmitted: (_) => FocusScope.of(
                                              context)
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

                              // Location field
                              FadeTransition(
                                opacity: _fieldFades[3],
                                child: SlideTransition(
                                  position: _fieldSlides[3],
                                  child: _FieldCard(
                                    isActive: _activeField == 2,
                                    icon: Icons.location_on_rounded,
                                    label: l.locationLabel,
                                    child: TextFormField(
                                      controller: _locationCtrl,
                                      focusNode: _locationFocus,
                                      decoration: InputDecoration(
                                        hintText: l.locationHint,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        fillColor: Colors.transparent,
                                        hintStyle: TextStyle(
                                          color: AppTheme.faint,
                                          fontSize: 15,
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 0, vertical: 10),
                                      ),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.ink,
                                      ),
                                      textCapitalization:
                                          TextCapitalization.words,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _submit(),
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

                // ── Sticky CTA ─────────────────────────────────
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
                  child: _GradientButton(
                    loading: _loading,
                    shimmerCtrl: _shimmerCtrl,
                    label: AppLocalizations.of(context)!.completeSetup,
                    onTap: _loading ? null : _submit,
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
// Avatar Section
// ─────────────────────────────────────────────────────────────────────────────

class _AvatarSection extends StatelessWidget {
  const _AvatarSection({
    required this.initials,
    required this.pulseAnim,
    required this.nameCtrl,
    required this.onChanged,
  });

  final String initials;
  final Animation<double> pulseAnim;
  final TextEditingController nameCtrl;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final hasName = nameCtrl.text.trim().isNotEmpty;
    return Center(
      child: ScaleTransition(
        scale: pulseAnim,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.elasticOut,
          width: hasName ? 90 : 80,
          height: hasName ? 90 : 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [AppTheme.primary, AppTheme.primaryMid],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: hasName ? 0.35 : 0.18),
                blurRadius: hasName ? 24 : 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim,
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: hasName
                  ? Text(
                      initials,
                      key: ValueKey(initials),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    )
                  : Icon(
                      Icons.sports_cricket,
                      key: const ValueKey('icon'),
                      color: Colors.white.withValues(alpha: 0.85),
                      size: 32,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Floating Field Card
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
          // Icon + Label row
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
                child: Icon(
                  icon,
                  size: 16,
                  color: isActive
                      ? AppTheme.primary
                      : AppTheme.muted,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isActive
                      ? AppTheme.primary
                      : AppTheme.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          // Optional prefix + text field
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

// ─────────────────────────────────────────────────────────────────────────────
// Country Prefix (+91)
// ─────────────────────────────────────────────────────────────────────────────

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

// ─────────────────────────────────────────────────────────────────────────────
// Gradient CTA Button with shimmer
// ─────────────────────────────────────────────────────────────────────────────

class _GradientButton extends StatefulWidget {
  const _GradientButton({
    required this.loading,
    required this.shimmerCtrl,
    required this.label,
    required this.onTap,
  });

  final bool loading;
  final AnimationController shimmerCtrl;
  final String label;
  final VoidCallback? onTap;

  @override
  State<_GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<_GradientButton>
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
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => _pressCtrl.forward(),
      onTapUp: widget.onTap == null ? null : (_) => _pressCtrl.reverse(),
      onTapCancel: widget.onTap == null ? null : () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: Listenable.merge([_pressCtrl, widget.shimmerCtrl]),
        builder: (context, _) {
          return Transform.scale(
            scale: 1.0 - _pressCtrl.value * 0.02,
            child: Container(
              height: 58,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  colors: widget.loading
                      ? [
                          AppTheme.primary.withValues(alpha: 0.6),
                          AppTheme.primaryMid.withValues(alpha: 0.6),
                        ]
                      : [AppTheme.primary, AppTheme.primaryMid],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                boxShadow: widget.loading
                    ? []
                    : [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
              ),
              child: Stack(
                children: [
                  // Shimmer sweep
                  if (!widget.loading)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: AnimatedBuilder(
                        animation: widget.shimmerCtrl,
                        builder: (_, __) {
                          final pos = widget.shimmerCtrl.value;
                          return ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (rect) => LinearGradient(
                              begin: Alignment(pos * 3 - 1.5, 0),
                              end: Alignment(pos * 3 - 0.5, 0),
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

                  // Label / Spinner
                  Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(scale: anim, child: child),
                      ),
                      child: widget.loading
                          ? const _LoadingDots(key: ValueKey('dots'))
                          : Row(
                              key: const ValueKey('label'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_rounded,
                                    color: Colors.white, size: 20),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Loading dots
// ─────────────────────────────────────────────────────────────────────────────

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
        vsync: this,
        duration: const Duration(milliseconds: 600),
      );
      final anim = Tween<double>(begin: 0, end: -8).animate(
        CurvedAnimation(parent: ctrl, curve: Curves.easeInOut),
      );
      _ctrls.add(ctrl);
      _anims.add(anim);
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) ctrl.repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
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
                color: AppTheme.surface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Error Banner
// ─────────────────────────────────────────────────────────────────────────────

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
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Background decoration circle
// ─────────────────────────────────────────────────────────────────────────────

class _GreenCircle extends StatelessWidget {
  const _GreenCircle({required this.size, this.opacity = 0.08});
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
