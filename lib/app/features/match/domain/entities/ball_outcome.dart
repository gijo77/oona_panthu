import 'package:equatable/equatable.dart';

enum BallOutcomeType { notDefended, defended }

class BallOutcome extends Equatable {
  const BallOutcome(this.type);
  final BallOutcomeType type;
  @override
  List<Object?> get props => [type];
}
