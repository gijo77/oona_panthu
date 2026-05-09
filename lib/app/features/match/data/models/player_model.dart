import '../../domain/entities/player.dart';

class PlayerModel {
  const PlayerModel({required this.name, this.id});
  final String name;
  final String? id;

  factory PlayerModel.fromJson(Map<String, dynamic> json) {
    return PlayerModel(
      name: json['name'] as String,
      id: json['id'] as String?,
    );
  }
  Map<String, dynamic> toJson() => {'name': name, if (id != null) 'id': id};

  Player toEntity() => Player(name: name, id: id);
  static PlayerModel fromEntity(Player e) => PlayerModel(name: e.name, id: e.id);
}
