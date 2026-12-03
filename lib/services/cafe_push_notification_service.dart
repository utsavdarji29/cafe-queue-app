import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api_service.dart';

class CafePushNotificationService {
  CafePushNotificationService(this._api);

  final ApiService _api;
  FirebaseMessaging? _messaging;
  StreamSubscription<String>? _tokenChanges;
  String? _registeredToken;
  int _generation = 0;
  Future<void> _deviceUpdate = Future.value();

  static Future<FirebaseMessaging?> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    await Firebase.initializeApp();
    return FirebaseMessaging.instance;
  }

  void attach(FirebaseMessaging messaging) => _messaging = messaging;

  Future<void> registerDevice() async {
    final messaging = _messaging;
    if (messaging == null) return;
    final generation = ++_generation;
    try {
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus != AuthorizationStatus.authorized ||
          generation != _generation) {
        return;
      }
      await _tokenChanges?.cancel();
      if (generation != _generation) return;
      // HTTP v1 token sends use legacy registration tokens, not installation IDs.
      // ignore: deprecated_member_use
      _tokenChanges = messaging.onTokenRefresh.listen((token) {
        unawaited(_syncToken(token, generation));
      });
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _syncToken(token, generation);
    } catch (_) {
      // Firebase availability must never prevent use of the inbox.
    }
  }

  Future<void> _syncToken(String token, int generation) {
    _deviceUpdate = _deviceUpdate.then((_) async {
      if (generation != _generation) return;
      try {
        final previous = _registeredToken;
        await _api.updateCafePushDevice(token);
        _registeredToken = token;
        if (previous != null && previous != token) {
          await _api.updateCafePushDevice(previous, revoke: true);
        }
      } catch (_) {
        // Registration is retried on the next launch or token change.
      }
    });
    return _deviceUpdate;
  }

  Future<void> unregisterDevice() async {
    ++_generation;
    final messaging = _messaging;
    try {
      await _tokenChanges?.cancel();
      _tokenChanges = null;
      if (messaging == null) return;
      await _deviceUpdate;
      final token = _registeredToken;
      if (token != null) await _api.updateCafePushDevice(token, revoke: true);
    } catch (_) {
      // Account logout must continue even when the deleted account returns 401.
    } finally {
      _tokenChanges = null;
      _registeredToken = null;
      if (messaging != null) {
        try {
          await messaging.deleteToken().timeout(const Duration(seconds: 3));
        } catch (_) {
          // No account details are present in background push payloads.
        }
      }
    }
  }
}
