import '../../../match/domain/entities/match_format.dart';
import '../../domain/entities/tournament_entity.dart';

class TournamentModel {
  const TournamentModel({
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
    this.endDate,
    this.bannerUrl,
    this.logoUrl,
    this.groundName,
    this.location,
    this.coordinatorName,
    this.coordinatorPhone,
    this.ballType,
    this.matchFormat = 'pattam',
    this.muraiCount,
    this.awards = const {},
  });

  final String id;
  final String name;
  final String createdBy;
  final String format;
  final String status;
  final List<String> teamIds;
  final List<String> teamNames;
  final int prizeCount;
  final bool seriesEnabled;
  final int seriesLength;
  final bool cleanSweepRule;
  final List<String>? finalRanking;
  final DateTime? startDate;
  final DateTime? createdAt;
  final DateTime? endDate;
  final String? bannerUrl;
  final String? logoUrl;
  final String? groundName;
  final String? location;
  final String? coordinatorName;
  final String? coordinatorPhone;
  final String? ballType;
  final String matchFormat;
  final int? muraiCount;
  final Map<String, String> awards;

  static TournamentFormat _formatFromString(String s) {
    switch (s) {
      case 'roundRobin':
        return TournamentFormat.roundRobin;
      case 'bracket':
        return TournamentFormat.bracket;
      case 'leagueKnockout':
        return TournamentFormat.leagueKnockout;
      default:
        return TournamentFormat.knockout;
    }
  }

  static String _formatToString(TournamentFormat f) {
    switch (f) {
      case TournamentFormat.roundRobin:
        return 'roundRobin';
      case TournamentFormat.bracket:
        return 'bracket';
      case TournamentFormat.leagueKnockout:
        return 'leagueKnockout';
      case TournamentFormat.knockout:
        return 'knockout';
    }
  }

  static TournamentStatus _statusFromString(String s) {
    switch (s) {
      case 'active':
        return TournamentStatus.active;
      case 'completed':
        return TournamentStatus.completed;
      default:
        return TournamentStatus.open;
    }
  }

  static String _statusToString(TournamentStatus s) {
    switch (s) {
      case TournamentStatus.active:
        return 'active';
      case TournamentStatus.completed:
        return 'completed';
      case TournamentStatus.open:
        return 'open';
    }
  }

  factory TournamentModel.fromJson(Map<String, dynamic> json) {
    final rawTeams = json['teamIds'] as List<dynamic>? ?? [];
    final rawNames = json['teamNames'] as List<dynamic>? ?? [];
    final rawRanking = json['finalRanking'] as List<dynamic>?;
    return TournamentModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      format: json['format'] as String? ?? 'knockout',
      status: json['status'] as String? ?? 'open',
      teamIds: rawTeams.map((e) => e as String).toList(),
      teamNames: rawNames.map((e) => e as String).toList(),
      prizeCount: (json['prizeCount'] as num?)?.toInt() ?? 1,
      seriesEnabled: json['seriesEnabled'] as bool? ?? false,
      seriesLength: (json['seriesLength'] as num?)?.toInt() ?? 1,
      cleanSweepRule: json['cleanSweepRule'] as bool? ?? false,
      finalRanking: rawRanking?.map((e) => e as String).toList(),
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      endDate: json['endDate'] != null
          ? DateTime.tryParse(json['endDate'] as String)
          : null,
      bannerUrl: json['bannerUrl'] as String?,
      logoUrl: json['logoUrl'] as String?,
      groundName: json['groundName'] as String?,
      location: json['location'] as String?,
      coordinatorName: json['coordinatorName'] as String?,
      coordinatorPhone: json['coordinatorPhone'] as String?,
      ballType: json['ballType'] as String?,
      matchFormat: json['matchFormat'] as String? ?? 'pattam',
      muraiCount: (json['muraiCount'] as num?)?.toInt(),
      awards: {
        for (final e in (json['awards'] as Map<String, dynamic>? ?? {}).entries)
          e.key: e.value as String,
      },
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdBy': createdBy,
        'format': format,
        'status': status,
        'teamIds': teamIds,
        if (teamNames.isNotEmpty) 'teamNames': teamNames,
        'prizeCount': prizeCount,
        if (seriesEnabled) 'seriesEnabled': seriesEnabled,
        if (seriesLength != 1) 'seriesLength': seriesLength,
        if (cleanSweepRule) 'cleanSweepRule': cleanSweepRule,
        if (finalRanking != null) 'finalRanking': finalRanking,
        if (startDate != null) 'startDate': startDate!.toIso8601String(),
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
        if (endDate != null) 'endDate': endDate!.toIso8601String(),
        if (bannerUrl != null) 'bannerUrl': bannerUrl,
        if (logoUrl != null) 'logoUrl': logoUrl,
        if (groundName != null && groundName!.isNotEmpty)
          'groundName': groundName,
        if (location != null && location!.isNotEmpty) 'location': location,
        if (coordinatorName != null && coordinatorName!.isNotEmpty)
          'coordinatorName': coordinatorName,
        if (coordinatorPhone != null && coordinatorPhone!.isNotEmpty)
          'coordinatorPhone': coordinatorPhone,
        if (ballType != null) 'ballType': ballType,
        if (matchFormat != 'pattam') 'matchFormat': matchFormat,
        if (muraiCount != null) 'muraiCount': muraiCount,
        if (awards.isNotEmpty) 'awards': awards,
      };

  TournamentEntity toEntity() => TournamentEntity(
        id: id,
        name: name,
        createdBy: createdBy,
        format: _formatFromString(format),
        status: _statusFromString(status),
        teamIds: teamIds,
        teamNames: teamNames,
        prizeCount: prizeCount,
        seriesEnabled: seriesEnabled,
        seriesLength: seriesLength,
        cleanSweepRule: cleanSweepRule,
        finalRanking: finalRanking,
        startDate: startDate,
        createdAt: createdAt,
        endDate: endDate,
        bannerUrl: bannerUrl,
        logoUrl: logoUrl,
        groundName: groundName,
        location: location,
        coordinatorName: coordinatorName,
        coordinatorPhone: coordinatorPhone,
        ballType: BallType.fromString(ballType),
        matchFormat: MatchFormat.fromString(matchFormat),
        muraiCount: muraiCount,
        awards: awards,
      );

  static TournamentModel fromEntity(TournamentEntity e) => TournamentModel(
        id: e.id,
        name: e.name,
        createdBy: e.createdBy,
        format: _formatToString(e.format),
        status: _statusToString(e.status),
        teamIds: e.teamIds,
        teamNames: e.teamNames,
        prizeCount: e.prizeCount,
        seriesEnabled: e.seriesEnabled,
        seriesLength: e.seriesLength,
        cleanSweepRule: e.cleanSweepRule,
        finalRanking: e.finalRanking,
        startDate: e.startDate,
        createdAt: e.createdAt,
        endDate: e.endDate,
        bannerUrl: e.bannerUrl,
        logoUrl: e.logoUrl,
        groundName: e.groundName,
        location: e.location,
        coordinatorName: e.coordinatorName,
        coordinatorPhone: e.coordinatorPhone,
        ballType: e.ballType?.name,
        matchFormat: e.matchFormat.name,
        muraiCount: e.muraiCount,
        awards: e.awards,
      );
}
