import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/user_profile_entity.dart';

String playerRoleLabel(PlayerRole r) => switch (r) {
      PlayerRole.hand => 'Hand Hitter',
      PlayerRole.leg => 'Leg Hitter',
      PlayerRole.allRounder => 'All Rounder',
    };

/// Chip row to pick a player's hitting style.
class PlayerRoleSelector extends StatelessWidget {
  const PlayerRoleSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final PlayerRole value;
  final ValueChanged<PlayerRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Player role',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final r in PlayerRole.values)
              ChoiceChip(
                label: Text(playerRoleLabel(r)),
                selected: value == r,
                onSelected: (_) => onChanged(r),
              ),
          ],
        ),
      ],
    );
  }
}
