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

    final other = await listed(TargetPlatform.windows);
    expect([for (final e in other) ...e.packages], ours);
    expect([for (final e in other) e.paragraphs.first.text], everyElement(startsWith('Copyright ')));

    // 안드로이드와 iOS 에서는 패키지가 받아 오는 네이티브 라이브러리의 것도 싣는다
    void expectNative(List<LicenseEntry> entries, Map<String, String> texts) {
      expect([for (final e in entries.take(3)) ...e.packages], ours);
      texts.forEach((name, part) {
        final text = [
          for (final e in entries)
            if (e.packages.contains(name)) ...e.paragraphs.map((p) => p.text)
        ].join('\n');
        expect(text, contains(part), reason: name);
      });
    }

    const apache = 'TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION';
    expectNative(await listed(TargetPlatform.android), {
      for (final name in ['AndroidX', 'Guava', 'Kotlin', 'Okio']) name: apache,
      'Protocol Buffers': 'Copyright 2008, Google Inc.',
      'Checker Framework qualifiers': 'Copyright 2004-present by the Checker Framework',
      'Animal Sniffer': 'Permission is hereby granted', // 광고 SDK 안에 든 것
    });
    final ios = await listed(TargetPlatform.iOS);
    expectNative(ios, {
      for (final name in ['CCTZ', 'OpenSSL', 'TCMalloc']) name: apache,
      'NanoPB': 'Copyright (c) 2011 Petteri Aimonen',
      'OpenMeasurement': 'Open Measurement (OM) License, V 1.0',
    });
    expect({for (final e in ios.skip(3)) ...e.packages}, hasLength(5));
  });

  test('네이티브 라이브러리의 목록이 지금 쓰는 광고 SDK 와 맞고 그 플랫폼의 앱에만 들어간다', () {
    // 멈추면 tools/build_android_licenses.py 나 tools/build_ios_licenses.py 를 다시 돌린다(쓰는 법은 파일 첫머리에 있다)
    final packages = (jsonDecode(read('.dart_tool/package_config.json')) as Map)['packages'] as List;
    final plugin = packages.cast<Map>().firstWhere((p) => p['name'] == 'google_mobile_ads')['rootUri'];
    String inPlugin(String file, String pattern) =>
        RegExp(pattern).firstMatch(File.fromUri(Uri.parse('$plugin/$file')).readAsStringSync())![1]!;
    List libraries(String platform) {
      expect(read('pubspec.yaml'),
          contains('- path: assets/licenses/$platform.json\n      platforms: [$platform]\n'));
      return (jsonDecode(read('assets/licenses/$platform.json')) as Map)['libraries'] as List;
    }

    expect(libraries('android'),
        contains(inPlugin('android/build.gradle', r'(com\.google\.android\.gms:play-services-ads:[\d.]+)')));

    // Xcode 는 패키지에 적힌 버전부터 다음 큰 버전 앞까지에서 가장 새것을 받는다
    int number(String version) => version.split('.').map(int.parse).reduce((n, part) => n * 1000 + part);
    final from =
        number(inPlugin('ios/google_mobile_ads/Package.swift', r'google-mobile-ads", from: "([\d.]+)"'));
    final sdk = libraries('ios').cast<String>().firstWhere((x) => x.startsWith('GoogleMobileAds:'));
    expect(number(sdk.split(':').last), inInclusiveRange(from, (from ~/ 1000000 + 1) * 1000000 - 1));
  });

  test('세계 지도의 고지는 THIRD_PARTY_NOTICES.md 와 같다', () {
    expect(read('THIRD_PARTY_NOTICES.md'), contains(read('assets/map/world-atlas-ISC.txt').trim()));
  });
}
