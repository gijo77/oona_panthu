import '../../domain/entities/team.dart';
import 'player_model.dart';

class TeamModel {
  const TeamModel({required this.name, required this.players});
  final String name;
  final List<PlayerModel> players;

  factory TeamModel.fromJson(Map<String, dynamic> json) {
    final list = json['players'] as List<dynamic>? ?? [];
    return TeamModel(
      name: json['name'] as String,
      players: list.map((e) => PlayerModel.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
  Map<String, dynamic> toJson() => {
        'name': name,
        'players': players.map((e) => e.toJson()).toList(),
      };

  Team toEntity() =>
      Team(name: name, players: players.map((e) => e.toEntity()).toList());
  static TeamModel fromEntity(Team t) => TeamModel(
        name: t.name,
        players: t.players.map((e) => PlayerModel.fromEntity(e)).toList(),
      );
}
