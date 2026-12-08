import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth.dart';
import '../data/notification_repository.dart';
import '../data/push_service.dart';
import '../domain/notification_entity.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  ));
});

final notificationsProvider =
    StreamProvider.autoDispose<List<NotificationEntity>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(notificationRepositoryProvider).watch(uid);
});

final unreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  final list = ref.watch(notificationsProvider).valueOrNull ?? const [];
  return list.where((n) => !n.read).length;
});

/// Registers the device for push once per signed-in user. Watch it from a
/// screen that is shown after login.
final pushRegistrationProvider = Provider<void>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return;
  final service = PushService(ref.watch(notificationRepositoryProvider));
  ref.onDispose(service.dispose);
  service.register(uid);
});
