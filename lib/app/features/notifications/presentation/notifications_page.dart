import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/broadcast_header.dart';
import '../../auth/auth.dart';
import '../domain/notification_entity.dart';
import '../infra/notification_providers.dart';

enum _Filter { all, matches, tournaments, unread }

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  _Filter _filter = _Filter.all;

  bool _match(NotificationEntity n) => switch (_filter) {
        _Filter.all => true,
        _Filter.matches => n.kind == NotificationKind.match,
        _Filter.tournaments => n.kind == NotificationKind.tournament,
        _Filter.unread => !n.read,
      };

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(currentUserProvider)?.uid;
    final async = ref.watch(notificationsProvider);
    final all = async.valueOrNull ?? const <NotificationEntity>[];
    final shown = all.where(_match).toList();
    final repo = ref.read(notificationRepositoryProvider);
    final unread = all.where((n) => !n.read).map((n) => n.id).toList();

    String label(_Filter f) => switch (f) {
          _Filter.all => 'All (${all.length})',
          _Filter.matches => 'Matches',
          _Filter.tournaments => 'Tournaments',
          _Filter.unread => 'Unread',
        };

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Row(children: [
                GestureDetector(
                  onTap: () =>
                      context.canPop() ? context.pop() : context.go('/home'),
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
                  child: Text('Notifications',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                ),
                if (unread.isNotEmpty && uid != null)
                  TextButton(
                    onPressed: () => repo.markAllRead(uid, unread),
                    child: const Text('Mark all read',
                        style: TextStyle(color: Colors.white)),
                  ),
              ]),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(children: [
                for (final f in _Filter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label(f)),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ]),
            ),
            Expanded(
              child: async.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (_) => shown.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.notifications_none_rounded,
                                  size: 56, color: AppTheme.faint),
                              const SizedBox(height: 12),
                              const Text('No notifications yet',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16)),
                              const SizedBox(height: 6),
                              Text(
                                'Match updates and tournament news for players and tournaments you follow will appear here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.muted),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: shown.length,
                        itemBuilder: (_, i) {
                          final n = shown[i];
                          return Dismissible(
                            key: ValueKey(n.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              color: Colors.red.shade400,
                              child: const Icon(Icons.delete_rounded,
                                  color: Colors.white),
                            ),
                            onDismissed: (_) {
                              if (uid != null) repo.delete(uid, n.id);
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: n.read
                                    ? AppTheme.surface
                                    : AppTheme.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                leading: Icon(
                                  n.kind == NotificationKind.tournament
                                      ? Icons.emoji_events_rounded
                                      : Icons.sports_score_rounded,
                                  color: AppTheme.primary,
                                ),
                                title: Text(n.title,
                                    style: TextStyle(
                                        fontWeight: n.read
                                            ? FontWeight.w600
                                            : FontWeight.w800)),
                                subtitle: Text([
                                  n.body,
                                  if (n.createdAt != null)
                                    DateFormat('d MMM, h:mm a')
                                        .format(n.createdAt!),
                                ].join('\n')),
                                isThreeLine: n.createdAt != null,
                                onTap: () {
                                  if (uid != null && !n.read) {
                                    repo.markRead(uid, n.id);
                                  }
                                  if (n.route != null) context.push(n.route!);
                                },
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
