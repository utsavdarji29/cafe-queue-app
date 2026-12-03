import 'dart:io';

import 'package:cafe_queue_app/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release builds talk to the live QueueEasy server over https', () {
    expect(AppConfig.liveHost, 'https://queueeasy.in');
  });

  test('debug builds keep using the local backend', () {
    expect(AppConfig.baseUrl, '${AppConfig.devHost}/api');
    expect(AppConfig.uploadsBaseUrl, AppConfig.devHost);
  });

  test('plain http is allowed only in debug and profile builds', () {
    final main = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(main, isNot(contains('usesCleartextTraffic')));
    expect(main, contains('android.permission.INTERNET'));

    for (final buildType in ['debug', 'profile']) {
      final manifest = File('android/app/src/$buildType/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:usesCleartextTraffic="true"'), reason: buildType);
    }
  });
}
