import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../infra/providers/match_providers.dart';

/// "👁 N watching" for a live match. Hidden when nobody is watching.
class SpectatorBadge extends ConsumerWidget {
  const SpectatorBadge({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(spectatorCountProvider(matchId)).valueOrNull ?? 0;
    if (n <= 0) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.visibility_rounded, size: 13, color: AppTheme.muted),
        const SizedBox(width: 3),
        Text('$n', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
      ],
    );
  }
}
