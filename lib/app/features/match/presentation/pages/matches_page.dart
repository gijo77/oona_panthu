import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/ads/ad_banner.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../auth/auth.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_format.dart';
import '../../domain/entities/match_status.dart';
import '../../infra/providers/match_providers.dart';
import '../create_match/match_setup_sheet.dart' show ballLabel;
import '../widgets/spectator_badge.dart';

enum _Bucket { live, upcoming, completed }

_Bucket _bucketOf(MatchEntity m) => switch (m.status.value) {
      MatchStatusEnum.innings1 ||
      MatchStatusEnum.innings2 ||
      MatchStatusEnum.paused =>
        _Bucket.live,
      MatchStatusEnum.created || MatchStatusEnum.toss => _Bucket.upcoming,
      MatchStatusEnum.completed || MatchStatusEnum.cancelled => _Bucket.completed,
    };

/// Matches list with Live / Upcoming / Completed tabs and a team-name search.
class MatchesPage extends ConsumerStatefulWidget {
  const MatchesPage({super.key});

  @override
  ConsumerState<MatchesPage> createState() => _MatchesPageState();
}

class _MatchesPageState extends ConsumerState<MatchesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<MatchEntity> _filter(List<MatchEntity> all, _Bucket bucket) {
    final q = _query.trim().toLowerCase();
    final list = all.where((m) {
      if (_bucketOf(m) != bucket) return false;
      if (q.isEmpty) return true;
      return m.teamA.name.toLowerCase().contains(q) ||
          m.teamB.name.toLowerCase().contains(q);
    }).toList();
    if (bucket == _Bucket.upcoming) {
      // Scheduled matches first by start time, then unscheduled newest first.
      list.sort((a, b) {
        final sa = a.scheduledAt, sb = b.scheduledAt;
        if (sa != null && sb != null) return sa.compareTo(sb);
        if (sa != null) return -1;
        if (sb != null) return 1;
        return (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0));
      });
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(allMatchesProvider);
    final all = async.valueOrNull ?? const <MatchEntity>[];
    int count(_Bucket b) => all.where((m) => _bucketOf(m) == b).length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.canPop() ? context.pop() : context.go('/home'),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text('Matches',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                  ),
                  IconButton(
                    tooltip: 'Search',
                    onPressed: () => context.push('/search'),
                    icon: const Icon(Icons.search_rounded, color: Colors.white),
                  ),
                  IconButton(
                    tooltip: 'Start a match',
                    onPressed: () => context.push('/create-match'),
                    icon: const Icon(Icons.add_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search matches by team names…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            TabBar(
              controller: _tabs,
              tabs: [
                Tab(text: 'Live (${count(_Bucket.live)})'),
                Tab(text: 'Upcoming (${count(_Bucket.upcoming)})'),
                Tab(text: 'Completed (${count(_Bucket.completed)})'),
              ],
            ),
            Expanded(
              child: async.when(
                loading: () => const AppShimmer(child: SizedBox.expand()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (_) => TabBarView(
                  controller: _tabs,
                  children: [
                    for (final b in _Bucket.values)
                      _MatchList(matches: _filter(all, b), bucket: b),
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

class _MatchList extends StatelessWidget {
  const _MatchList({required this.matches, required this.bucket});
  final List<MatchEntity> matches;
  final _Bucket bucket;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return Center(
        child: Text(
          switch (bucket) {
            _Bucket.live => 'No live matches right now',
            _Bucket.upcoming => 'No upcoming matches',
            _Bucket.completed => 'No completed matches yet',
          },
          style: TextStyle(color: AppTheme.muted),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: matches.length,
      itemBuilder: (_, i) => _MatchTile(match: matches[i]),
    );
  }
}

class _MatchTile extends ConsumerWidget {
  const _MatchTile({required this.match});
  final MatchEntity match;

  void _open(BuildContext context, String? uid) {
    final m = match;
    switch (_bucketOf(m)) {
      case _Bucket.live:
        context.push('/match/${m.id}/view');
      case _Bucket.upcoming:
        context.push(m.createdBy == uid
            ? '/match/${m.id}/toss'
            : '/match/${m.id}/view');
      case _Bucket.completed:
        context.push(m.status.value == MatchStatusEnum.cancelled
            ? '/match/${m.id}/view'
            : '/match/${m.id}/detail');
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reasons = [
      'Rain / weather',
      'Technical / Administrative Issue',
      'Team did not turn up',
      'Other',
    ];
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Cancel this match?'),
        children: [
          for (final r in reasons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Text(r),
            ),
        ],
      ),
    );
    if (reason == null) return;
    await ref.read(matchRepositoryProvider).cancelMatch(match.id, reason);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider)?.uid;
    final m = match;
    final bucket = _bucketOf(m);
    final cancelled = m.status.value == MatchStatusEnum.cancelled;
    final (label, color) = switch ((bucket, cancelled)) {
      (_, true) => ('Cancelled', Colors.grey.shade700),
      (_Bucket.live, _) => ('Live', Colors.red.shade600),
      (_Bucket.upcoming, _) => ('Upcoming', Colors.orange.shade700),
      _ => ('Result', AppTheme.primary),
    };
    final when = m.scheduledAt ?? m.createdAt;
    final whenStr =
        when == null ? '' : DateFormat('d MMM yyyy · h:mm a').format(when);
    final formatStr = m.format == MatchFormat.murai
        ? 'Murai × ${m.muraiCount ?? '-'}'
        : 'Pattam';
    final meta = [
      formatStr,
      if (m.ballType != null) ballLabel(m.ballType!),
    ].join(' · ');
    final canCancel = bucket == _Bucket.upcoming && m.createdBy == uid;

    return GestureDetector(
      onTap: () => _open(context, uid),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(label,
                      style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                if (bucket == _Bucket.live) ...[
                  SpectatorBadge(matchId: m.id),
                  const SizedBox(width: 8),
                ],
                Text(meta,
                    style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                if (canCancel)
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    onSelected: (_) => _cancel(context, ref),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'cancel', child: Text('Cancel match')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(m.teamA.name,
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                Text(
                  bucket == _Bucket.upcoming || cancelled
                      ? 'VS'
                      : '${m.teamAScore} - ${m.teamBScore}',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: AppTheme.primary),
                ),
                Expanded(
                  child: Text(m.teamB.name,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ],
            ),
            if (cancelled && m.cancelReason != null) ...[
              const SizedBox(height: 8),
              Text('✗ ${m.cancelReason}',
                  style: TextStyle(
                      color: Colors.red.shade700,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
            if (whenStr.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(whenStr,
                  style: TextStyle(fontSize: 11, color: AppTheme.faint)),
            ],
          ],
        ),
      ),
    );
  }
}
