import 'package:flutter/material.dart';
import '../../../../core/theme/theme_color_sheet.dart';
import '../../../../core/coins/wallet_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/language_picker.dart';
import '../../../../core/ads/ad_banner.dart';
import '../../../../core/ads/ads.dart';
import '../../../../core/ads/reward_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../auth/auth.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../../user_profile/infra/providers/user_profile_providers.dart';
import '../../domain/entities/match_entity.dart';
import '../../infra/providers/match_providers.dart';
import '../../../../../l10n/app_localizations.dart';
import '../widgets/spectator_badge.dart';
import '../widgets/home_dashboard.dart';
import '../../../notifications/infra/notification_providers.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeCtrl;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liveAsync = ref.watch(liveMatchesProvider);
    // Register this device for push once the user is signed in.
    ref.watch(pushRegistrationProvider);
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 48),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.appName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l.appTagline,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  // Profile avatar button
                  _ProfileAvatarButton(),
                  const SizedBox(width: 8),
                  // Dark mode (beta) — opt-in toggle
                  PressScale(
                    child: GestureDetector(
                      onTap: () =>
                          ref.read(darkModeProvider.notifier).toggle(),
                      child: Tooltip(
                        message: 'Dark mode (beta)',
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            ref.watch(darkModeProvider)
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Theme colours (unlocked by a rewarded ad)
                  PressScale(
                    child: GestureDetector(
                      onTap: () => showThemeColorSheet(context),
                      child: Tooltip(
                        message: AppLocalizations.of(context)!.themeColors,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.palette_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Language button
                  PressScale(
                    child: GestureDetector(
                      onTap: () => showLanguagePicker(context),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.language_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PressScale(
                    child: GestureDetector(
                      onTap: () async {
                        await ref.read(authRepositoryProvider).signOut();
                        if (context.mounted) context.go('/');
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.logout,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Content ────────────────────────────────────────────
            Expanded(
              child: FadeTransition(
                opacity: CurvedAnimation(
                    parent: _fadeCtrl, curve: Curves.easeOut),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      l.whatWouldYouLikeToDo,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: const [RemoveAdsChip(), CoinChip()],
                    ),
                    const SizedBox(height: 16),

                    // ── Dashboard (matches / tournaments / followers) ──
                    const HomeDashboard(),
                    const SizedBox(height: 20),

                    // ── Action cards ───────────────────────────────
                    _ActionCard(
                      icon: Icons.add_circle_outline_rounded,
                      title: l.newMatch,
                      subtitle: l.newMatchSubtitle,
                      tone: _CardTone.hero,
                      onTap: () => context.push('/create-match'),
                    ),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.groups_rounded,
                      title: l.myTeams,
                      subtitle: l.myTeamsSubtitle,
                      tone: _CardTone.surface,
                      onTap: () => context.push('/my-teams'),
                    ),
                    const SizedBox(height: 16),
                    Builder(builder: (context) {
                      final unread =
                          ref.watch(unreadNotificationCountProvider);
                      return _ActionCard(
                        icon: Icons.notifications_rounded,
                        title: 'Notifications',
                        subtitle: unread > 0
                            ? '$unread unread'
                            : 'Match alerts and updates',
                        tone: _CardTone.surface,
                        onTap: () => context.push('/notifications'),
                      );
                    }),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.search_rounded,
                      title: 'Search',
                      subtitle: 'Players, teams and tournaments',
                      tone: _CardTone.surface,
                      onTap: () => context.push('/search'),
                    ),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.sports_cricket_rounded,
                      title: 'Matches',
                      subtitle: 'Live, upcoming and completed',
                      tone: _CardTone.surface,
                      onTap: () => context.push('/matches'),
                    ),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.history_rounded,
                      title: l.matchHistory,
                      subtitle: l.matchHistorySubtitle,
                      tone: _CardTone.surface,
                      onTap: () async {
                        await context.push('/history');
                        if (context.mounted) {
                          ref
                              .read(interstitialAdsProvider.notifier)
                              .maybeShow();
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.emoji_events_rounded,
                      title: l.leaderboard,
                      subtitle: l.leaderboardSubtitle,
                      tone: _CardTone.surface,
                      onTap: () => context.push('/leaderboard'),
                    ),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.sports_score_rounded,
                      title: l.tournaments,
                      subtitle: l.tournamentSubtitle,
                      tone: _CardTone.surface,
                      onTap: () => context.push('/tournaments'),
                    ),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.grid_on_rounded,
                      title: l.sudokuTitle,
                      subtitle: l.sudokuSubtitle,
                      tone: _CardTone.ink,
                      onTap: () => context.push('/sudoku'),
                    ),
                    const SizedBox(height: 16),
                    _ActionCard(
                      icon: Icons.settings_rounded,
                      title: 'Settings',
                      subtitle: 'Rules, game method, help and more',
                      tone: _CardTone.surface,
                      onTap: () => context.push('/settings'),
                    ),

                    // ── Live matches ───────────────────────────────
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.live,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l.liveMatches,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    liveAsync.when(
                      loading: () => AppShimmer(
                        child: Column(
                          children: List.generate(
                              2, (_) => const _LiveMatchCardSkeleton()),
                        ),
                      ),
                      error: (e, _) => const SizedBox.shrink(),
                      data: (matches) {
                        if (matches.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 20, horizontal: 16),
                            decoration: BoxDecoration(
                              color: AppTheme.fill,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.sports_cricket,
                                    color: AppTheme.faint, size: 20),
                                const SizedBox(width: 10),
                                Text(
                                  l.noLiveMatches,
                                  style: TextStyle(
                                      color: AppTheme.muted, fontSize: 14),
                                ),
                              ],
                            ),
                          );
                        }
                        return Column(
                          children: matches
                              .map((m) => _LiveMatchCard(match: m))
                              .toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const AdBanner(),
          ],
        ),
      ),
    );
  }
}

// ── Live match card skeleton ────────────────────────────────────────────

class _LiveMatchCardSkeleton extends StatelessWidget {
  const _LiveMatchCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.fill),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                ShimmerBox(width: 44, height: 20, radius: 20),
                const SizedBox(width: 10),
                const Expanded(child: ShimmerLine(height: 16)),
                const SizedBox(width: 10),
                ShimmerBox(width: 56, height: 12, radius: 6),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(
              children: [
                ShimmerBox(width: 70, height: 28, radius: 8),
                const SizedBox(width: 12),
                ShimmerBox(width: 16, height: 14, radius: 4),
                const SizedBox(width: 12),
                ShimmerBox(width: 70, height: 28, radius: 8),
                const Spacer(),
                ShimmerBox(width: 52, height: 12, radius: 6),
              ],
            ),
          ),
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.fill,
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: ShimmerLine(width: 80, height: 13),
                  ),
                ),
                Container(
                    width: 1, height: 28, color: AppTheme.fill),
                Expanded(
                  child: Center(
                    child: ShimmerLine(width: 60, height: 13),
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

// ── Live match card ─────────────────────────────────────────────────────

class _LiveMatchCard extends StatelessWidget {
  const _LiveMatchCard({required this.match});
  final MatchEntity match;

  @override
  Widget build(BuildContext context) {
    final battingTeam = match.battingTeamId != null
        ? match.teamAOrB(match.battingTeamId!)
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.fill),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Match info row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                // Live pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.live.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppTheme.live.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 6, color: AppTheme.live),
                      SizedBox(width: 4),
                      Text('LIVE',
                          style: TextStyle(
                              color: AppTheme.live,
                              fontSize: 10,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${match.teamA.name}  vs  ${match.teamB.name}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SpectatorBadge(matchId: match.id),
                const SizedBox(width: 8),
                Text(
                  'Innings ${match.innings}',
                  style: TextStyle(
                      fontSize: 11, color: AppTheme.muted),
                ),
              ],
            ),
          ),

          // Score row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Row(
              children: [
                _ScoreChip(
                  teamName: match.teamA.name,
                  score: match.teamAScore,
                  isBatting: match.battingTeamId == 'teamA',
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('—',
                      style:
                          TextStyle(color: AppTheme.faint, fontSize: 18)),
                ),
                _ScoreChip(
                  teamName: match.teamB.name,
                  score: match.teamBScore,
                  isBatting: match.battingTeamId == 'teamB',
                ),
                const Spacer(),
                if (battingTeam != null)
                  Text(
                    '${match.outsCount}/7 out',
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.muted),
                  ),
              ],
            ),
          ),

          // Action buttons
          Container(
            decoration: BoxDecoration(
              color: AppTheme.fill,
              borderRadius:
                  BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _CardButton(
                    icon: Icons.visibility_outlined,
                    label: AppLocalizations.of(context)!.watchLive,
                    onTap: () =>
                        context.push('/match/${match.id}/view'),
                    isLeft: true,
                  ),
                ),
                Container(width: 1, height: 40, color: AppTheme.fill),
                Expanded(
                  child: _CardButton(
                    icon: Icons.edit_outlined,
                    label: AppLocalizations.of(context)!.score,
                    onTap: () =>
                        context.push('/match/${match.id}/live'),
                    isLeft: false,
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

class _ScoreChip extends StatelessWidget {
  const _ScoreChip(
      {required this.teamName,
      required this.score,
      required this.isBatting});
  final String teamName;
  final int score;
  final bool isBatting;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          teamName,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBatting ? FontWeight.w700 : FontWeight.w500,
            color: isBatting
                ? AppTheme.ink
                : AppTheme.muted,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$score',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: isBatting ? AppTheme.primary : AppTheme.faint,
          ),
        ),
      ],
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.isLeft,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLeft;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              bottomLeft:
                  isLeft ? const Radius.circular(16) : Radius.zero,
              bottomRight:
                  isLeft ? Radius.zero : const Radius.circular(16),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Action card ─────────────────────────────────────────────────────────

enum _CardTone { hero, surface, ink }

class _ActionCard extends StatefulWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final _CardTone tone;
  final VoidCallback onTap;

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone;
    final onDark = tone != _CardTone.surface;
    final fg = onDark ? Colors.white : AppTheme.ink;
    final sub = onDark
        ? Colors.white.withValues(alpha: 0.82)
        : AppTheme.muted;
    final tile = onDark ? AppTheme.lime : AppTheme.surfaceAlt;
    final tileIcon = onDark ? AppTheme.onLime : AppTheme.primary;
    final arrow = onDark ? AppTheme.lime : AppTheme.primary;

    final content = Row(
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: tile,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(widget.icon, color: tileIcon, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title.toUpperCase(),
                style: AppTheme.display(size: 25, color: fg),
              ),
              const SizedBox(height: 4),
              Text(
                widget.subtitle,
                style: TextStyle(color: sub, fontSize: 12.5, height: 1.35),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: arrow, size: 28),
      ],
    );

    Widget card;
    if (tone == _CardTone.surface) {
      card = Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.lineLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: content,
      );
    } else {
      // Broadcast "cut corner" panel with faint scanlines.
      card = ClipPath(
        clipper: const _CutCornerClipper(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: tone == _CardTone.hero
                ? AppTheme.headerGradient
                : LinearGradient(
                    colors: [AppTheme.ink, AppTheme.pitch],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
          ),
          child: CustomPaint(
            painter: const _ScanlinePainter(),
            child: content,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) => _pressCtrl.reverse(),
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _pressCtrl,
        builder: (context, child) => Transform.scale(
          scale: 1.0 - (_pressCtrl.value * 0.03),
          child: child,
        ),
        child: card,
      ),
    );
  }
}

class _CutCornerClipper extends CustomClipper<Path> {
  const _CutCornerClipper(this.cut);
  final double cut;

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width - cut, 0)
    ..lineTo(size.width, cut)
    ..lineTo(size.width, size.height)
    ..lineTo(cut, size.height)
    ..lineTo(0, size.height - cut)
    ..close();

  @override
  bool shouldReclip(_CutCornerClipper old) => old.cut != cut;
}

class _ScanlinePainter extends CustomPainter {
  const _ScanlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 2;
    for (double x = -size.height; x < size.width + size.height; x += 14) {
      canvas.drawLine(
          Offset(x, size.height), Offset(x + size.height * 0.466, 0), line);
    }
  }

  @override
  bool shouldRepaint(_ScanlinePainter old) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile avatar button in home header — taps into /profile-edit
// ─────────────────────────────────────────────────────────────────────────────

class _ProfileAvatarButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();

    final profileAsync = ref.watch(userProfileProvider(user.uid));

    final initials = profileAsync.maybeWhen(
      data: (UserProfileEntity? p) {
        if (p == null || p.playerName.trim().isEmpty) return '?';
        final parts = p.playerName.trim().split(RegExp(r'\s+'));
        if (parts.length >= 2) {
          return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
        }
        return p.playerName
            .substring(0, p.playerName.length >= 2 ? 2 : 1)
            .toUpperCase();
      },
      orElse: () => '?',
    );

    final avatarUrl = profileAsync.maybeWhen(
      data: (UserProfileEntity? p) => p?.avatarUrl,
      orElse: () => null,
    );

    return PressScale(
      child: GestureDetector(
        onTap: () => context.push('/profile-edit'),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Colors.white24, Colors.white10],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.45),
              width: 2,
            ),
          ),
          child: ClipOval(
            child: profileAsync.isLoading
                ? Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  )
                : avatarUrl != null
                    ? Image.network(
                        avatarUrl,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
          ),
        ),
      ),
    );
  }
}
