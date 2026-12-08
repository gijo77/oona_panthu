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
    this.shortName,
  });

  final String id;
  final String name;

  /// 7–9 entries: first 7 are starters, last 1–2 are optional substitutes
  final List<TeamPlayer> players;

  /// Index into [players] who is the captain
  final int captainIndex;

  final String createdBy;
  final DateTime? createdAt;

  /// Short code shown on cards, e.g. "KA". Null = derive from [name].
  final String? shortName;

  String get displayShortName {
    final s = shortName?.trim();
    if (s != null && s.isNotEmpty) return s;
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '?';
    final initials = words.map((w) => w[0]).take(3).join();
    return initials.toUpperCase();
  }

  TeamPlayer get captain => players[captainIndex];

  TeamEntity copyWith({
    String? name,
    List<TeamPlayer>? players,
    int? captainIndex,
    String? shortName,
  }) =>
      TeamEntity(
        id: id,
        name: name ?? this.name,
        players: players ?? this.players,
        captainIndex: captainIndex ?? this.captainIndex,
        createdBy: createdBy,
        createdAt: createdAt,
        shortName: shortName ?? this.shortName,
      );

  @override
  List<Object?> get props => [id, name, players, captainIndex, createdBy, createdAt, shortName];
}
