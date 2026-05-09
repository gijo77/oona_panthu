import 'package:equatable/equatable.dart';

class Player extends Equatable {
  const Player({required this.name, this.id});

  final String name;
  final String? id;

  Player copyWith({String? name, String? id}) {
    return Player(name: name ?? this.name, id: id ?? this.id);
  }

  @override
  List<Object?> get props => [name, id];
}
