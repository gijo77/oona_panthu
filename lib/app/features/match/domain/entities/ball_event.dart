import 'package:equatable/equatable.dart';

class BallEvent extends Equatable {
  const BallEvent({
    required this.strikerPlayerIndex,
    required this.outcomeNotDefended,
    required this.teamPointAwarded,
    required this.out,
    this.timestamp,
    this.innings,
    this.ballIndex,
  });

  final int strikerPlayerIndex;
  final bool outcomeNotDefended; // true = not_defended, false = defended
  final bool teamPointAwarded;
  final bool out;
  final DateTime? timestamp;
  final int? innings;
  final int? ballIndex;

  @override
  List<Object?> get props =>
      [strikerPlayerIndex, outcomeNotDefended, teamPointAwarded, out, timestamp, innings, ballIndex];
}
