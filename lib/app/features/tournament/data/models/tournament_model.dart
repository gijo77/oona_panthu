import '../../domain/entities/tournament_entity.dart';

class TournamentModel {
  const TournamentModel({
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
  final String format;
  final String status;
  final List<String> teamIds;
  final DateTime? startDate;
  final DateTime? createdAt;

  static TournamentFormat _formatFromString(String s) {
    return s == 'roundRobin' ? TournamentFormat.roundRobin : TournamentFormat.knockout;
  }

  static String _formatToString(TournamentFormat f) {
    return f == TournamentFormat.roundRobin ? 'roundRobin' : 'knockout';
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
    return TournamentModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      createdBy: json['createdBy'] as String? ?? '',
      format: json['format'] as String? ?? 'knockout',
      status: json['status'] as String? ?? 'open',
      teamIds: rawTeams.map((e) => e as String).toList(),
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdBy': createdBy,
        'format': format,
        'status': status,
        'teamIds': teamIds,
        if (startDate != null) 'startDate': startDate!.toIso8601String(),
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      };

  TournamentEntity toEntity() => TournamentEntity(
        id: id,
        name: name,
        createdBy: createdBy,
        format: _formatFromString(format),
        status: _statusFromString(status),
        teamIds: teamIds,
        startDate: startDate,
        createdAt: createdAt,
      );

  static TournamentModel fromEntity(TournamentEntity e) => TournamentModel(
        id: e.id,
        name: e.name,
        createdBy: e.createdBy,
        format: _formatToString(e.format),
        status: _statusToString(e.status),
        teamIds: e.teamIds,
        startDate: e.startDate,
        createdAt: e.createdAt,
      );
}
