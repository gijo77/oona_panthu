import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/language_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_color_sheet.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../../../auth/auth.dart';

/// Settings hub: account, app preferences, rules/help and logout.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Row(children: [
                _BackButton(),
                const SizedBox(width: 14),
                const Text('Settings',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ]),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (user?.email != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(user!.email!,
                          style: TextStyle(color: AppTheme.muted)),
                    ),
                  const _Group('ACCOUNT'),
                  _Tile(Icons.person_rounded, 'Edit profile',
                      () => context.push('/profile-edit')),
                  _Tile(Icons.sports_score_rounded, 'My Games',
                      () => context.push('/my-games')),
                  _Tile(Icons.trending_up_rounded, 'My Performance',
                      () => context.push('/my-performance')),
                  _Tile(Icons.military_tech_rounded, 'Awards & Trophies',
                      () => context.push('/trophies')),
                  _Tile(Icons.notifications_rounded, 'Notifications',
                      () => context.push('/notifications')),
                  _Tile(Icons.groups_rounded, 'My teams',
                      () => context.push('/my-teams')),
                  const _Group('APP'),
                  _Tile(Icons.language_rounded, 'Language',
                      () => showLanguagePicker(context)),
                  _Tile(Icons.palette_rounded, 'Theme colours',
                      () => showThemeColorSheet(context)),
                  _Tile(Icons.sports_esports_rounded, 'Game method',
                      () => context.push('/game-method')),
                  _Tile(Icons.gavel_rounded, 'Rules & Regulations',
                      () => context.push('/rules')),
                  const _Group('SUPPORT'),
                  _Tile(Icons.help_outline_rounded, 'Help & Support',
                      () => context.push('/help')),
                  _Tile(Icons.info_outline_rounded, 'About Onapanthu',
                      () => context.push('/about')),
                  const SizedBox(height: 12),
                  _Tile(Icons.logout_rounded, 'Logout', () async {
                    await ref.read(authRepositoryProvider).signOut();
                    if (context.mounted) context.go('/');
                  }, danger: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.canPop() ? context.pop() : context.go('/home'),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
        ),
      );
}

class _Group extends StatelessWidget {
  const _Group(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.label, this.onTap, {this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Colors.red.shade700 : AppTheme.ink;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        leading: Icon(icon, color: danger ? color : AppTheme.primary),
        title: Text(label,
            style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        trailing: Icon(Icons.chevron_right_rounded, color: AppTheme.faint),
        onTap: onTap,
      ),
    );
  }
}
