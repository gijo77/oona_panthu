import 'package:equatable/equatable.dart';

enum TournamentFormat { knockout, roundRobin, bracket }

enum TournamentStatus { open, active, completed }

class TournamentEntity extends Equatable {
  const TournamentEntity({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.format,
    required this.status,
    required this.teamIds,
    this.teamNames = const [],
    this.prizeCount = 1,
    this.finalRanking,
    this.startDate,
    this.createdAt,
  });

  final String id;
  final String name;
  final String createdBy;
  final TournamentFormat format;
  final TournamentStatus status;
  final List<String> teamIds;

  /// Seed team names for the [TournamentFormat.bracket] format, where slots can
  /// be free-text (not registered teams). Length == team count and drives
  /// `BracketPlan.compute`. Empty for knockout / round-robin (which use
  /// [teamIds]).
  final List<String> teamNames;

  /// Number of ranked finishing positions awarded.
  /// 1 = Winner only; 2 = + Runner-up; 3 = + Second Runner-up; 4 = + Fourth Place.
  /// Knockout with `prizeCount >= 3` adds a 3rd-place playoff between semi-final losers.
  final int prizeCount;

  /// Final finishing order, length == [prizeCount] when completed. `null` while active.
  /// Index 0 = Winner, 1 = Runner-up, 2 = Third, 3 = Fourth.
  final List<String>? finalRanking;

  final DateTime? startDate;
  final DateTime? createdAt;

  TournamentEntity copyWith({
    String? id,
    String? name,
    String? createdBy,
    TournamentFormat? format,
    TournamentStatus? status,
    List<String>? teamIds,
    List<String>? teamNames,
    int? prizeCount,
    List<String>? finalRanking,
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
      teamNames: teamNames ?? this.teamNames,
      prizeCount: prizeCount ?? this.prizeCount,
      finalRanking: finalRanking ?? this.finalRanking,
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
        teamNames,
        prizeCount,
        finalRanking,
        startDate,
        createdAt,
      ];
}
