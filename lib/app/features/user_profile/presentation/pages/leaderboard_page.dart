import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ads/ad_banner.dart';
import '../../../../core/ads/reward_ui.dart';
import '../../../../core/ads/rewards.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../infra/providers/user_profile_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';

class LeaderboardPage extends ConsumerStatefulWidget {
  const LeaderboardPage({super.key});

  @override
  ConsumerState<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends ConsumerState<LeaderboardPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final leaderAsync = ref.watch(leaderboardProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.leaderboard,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              l.leaderboardSubtitle,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.emoji_events_rounded,
                          color: Colors.amber, size: 28),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TabBar(
                      controller: _tab,
                      indicator: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white.withValues(alpha: 0.45),
                      labelStyle: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                      tabs: [
                        Tab(text: l.mostWins),
                        Tab(text: l.mostPlayed),
                        const Tab(text: 'Performance'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),

            // ── Period filter (week / month unlocked by a rewarded ad) ──
            _PeriodFilter(),

            // ── Content ────────────────────────────────────────────
            Expanded(
              child: leaderAsync.when(
                loading: () => AppShimmer(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 10,
                    itemBuilder: (_, __) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (entries) {
                  if (entries.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.emoji_events_rounded,
                              size: 56, color: Colors.amber),
                          const SizedBox(height: 12),
                          Text(l.noLeaderboardData,
                              style: TextStyle(
                                  color: AppTheme.muted, fontSize: 15)),
                        ],
                      ),
                    );
                  }

                  return TabBarView(
                    controller: _tab,
                    children: [
                      // Most Wins tab
                      _LeaderList(
                        entries: List.of(entries)
                          ..sort((a, b) => b.wins.compareTo(a.wins)),
                        label: 'Wins',
                        getValue: (e) => e.wins,
                      ),
                      // Most Played tab
                      _LeaderList(
                        entries: List.of(entries)
                          ..sort((a, b) =>
                              b.matchesPlayed.compareTo(a.matchesPlayed)),
                        label: 'Played',
                        getValue: (e) => e.matchesPlayed,
                      ),
                      // Performance tab — ranked by points scored
                      _LeaderList(
                        entries: List.of(entries)
                          ..sort((a, b) {
                            final byPts = b.points.compareTo(a.points);
                            return byPts != 0
                                ? byPts
                                : b.wins.compareTo(a.wins);
                          }),
                        label: 'Points',
                        getValue: (e) => e.points,
                      ),
                    ],
                  );
                },
              ),
            ),
            const AdBanner(),
          ],
        ),
      ),
    );
  }
}

class _LeaderList extends StatelessWidget {
  const _LeaderList({
    required this.entries,
    required this.label,
    required this.getValue,
  });
  final List<LeaderboardEntry> entries;
  final String label;
  final int Function(LeaderboardEntry) getValue;

  @override
  Widget build(BuildContext context) {
    final top = entries.take(20).toList();
    final podium = top.take(3).toList();
    final rest = top.skip(3).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (podium.isNotEmpty)
          _Podium(entries: podium, label: label, getValue: getValue),
        if (rest.isNotEmpty) const SizedBox(height: 16),
        for (var i = 0; i < rest.length; i++)
          _LeaderRow(
            rank: i + 4,
            entry: rest[i],
            label: label,
            value: getValue(rest[i]),
          ),
      ],
    );
  }
}

/// Top three as a broadcast-style podium: 2nd · 1st · 3rd.
class _Podium extends StatelessWidget {
  const _Podium({
    required this.entries,
    required this.label,
    required this.getValue,
  });
  final List<LeaderboardEntry> entries;
  final String label;
  final int Function(LeaderboardEntry) getValue;

  @override
  Widget build(BuildContext context) {
    // Display order 2, 1, 3 (only those that exist).
    final order = [1, 0, 2].where((i) => i < entries.length).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in order)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _PodiumSlot(
                rank: i + 1,
                entry: entries[i],
                label: label,
                value: getValue(entries[i]),
              ),
            ),
          ),
      ],
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({
    required this.rank,
    required this.entry,
    required this.label,
    required this.value,
  });
  final int rank;
  final LeaderboardEntry entry;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final first = rank == 1;
    final blockHeight = first ? 98.0 : (rank == 2 ? 70.0 : 52.0);
    final initial =
        entry.playerName.isNotEmpty ? entry.playerName[0].toUpperCase() : '?';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: first ? 60 : 52,
          height: first ? 60 : 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: first ? AppTheme.lime : AppTheme.surfaceAlt,
            border: first ? Border.all(color: AppTheme.ink, width: 3) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: AppTheme.display(
              size: first ? 26 : 22,
              color: first ? AppTheme.onLime : AppTheme.ink,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.playerName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 6),
        ClipPath(
          clipper: const _PodiumClipper(12),
          child: Container(
            width: double.infinity,
            height: blockHeight,
            color: first ? AppTheme.pitch : AppTheme.surfaceAlt,
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: AppTheme.display(
                size: first ? 46 : 32,
                color: first ? AppTheme.lime : AppTheme.ink,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$value $label',
          style: TextStyle(fontSize: 12, color: AppTheme.muted),
        ),
      ],
    );
  }
}

class _PodiumClipper extends CustomClipper<Path> {
  const _PodiumClipper(this.cut);
  final double cut;

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width - cut, 0)
    ..lineTo(size.width, cut)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_PodiumClipper old) => old.cut != cut;
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({
    required this.rank,
    required this.entry,
    required this.label,
    required this.value,
  });
  final int rank;
  final LeaderboardEntry entry;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final initial =
        entry.playerName.isNotEmpty ? entry.playerName[0].toUpperCase() : '?';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.lineLight),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '$rank',
              textAlign: TextAlign.center,
              style: AppTheme.display(size: 22, color: AppTheme.muted),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surfaceAlt,
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: AppTheme.display(size: 18, color: AppTheme.ink),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.playerName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Win rate: ${entry.winRate.toStringAsFixed(0)}%',
                  style: TextStyle(fontSize: 11, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$value',
                style: AppTheme.display(size: 26, color: AppTheme.primary),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


class _PeriodFilter extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final selected = ref.watch(leaderboardPeriodProvider);
    final unlocked =
        ref.watch(rewardsProvider).contains(RewardKind.leaderboardFilters);

    Widget chip(LeaderPeriod p, String label) {
      final locked = p != LeaderPeriod.allTime && !unlocked;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          selected: selected == p,
          avatar: locked
              ? const Icon(Icons.lock_outline_rounded, size: 16)
              : null,
          label: Text(label),
          onSelected: (_) async {
            if (locked) {
              final ok = await unlockWithAd(
                  context, ref, RewardKind.leaderboardFilters);
              if (!ok) return;
            }
            ref.read(leaderboardPeriodProvider.notifier).state = p;
          },
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip(LeaderPeriod.allTime, l.periodAllTime),
            chip(LeaderPeriod.thisMonth, l.periodThisMonth),
            chip(LeaderPeriod.thisWeek, l.periodThisWeek),
          ],
        ),
      ),
    );
  }
}
