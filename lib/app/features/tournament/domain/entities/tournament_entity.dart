import 'package:equatable/equatable.dart';

enum TournamentFormat { knockout, roundRobin }

enum TournamentStatus { open, active, completed }

class TournamentEntity extends Equatable {
  const TournamentEntity({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.format,
    required this.status,
    required this.teamIds,
    this.startDate,
    this.createdAt,
  });

  final String id;
  final String name;
  final String createdBy;
  final TournamentFormat format;
  final TournamentStatus status;
  final List<String> teamIds;
  final DateTime? startDate;
  final DateTime? createdAt;

  TournamentEntity copyWith({
    String? id,
    String? name,
    String? createdBy,
    TournamentFormat? format,
    TournamentStatus? status,
    List<String>? teamIds,
    DateTime? startDate,
    DateTime? createdAt,
  }) {
    return TournamentEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      createdBy: createdBy ?? this.createdBy,
      format: format ?? this.format,
      status: status ?? this.status,
      teamIds: teamIds ?? this.teamIds,
      startDate: startDate ?? this.startDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        createdBy,
        format,
        status,
        teamIds,
        startDate,
        createdAt,
      ];
}
