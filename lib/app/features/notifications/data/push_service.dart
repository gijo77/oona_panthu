import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'notification_repository.dart';

/// Registers this device for push notifications and keeps its token current.
///
/// Mobile only: web push needs a VAPID key and service worker that this app
/// does not configure, so on web this is a no-op.
class PushService {
  PushService(this._repo);
  final NotificationRepository _repo;

  StreamSubscription<String>? _refreshSub;

  Future<void> register(String uid) async {
    if (kIsWeb) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final platform = defaultTargetPlatform.name;
      final token = await messaging.getToken();
      if (token != null) await _repo.saveToken(uid, token, platform);
      await _refreshSub?.cancel();
      _refreshSub = messaging.onTokenRefresh
          .listen((t) => _repo.saveToken(uid, t, platform));
    } catch (e) {
      // Push is best-effort (e.g. APNs not configured on iOS); never crash.
      debugPrint('Push registration skipped: $e');
    }
  }

  void dispose() => _refreshSub?.cancel();
}
