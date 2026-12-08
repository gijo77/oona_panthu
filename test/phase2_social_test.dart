import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/follow/data/follow_repository.dart';
import 'package:oona_panthu/app/features/follow/domain/follow_entity.dart';
import 'package:oona_panthu/app/features/notifications/domain/notification_entity.dart';

void main() {
  test('follow doc id matches the Firestore rule (followerUid_targetId)', () {
    expect(FollowRepository.docId('u1', 't9'), 'u1_t9');
  });

  test('follow and notification kinds parse with safe defaults', () {
    expect(FollowType.fromString('tournament'), FollowType.tournament);
    expect(FollowType.fromString('player'), FollowType.player);
    expect(FollowType.fromString(null), FollowType.player);
    expect(NotificationKind.fromString('tournament'), NotificationKind.tournament);
    expect(NotificationKind.fromString('anything'), NotificationKind.match);
  });
}
