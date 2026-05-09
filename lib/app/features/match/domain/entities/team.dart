import 'package:equatable/equatable.dart';

import 'player.dart';

class Team extends Equatable {
  const Team({required this.name, required this.players});

  final String name;
  final List<Player> players;

  Team copyWith({String? name, List<Player>? players}) {
    return Team(
      name: name ?? this.name,
      players: players ?? this.players,
    );
  }

  @override
  List<Object?> get props => [name, players];
}
