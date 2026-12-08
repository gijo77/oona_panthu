import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';

/// Sponsor shown as "Presented by …" on live view and the shared scorecard.
/// Managed from the Firestore document `config/sponsors`:
///   active (bool), name, tagline, logoUrl (all strings except active).
class Sponsor {
  const Sponsor({required this.name, this.tagline = '', this.logoUrl = ''});

  final String name;
  final String tagline;
  final String logoUrl;

  /// Null when the sponsor is switched off or has no name.
  static Sponsor? fromMap(Map<String, dynamic>? m) {
    if (m == null || m['active'] != true) return null;
    final name = (m['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) return null;
    return Sponsor(
      name: name,
      tagline: (m['tagline'] as String?)?.trim() ?? '',
      logoUrl: (m['logoUrl'] as String?)?.trim() ?? '',
    );
  }
}

final sponsorProvider = StreamProvider.autoDispose<Sponsor?>((ref) {
  try {
    return FirebaseFirestore.instanceFor(
          app: Firebase.app(),
          databaseId: 'us-central1',
        )
        .collection('config')
        .doc('sponsors')
        .snapshots()
        .map((d) => Sponsor.fromMap(d.data()))
        .handleError((_) {});
  } catch (_) {
    return const Stream.empty(); // Firebase not available (e.g. in tests)
  }
});

class SponsorStrip extends ConsumerWidget {
  const SponsorStrip({super.key, this.margin = EdgeInsets.zero});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sponsorProvider).valueOrNull;
    return s == null
        ? const SizedBox.shrink()
        : SponsorBanner(s, margin: margin);
  }
}

class SponsorBanner extends StatelessWidget {
  const SponsorBanner(this.sponsor, {super.key, this.margin = EdgeInsets.zero});

  final Sponsor sponsor;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.goldTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          if (sponsor.logoUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                sponsor.logoUrl,
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.sponsorPresented.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: AppTheme.goldText,
                  ),
                ),
                Text(
                  sponsor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(size: 20, color: AppTheme.ink),
                ),
                if (sponsor.tagline.isNotEmpty)
                  Text(
                    sponsor.tagline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppTheme.muted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
