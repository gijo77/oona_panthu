import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../infra/providers/team_providers.dart';

/// Modal bottom sheet that lets the caller pick a [UserProfileEntity] from the
/// registered-users collection. Resolves to the chosen user, or `null` if the
/// sheet was dismissed.
///
/// [alreadyPickedUids] hides users that are already in the team so the same
/// UID can't be selected twice.
Future<UserProfileEntity?> showPlayerPickerSheet(
  BuildContext context, {
  required List<String> alreadyPickedUids,
}) {
  return showModalBottomSheet<UserProfileEntity>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PlayerPickerSheet(alreadyPickedUids: alreadyPickedUids),
  );
}

class PlayerPickerSheet extends ConsumerStatefulWidget {
  const PlayerPickerSheet({super.key, required this.alreadyPickedUids});

  final List<String> alreadyPickedUids;

  @override
  ConsumerState<PlayerPickerSheet> createState() => _PlayerPickerSheetState();
}

class _PlayerPickerSheetState extends ConsumerState<PlayerPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() => _query = _searchCtrl.text));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final usersAsync = ref.watch(registeredUsersProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDE8DD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.people_rounded,
                      color: AppTheme.primary, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    l.registeredUsers,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A2E1A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F7F0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: l.searchPlayers,
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 20, color: Color(0xFF9EAD9E)),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    hintStyle: const TextStyle(
                        color: Color(0xFFB0C0B0), fontSize: 14),
                    fillColor: Colors.transparent,
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),

            const Divider(height: 1, color: Color(0xFFF0F0F0)),

            Expanded(
              child: usersAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: AppTheme.primary, strokeWidth: 2.5),
                ),
                error: (e, _) => Center(
                  child: Text('Error loading users',
                      style: TextStyle(color: Colors.grey.shade400)),
                ),
                data: (users) {
                  final filtered = _query.trim().isEmpty
                      ? users
                      : users
                          .where((u) => u.playerName
                              .toLowerCase()
                              .contains(_query.toLowerCase()))
                          .toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off_rounded,
                              size: 44, color: Colors.grey.shade300),
                          const SizedBox(height: 10),
                          Text(l.noUsersFound,
                              style: const TextStyle(
                                  color: Color(0xFF9EAD9E), fontSize: 14)),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final user = filtered[i];
                      final alreadyPicked =
                          widget.alreadyPickedUids.contains(user.uid);
                      return _UserTile(
                        user: user,
                        alreadyPicked: alreadyPicked,
                        onTap: alreadyPicked
                            ? null
                            : () => Navigator.of(context).pop(user),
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

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.alreadyPicked,
    required this.onTap,
  });
  final UserProfileEntity user;
  final bool alreadyPicked;
  final VoidCallback? onTap;

  String get _initials {
    final parts =
        user.playerName.split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    return user.playerName.isNotEmpty
        ? user.playerName.substring(0, 1).toUpperCase()
        : '?';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: alreadyPicked ? 0.45 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: alreadyPicked
                ? const Color(0xFFF5F7F5)
                : const Color(0xFFF8FBF8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: alreadyPicked
                  ? Colors.transparent
                  : const Color(0xFFE8F0E8),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: alreadyPicked
                        ? [Colors.grey.shade300, Colors.grey.shade400]
                        : [AppTheme.primary, AppTheme.primaryMid],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    _initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.playerName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: alreadyPicked
                            ? const Color(0xFF9EAD9E)
                            : const Color(0xFF1A2E1A),
                      ),
                    ),
                    if (user.location.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded,
                              size: 10,
                              color: alreadyPicked
                                  ? const Color(0xFFB0C0B0)
                                  : const Color(0xFF9EAD9E)),
                          const SizedBox(width: 2),
                          Text(
                            user.location,
                            style: TextStyle(
                              fontSize: 11,
                              color: alreadyPicked
                                  ? const Color(0xFFB0C0B0)
                                  : const Color(0xFF9EAD9E),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (alreadyPicked)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8E8E8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Added',
                    style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF9EAD9E),
                        fontWeight: FontWeight.w600),
                  ),
                )
              else
                const Icon(Icons.add_circle_outline_rounded,
                    size: 20, color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
