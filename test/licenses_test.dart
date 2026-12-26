import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/core/licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');

  test('번들한 것의 라이선스 전문이 라이선스 화면에 실린다', () async {
    LicenseRegistry.reset();
    registerLicenses();
    registerLicenses();
    const ours = ['Hahmlet', 'Noto Sans KR', 'world-atlas'];
    Future<List<LicenseEntry>> listed(TargetPlatform platform) {
      debugDefaultTargetPlatformOverride = platform;
      return LicenseRegistry.licenses.toList().whenComplete(() => debugDefaultTargetPlatformOverride = null);
    }

    final ios = await listed(TargetPlatform.iOS);
    expect([for (final e in ios) ...e.packages], ours);
    expect([for (final e in ios) e.paragraphs.first.text], everyElement(startsWith('Copyright ')));

    // 안드로이드에서는 Gradle 이 받아 오는 라이브러리의 것도 싣는다
    final android = await listed(TargetPlatform.android);
    expect([for (final e in android.take(3)) ...e.packages], ours);
    String text(String name) => [
          for (final e in android)
            if (e.packages.contains(name)) ...e.paragraphs.map((p) => p.text)
        ].join('\n');
    for (final name in ['AndroidX', 'Guava', 'Kotlin', 'Okio']) {
      expect(text(name), contains('TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION'),
          reason: name);
    }
    expect(text('Protocol Buffers'), contains('Copyright 2008, Google Inc.'));
    expect(text('Checker Framework qualifiers'), contains('Copyright 2004-present by the Checker Framework'));
    expect(text('Animal Sniffer'), contains('Permission is hereby granted'), reason: '광고 SDK 안에 든 것');
  });

  test('안드로이드 라이브러리의 목록이 지금 쓰는 광고 SDK 와 맞다', () {
    // 멈추면 안드로이드 앱을 다시 빌드하고 tools/build_android_licenses.py 를 돌린다
    final packages = (jsonDecode(read('.dart_tool/package_config.json')) as Map)['packages'] as List;
    final plugin = packages.cast<Map>().firstWhere((p) => p['name'] == 'google_mobile_ads')['rootUri'];
    final gradle = File.fromUri(Uri.parse('$plugin/android/build.gradle')).readAsStringSync();
    final sdk = RegExp(r'com\.google\.android\.gms:play-services-ads:[\d.]+').firstMatch(gradle)![0];
    expect((jsonDecode(read('assets/licenses/android.json')) as Map)['libraries'], contains(sdk));
  });

  test('세계 지도의 고지는 THIRD_PARTY_NOTICES.md 와 같다', () {
    expect(read('THIRD_PARTY_NOTICES.md'), contains(read('assets/map/world-atlas-ISC.txt').trim()));
  });
}
