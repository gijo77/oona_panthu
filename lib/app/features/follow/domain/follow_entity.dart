import 'package:equatable/equatable.dart';

enum FollowType {
  player,
  tournament;

  static FollowType fromString(String? s) =>
      s == 'tournament' ? FollowType.tournament : FollowType.player;
}

/// "[followerUid] follows [targetId]". A player target is a user uid; a
/// tournament target is a tournament id.
class FollowEntity extends Equatable {
  const FollowEntity({
    required this.followerUid,
    required this.targetId,
    required this.type,
    required this.targetName,
    this.createdAt,
  });

  final String followerUid;
  final String targetId;
  final FollowType type;
  final String targetName;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [followerUid, targetId, type, targetName];
}
