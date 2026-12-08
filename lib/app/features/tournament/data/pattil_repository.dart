import 'package:cloud_firestore/cloud_firestore.dart';

/// A "Pattil": the organiser marks a player who hit the special spot with a
/// leg shot so the ball went through and hit the target spot.
class PattilEntry {
  const PattilEntry({
    required this.id,
    required this.playerName,
    required this.teamName,
    this.matchLabel,
    this.createdAt,
  });

  final String id;
  final String playerName;
  final String teamName;
  final String? matchLabel;
  final DateTime? createdAt;
}

/// `tournaments/{id}/pattil/{entryId}` — added and removed manually by the
/// tournament organiser (see firestore.rules).
class PattilRepository {
  PattilRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String tournamentId) =>
      _db.collection('tournaments').doc(tournamentId).collection('pattil');

  Stream<List<PattilEntry>> watch(String tournamentId) {
    return _col(tournamentId).snapshots().map((snap) {
      final list = snap.docs.map((d) {
        final j = d.data();
        return PattilEntry(
          id: d.id,
          playerName: (j['playerName'] as String?) ?? '',
          teamName: (j['teamName'] as String?) ?? '',
          matchLabel: j['matchLabel'] as String?,
          createdAt: (j['createdAt'] as Timestamp?)?.toDate(),
        );
      }).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  Future<void> add(
    String tournamentId, {
    required String playerName,
    required String teamName,
    String? matchLabel,
  }) {
    return _col(tournamentId).add({
      'playerName': playerName,
      'teamName': teamName,
      if (matchLabel != null && matchLabel.isNotEmpty) 'matchLabel': matchLabel,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> remove(String tournamentId, String entryId) =>
      _col(tournamentId).doc(entryId).delete();
}

/// Number of Pattils per player, most first.
List<MapEntry<String, int>> pattilCounts(List<PattilEntry> entries) {
  final counts = <String, int>{};
  for (final e in entries) {
    counts[e.playerName] = (counts[e.playerName] ?? 0) + 1;
  }
  return counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
}
