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
    this.seriesEnabled = false,
    this.seriesLength = 1,
    this.cleanSweepRule = false,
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

  /// When true, each fixture is a best-of-[seriesLength] series (first to
  /// ⌈N/2⌉ game-wins advances). When false, one game decides the fixture.
  final bool seriesEnabled;

  /// Number of games in a series (3/5/7). 1 = single game (default).
  final int seriesLength;

  /// When true, matches use the clean-sweep rematch rule: if the first shooter
  /// reaches the target before the opponent has batted, the opponent gets one
  /// innings to chase a tie (tie → rematch, else sweeper wins).
  final bool cleanSweepRule;

  /// Games a team must win to take a best-of series. 1 when series is off.
  int get gamesToWinSeries => seriesEnabled ? seriesLength ~/ 2 + 1 : 1;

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
    bool? seriesEnabled,
    int? seriesLength,
    bool? cleanSweepRule,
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
      seriesEnabled: seriesEnabled ?? this.seriesEnabled,
      seriesLength: seriesLength ?? this.seriesLength,
      cleanSweepRule: cleanSweepRule ?? this.cleanSweepRule,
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
        seriesEnabled,
        seriesLength,
        cleanSweepRule,
        finalRanking,
        startDate,
        createdAt,
      ];
}
