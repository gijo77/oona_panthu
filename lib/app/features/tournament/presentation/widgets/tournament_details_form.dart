import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../match/domain/entities/match_format.dart';

/// State behind [TournamentDetailsForm]; owned by the create page so it can
/// read the values (and image bytes) when the tournament is created.
class TournamentDetailsController extends ChangeNotifier {
  final groundCtrl = TextEditingController();
  final locationCtrl = TextEditingController();
  final coordNameCtrl = TextEditingController();
  final coordPhoneCtrl = TextEditingController();

  BallType? ball;
  MatchFormat matchFormat = MatchFormat.pattam;
  int muraiCount = 5;
  DateTime? endDate;
  Uint8List? bannerBytes;
  Uint8List? logoBytes;

  void set(VoidCallback change) {
    change();
    notifyListeners();
  }

  @override
  void dispose() {
    groundCtrl.dispose();
    locationCtrl.dispose();
    coordNameCtrl.dispose();
    coordPhoneCtrl.dispose();
    super.dispose();
  }
}

/// Optional tournament profile: banner, logo, venue, coordinator, ball and
/// match format.
class TournamentDetailsForm extends StatelessWidget {
  const TournamentDetailsForm({
    super.key,
    required this.controller,
    required this.startDate,
  });

  final TournamentDetailsController controller;
  final DateTime? startDate;

  Future<void> _pick(bool banner) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: banner ? 1600 : 600,
      imageQuality: 80,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    controller.set(() => banner ? controller.bannerBytes = bytes : controller.logoBytes = bytes);
  }

  Future<void> _pickEnd(BuildContext context) async {
    final first = startDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.endDate ?? first,
      firstDate: first,
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked != null) controller.set(() => controller.endDate = picked);
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: _ImageTile(
                  label: 'Banner (optional)',
                  bytes: c.bannerBytes,
                  onTap: () => _pick(true),
                  onClear: () => c.set(() => c.bannerBytes = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ImageTile(
                  label: 'Logo (optional)',
                  bytes: c.logoBytes,
                  onTap: () => _pick(false),
                  onClear: () => c.set(() => c.logoBytes = null),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            TextField(
                controller: c.groundCtrl,
                decoration: _dec('Ground name', Icons.stadium_rounded)),
            const SizedBox(height: 10),
            TextField(
                controller: c.locationCtrl,
                decoration: _dec('Location', Icons.location_on_rounded)),
            const SizedBox(height: 10),
            TextField(
                controller: c.coordNameCtrl,
                decoration:
                    _dec('Coordinator name', Icons.person_rounded)),
            const SizedBox(height: 10),
            TextField(
              controller: c.coordPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: _dec('Coordinator number', Icons.phone_rounded),
            ),
            const SizedBox(height: 14),
            Text('Ball',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final b in BallType.values)
                ChoiceChip(
                  label: Text(switch (b) {
                    BallType.leather => 'Leather',
                    BallType.cloth => 'Cloth',
                    BallType.rubber => 'Rubber',
                  }),
                  selected: c.ball == b,
                  onSelected: (sel) => c.set(() => c.ball = sel ? b : null),
                ),
            ]),
            const SizedBox(height: 14),
            Text('Game option',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              ChoiceChip(
                label: const Text('Pattam'),
                selected: c.matchFormat == MatchFormat.pattam,
                onSelected: (_) =>
                    c.set(() => c.matchFormat = MatchFormat.pattam),
              ),
              ChoiceChip(
                label: const Text('Murai'),
                selected: c.matchFormat == MatchFormat.murai,
                onSelected: (_) =>
                    c.set(() => c.matchFormat = MatchFormat.murai),
              ),
            ]),
            if (c.matchFormat == MatchFormat.murai) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                for (var n = kMinMurai; n <= kMaxMurai; n++)
                  ChoiceChip(
                    label: Text('$n Murai'),
                    selected: c.muraiCount == n,
                    onSelected: (_) => c.set(() => c.muraiCount = n),
                  ),
              ]),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _pickEnd(context),
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text(c.endDate == null
                  ? 'End date (optional)'
                  : 'Ends ${c.endDate!.day}/${c.endDate!.month}/${c.endDate!.year}'),
            ),
          ],
        );
      },
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.label,
    required this.bytes,
    required this.onTap,
    required this.onClear,
  });
  final String label;
  final Uint8List? bytes;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          color: AppTheme.fill,
          borderRadius: BorderRadius.circular(12),
          image: bytes == null
              ? null
              : DecorationImage(image: MemoryImage(bytes!), fit: BoxFit.cover),
        ),
        child: bytes == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_photo_alternate_rounded,
                        color: AppTheme.muted),
                    const SizedBox(height: 4),
                    Text(label,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                  ],
                ),
              )
            : Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  style: IconButton.styleFrom(
                      backgroundColor: Colors.black54, padding: EdgeInsets.zero),
                ),
              ),
      ),
    );
  }
}
