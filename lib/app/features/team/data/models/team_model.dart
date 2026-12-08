import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/team_entity.dart';

class TeamPlayerModel {
  const TeamPlayerModel({required this.name, this.uid});

  final String name;
  final String? uid;

  factory TeamPlayerModel.fromJson(Map<String, dynamic> json) =>
      TeamPlayerModel(
        name: (json['name'] as String?) ?? '',
        uid: json['uid'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        if (uid != null) 'uid': uid,
      };

  TeamPlayer toEntity() => TeamPlayer(name: name, uid: uid);

  static TeamPlayerModel fromEntity(TeamPlayer e) =>
      TeamPlayerModel(name: e.name, uid: e.uid);
}

class TeamModel {
  const TeamModel({
    required this.id,
    required this.name,
    required this.players,
    required this.captainIndex,
    required this.createdBy,
    this.createdAt,
    this.shortName,
  });

  final String id;
  final String name;
  final String? shortName;
  final List<TeamPlayerModel> players;
  final int captainIndex;
  final String createdBy;
  final DateTime? createdAt;

  factory TeamModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final json = doc.data()!;
    final rawPlayers = json['players'] as List<dynamic>? ?? [];
    return TeamModel(
      id: doc.id,
      name: (json['name'] as String?) ?? '',
      shortName: json['shortName'] as String?,
      players: rawPlayers
          .map((e) => TeamPlayerModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      captainIndex: (json['captainIndex'] as int?) ?? 0,
      createdBy: (json['createdBy'] as String?) ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (shortName != null && shortName!.isNotEmpty) 'shortName': shortName,
        'players': players.map((p) => p.toJson()).toList(),
        'captainIndex': captainIndex,
        'createdBy': createdBy,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };

  TeamEntity toEntity() => TeamEntity(
        id: id,
        name: name,
        players: players.map((p) => p.toEntity()).toList(),
        captainIndex: captainIndex,
        createdBy: createdBy,
        createdAt: createdAt,
        shortName: shortName,
      );

  static TeamModel fromEntity(TeamEntity e) => TeamModel(
        id: e.id,
        name: e.name,
        players: e.players.map(TeamPlayerModel.fromEntity).toList(),
        captainIndex: e.captainIndex,
        createdBy: e.createdBy,
        createdAt: e.createdAt,
        shortName: e.shortName,
      );
}
