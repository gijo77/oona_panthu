import '../../domain/entities/ball_event.dart';

class BallEventModel {
  const BallEventModel({
    required this.strikerPlayerIndex,
    required this.outcomeNotDefended,
    required this.teamPointAwarded,
    required this.out,
    this.timestamp,
    this.innings,
    this.ballIndex,
  });
  final int strikerPlayerIndex;
  final bool outcomeNotDefended;
  final bool teamPointAwarded;
  final bool out;
  final DateTime? timestamp;
  final int? innings;
  final int? ballIndex;

  factory BallEventModel.fromJson(Map<String, dynamic> json) {
    final ts = json['timestamp'];
    return BallEventModel(
      strikerPlayerIndex: json['strikerPlayerIndex'] as int,
      outcomeNotDefended: json['outcomeNotDefended'] as bool,
      teamPointAwarded: json['teamPointAwarded'] as bool,
      out: json['out'] as bool,
      timestamp: ts != null ? DateTime.tryParse(ts as String) : null,
      innings: json['innings'] as int?,
      ballIndex: json['ballIndex'] as int?,
    );
  }
  Map<String, dynamic> toJson() => {
        'strikerPlayerIndex': strikerPlayerIndex,
        'outcomeNotDefended': outcomeNotDefended,
        'teamPointAwarded': teamPointAwarded,
        'out': out,
        if (timestamp != null) 'timestamp': timestamp!.toIso8601String(),
        if (innings != null) 'innings': innings,
        if (ballIndex != null) 'ballIndex': ballIndex,
      };

  BallEvent toEntity() => BallEvent(
        strikerPlayerIndex: strikerPlayerIndex,
        outcomeNotDefended: outcomeNotDefended,
        teamPointAwarded: teamPointAwarded,
        out: out,
        timestamp: timestamp,
        innings: innings,
        ballIndex: ballIndex,
      );
  static BallEventModel fromEntity(BallEvent e) => BallEventModel(
        strikerPlayerIndex: e.strikerPlayerIndex,
        outcomeNotDefended: e.outcomeNotDefended,
        teamPointAwarded: e.teamPointAwarded,
        out: e.out,
        timestamp: e.timestamp,
        innings: e.innings,
        ballIndex: e.ballIndex,
      );
}
