import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// Uploads tournament banner / logo images to Firebase Storage and returns the
/// download URL. Path: `tournament_images/{ownerUid}/{tournamentId}/{kind}.jpg`
/// — the owner uid in the path lets Storage rules limit writes to the owner.
Future<String> uploadTournamentImage({
  required String ownerUid,
  required String tournamentId,
  required String kind, // 'banner' | 'logo'
  required Uint8List bytes,
}) async {
  final ref = FirebaseStorage.instance
      .ref('tournament_images/$ownerUid/$tournamentId/$kind.jpg');
  await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
  return ref.getDownloadURL();
}
