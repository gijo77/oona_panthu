import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens WhatsApp with [text] pre-filled (works with both WhatsApp and
/// WhatsApp Business via the `wa.me` universal link). If WhatsApp can't be
/// opened, falls back to the system share sheet.
Future<void> shareOnWhatsApp(String text) async {
  final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (ok) return;
  } catch (_) {
    // fall through to the generic share sheet
  }
  await Share.share(text);
}
