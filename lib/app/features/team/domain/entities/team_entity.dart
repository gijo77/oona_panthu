import 'package:equatable/equatable.dart';

class TeamPlayer extends Equatable {
  const TeamPlayer({
    required this.name,
    this.uid,
  });

  /// Display name (either from registered profile or manually typed)
  final String name;

  /// Firebase Auth UID — non-null if selected from registered users list
  final String? uid;

  TeamPlayer copyWith({String? name, String? uid}) =>
      TeamPlayer(name: name ?? this.name, uid: uid ?? this.uid);

  @override
  List<Object?> get props => [name, uid];
}

class TeamEntity extends Equatable {
  const TeamEntity({
    required this.id,
    required this.name,
    required this.players,
    required this.captainIndex,
    required this.createdBy,
    this.createdAt,
  });

  final String id;
  final String name;

  /// 7–9 entries: first 7 are starters, last 1–2 are optional substitutes
  final List<TeamPlayer> players;

  /// Index into [players] who is the captain
  final int captainIndex;

  final String createdBy;
  final DateTime? createdAt;

  TeamPlayer get captain => players[captainIndex];

  TeamEntity copyWith({
    String? name,
    List<TeamPlayer>? players,
    int? captainIndex,
  }) =>
      TeamEntity(
        id: id,
        name: name ?? this.name,
        players: players ?? this.players,
        captainIndex: captainIndex ?? this.captainIndex,
        createdBy: createdBy,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [id, name, players, captainIndex, createdBy, createdAt];
}
