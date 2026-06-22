import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../team/domain/entities/team_entity.dart';
import '../../../team/infra/providers/team_providers.dart';

/// Shows a modal sheet listing the user's registered teams and returns the one
/// they tap (or null if dismissed). Shared by the bracket create flow and the
/// fixture edit sheet so a slot can be linked to a registered team.
Future<TeamEntity?> showTeamPicker(BuildContext context, String uid) {
  return showModalBottomSheet<TeamEntity>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _TeamPickerSheet(uid: uid),
  );
}

class _TeamPickerSheet extends ConsumerWidget {
  const _TeamPickerSheet({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(myTeamsProvider(uid));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pick a Team',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A2E1A)),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: teamsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                      child:
                          CircularProgressIndicator(color: AppTheme.primary)),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error: $e'),
                ),
                data: (teams) {
                  if (teams.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No registered teams yet. You can type a name instead.',
                        style: TextStyle(color: Color(0xFF6B7B6B)),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: teams.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: Color(0xFFEEF2EE)),
                    itemBuilder: (_, i) {
                      final t = teams[i];
                      return ListTile(
                        leading: const Icon(Icons.shield_rounded,
                            color: AppTheme.primary),
                        title: Text(t.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${t.players.length} players',
                            style: const TextStyle(fontSize: 12)),
                        onTap: () => Navigator.of(context).pop(t),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
