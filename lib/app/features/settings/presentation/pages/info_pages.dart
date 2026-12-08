import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/broadcast_header.dart';
import 'settings_content.dart';

class _InfoScaffold extends StatelessWidget {
  const _InfoScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800)),
                      Text(subtitle,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 13)),
                    ],
                  ),
                ),
              ]),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: children,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _card() => BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(14),
    );

/// Collapsible 13-section rules list.
class RulesPage extends StatelessWidget {
  const RulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'Rules & Regulations',
      subtitle: 'Complete guide to playing Onapanthu',
      children: [
        for (final s in kRuleSections)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: _card(),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text(s.title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final p in s.points)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  '),
                          Expanded(child: Text(p)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(kRulesUpdated,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.faint)),
        ),
      ],
    );
  }
}

/// Step-by-step "how to play" guide.
class GameMethodPage extends StatelessWidget {
  const GameMethodPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'Game Method',
      subtitle: 'How to play Onapanthu',
      children: [
        for (final s in kHowToPlay)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: _card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary)),
                const SizedBox(height: 6),
                Text(s.body),
              ],
            ),
          ),
      ],
    );
  }
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'Help & Support',
      subtitle: 'Answers to common questions',
      children: [
        if (kHelpPhone.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: _card(),
            child: Row(children: [
              Icon(Icons.phone_rounded, color: AppTheme.primary),
              const SizedBox(width: 12),
              Expanded(child: Text('Organizer hotline: $kHelpPhone')),
            ]),
          ),
        for (final f in kFaqs)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: _card(),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text(f.q,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                expandedAlignment: Alignment.centerLeft,
                children: [Text(f.a)],
              ),
            ),
          ),
      ],
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _InfoScaffold(
      title: 'About Onapanthu',
      subtitle: "Kanyakumari's traditional game",
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _card(),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Onapanthu live score',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              SizedBox(height: 8),
              Text(
                  'Score matches ball by ball, follow live games, run tournaments and track player rankings for the traditional Onapanthu game.'),
              SizedBox(height: 12),
              Text('Version $kAppVersion'),
            ],
          ),
        ),
      ],
    );
  }
}
