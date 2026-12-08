import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ads/reward_ui.dart';
import '../../../../core/ads/rewards.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../infra/providers/user_profile_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../../../follow/domain/follow_entity.dart';
import '../../../follow/infra/follow_providers.dart';
import '../../../follow/presentation/follow_button.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Public Player Profile Page (P2-04)
// ─────────────────────────────────────────────────────────────────────────────

class PlayerProfilePage extends ConsumerWidget {
  const PlayerProfilePage({super.key, required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider(uid));
    final statsAsync = ref.watch(playerStatsProvider(uid));
    final currentUser = ref.watch(currentUserProvider);
    final isMe = currentUser?.uid == uid;
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // ── Gradient header ─────────────────────────────
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 46),
              child: Column(
                children: [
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
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.playerProfile,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (isMe)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4)),
                          ),
                          child: const Text(
                            'You',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  profileAsync.when(
                    loading: () => AppShimmer(
                      child: Column(
                        children: [
                          ShimmerBox(width: 80, height: 80, radius: 40),
                          const SizedBox(height: 10),
                          ShimmerLine(width: 120, height: 16),
                          const SizedBox(height: 6),
                          ShimmerLine(width: 80, height: 12),
                        ],
                      ),
                    ),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (profile) {
                      if (profile == null) {
                        return Text(
                          uid,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 14),
                        );
                      }
                      final initials = _initials(profile.playerName);
                      final avatarUrl = profile.avatarUrl;
                      return Column(
                        children: [
                          // Avatar
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  width: 2),
                            ),
                            child: ClipOval(
                              child: avatarUrl != null
                                  ? Image.network(
                                      avatarUrl,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          _InitialsBg(
                                              initials: initials, size: 80),
                                    )
                                  : _InitialsBg(
                                      initials: initials, size: 80),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            profile.playerName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (profile.location.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.location_on_rounded,
                                    size: 13,
                                    color: Colors.white.withValues(alpha: 0.72)),
                                const SizedBox(width: 3),
                                Text(
                                  profile.location,
                                  style: TextStyle(
                                    color:
                                        Colors.white.withValues(alpha: 0.82),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (!isMe) ...[
                            const SizedBox(height: 10),
                            FollowButton(
                              targetId: uid,
                              targetName: profile.playerName,
                              type: FollowType.player,
                              onDark: true,
                            ),
                          ],
                          Consumer(builder: (context, ref, _) {
                            final n =
                                ref.watch(followerCountProvider(uid)).valueOrNull;
                            if (n == null) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '$n follower${n == 1 ? '' : 's'}',
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.82),
                                    fontSize: 12),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            // ── Stats section ────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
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
                            fontSize: 14,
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
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: ShimmerBox(
                                    width: null, height: 64, radius: 14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (stats) {
                        if (stats.matchesPlayed == 0) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Column(
                                children: [
                                  Icon(Icons.sports_cricket_rounded,
                                      size: 44,
                                      color: Colors.grey.shade300),
                                  const SizedBox(height: 10),
                                  Text(
                                    l.noMatchesYet2,
                                    style: TextStyle(
                                      color: AppTheme.muted,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            Row(
                              children: [
                                _ProfileStatBox(
                                    label: l.matchesPlayed,
                                    value: '${stats.matchesPlayed}'),
                                _ProfileStatBox(
                                    label: l.won,
                                    value: '${stats.matchesWon}'),
                                _ProfileStatBox(
                                  label: l.winRate,
                                  value:
                                      '${stats.winRate.toStringAsFixed(0)}%',
                                ),
                                _ProfileStatBox(
                                    label: l.pointsFor,
                                    value: '${stats.totalPointsFor}'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _DetailedStats(stats: stats),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty
        ? name.substring(0, math.min(2, name.length)).toUpperCase()
        : '?';
  }
}

class _InitialsBg extends StatelessWidget {
  const _InitialsBg({required this.initials, required this.size});
  final String initials;
  final double size;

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

/// Extra stats, unlocked for 24h by watching a rewarded ad.
class _DetailedStats extends ConsumerWidget {
  const _DetailedStats({required this.stats});
  final PlayerStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final unlocked =
        ref.watch(rewardsProvider).contains(RewardKind.detailedStats);

    if (unlocked) {
      final avg = stats.matchesPlayed == 0
          ? 0.0
          : stats.totalPointsFor / stats.matchesPlayed;
      final diff = stats.totalPointsFor - stats.totalPointsAgainst;
      return Row(
        children: [
          _ProfileStatBox(
              label: l.pointsAgainst, value: '${stats.totalPointsAgainst}'),
          _ProfileStatBox(
              label: l.avgPointsPerMatch, value: avg.toStringAsFixed(1)),
          _ProfileStatBox(
              label: l.pointDifference,
              value: diff > 0 ? '+$diff' : '$diff'),
        ],
      );
    }

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => unlockWithAd(context, ref, RewardKind.detailedStats),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 20, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.detailedStats,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      l.watchAdUnlock,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.play_circle_outline,
                  color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStatBox extends StatelessWidget {
  const _ProfileStatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 4),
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
