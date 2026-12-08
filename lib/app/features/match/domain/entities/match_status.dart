import 'package:equatable/equatable.dart';

enum MatchStatusEnum { created, toss, innings1, innings2, completed, paused, cancelled }

class MatchStatus extends Equatable {
  const MatchStatus(this.value);
  final MatchStatusEnum value;
  @override
  List<Object?> get props => [value];
}
