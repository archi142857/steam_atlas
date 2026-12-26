import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/core/licenses.dart';

/// 안드로이드와 iOS 설정이 앱 코드와 맞는지 본다. `flutter create` 를 다시 돌리면 기본값으로 돌아가는 것들이다.
void main() {
  String read(String path) => File(path).readAsStringSync();
  final manifest = read('android/app/src/main/AndroidManifest.xml');
  final plist = read('ios/Runner/Info.plist');

  test('앱 ID 가 안드로이드와 iOS 에서 같다', () {
    final gradle = read('android/app/build.gradle.kts');
    expect(gradle, contains('applicationId = "$appId"'));
    expect(gradle, contains('namespace = "$appId"'));
    final activity = 'android/app/src/main/kotlin/${appId.replaceAll('.', '/')}/MainActivity.kt';
    expect(read(activity), contains('package $appId'));

    final ids = RegExp('PRODUCT_BUNDLE_IDENTIFIER = (.+);')
        .allMatches(read('ios/Runner.xcodeproj/project.pbxproj'))
        .map((m) => m[1]);
    expect(ids.toSet(), {appId, '$appId.RunnerTests'});
  });

  test('기기에 보이는 이름은 Steam Atlas 다', () {
    expect(manifest, contains('android:label="Steam Atlas"'));
    for (final key in ['CFBundleDisplayName', 'CFBundleName']) {
      expect(plist, matches(RegExp('<key>$key</key>\\s*<string>Steam Atlas</string>')), reason: key);
    }
  });

  test('릴리스 빌드에서도 온라인 지도의 타일을 받는다', () {
    expect(manifest, contains('<uses-permission android:name="android.permission.INTERNET"/>'));
  });

  test('광고 ID 를 쓰지 않는다: 안드로이드는 권한을 빼고, iOS 는 추적 허락을 묻지 않는다', () {
    for (final permission in [
      'com.google.android.gms.permission.AD_ID',
      'android.permission.ACCESS_ADSERVICES_AD_ID',
      'android.permission.ACCESS_ADSERVICES_TOPICS',
      'android.permission.ACCESS_ADSERVICES_ATTRIBUTION',
    ]) {
      expect(manifest, contains('<uses-permission android:name="$permission" tools:node="remove"/>'));
    }
    expect(plist, isNot(contains('NSUserTrackingUsageDescription')));
  });

  test('저장소에는 구글의 시험용 광고 ID 만 있다', () {
    const google = 'ca-app-pub-3940256099942544';
    final found = <String, Set<String?>>{};
    for (final path in [
      'android',
      'ios',
      'lib',
      'test',
      'tools',
      '.github',
      'docs',
      'README.md',
      'RELEASE.md'
    ]) {
      final files = FileSystemEntity.isDirectorySync(path)
          ? Directory(path).listSync(recursive: true).whereType<File>()
          : [File(path)];
      for (final f in files) {
        final ids =
            RegExp(r'ca-app-pub-\d+').allMatches(String.fromCharCodes(f.readAsBytesSync())).map((m) => m[0]);
        if (ids.isNotEmpty) found[f.path.replaceAll(r'\', '/')] = ids.toSet();
      }
    }
    expect(found.keys,
        containsAll(['android/app/build.gradle.kts', 'ios/Flutter/AdMob.xcconfig', 'lib/core/ads.dart']));
    expect(found.values, everyElement({google}), reason: '$found');
  });

  test('광고 앱 ID 가 안드로이드와 iOS 설정에 이어져 있다', () {
    // 없으면 앱이 켜지다가 멈춘다
    expect(manifest, contains(r'android:value="${adMobAppId}"'));
    expect(read('android/app/build.gradle.kts'), contains('manifestPlaceholders["adMobAppId"] = adMobAppId'));
    expect(
        plist, matches(RegExp(r'<key>GADApplicationIdentifier</key>\s*<string>\$\(ADMOB_APP_ID\)</string>')));
    for (final build in ['Debug', 'Release']) {
      expect(read('ios/Flutter/$build.xcconfig'), contains('#include "AdMob.xcconfig"'), reason: build);
    }
  });

  test('릴리스 안드로이드 앱이 켜지는 데 필요한 R8 규칙이 있다', () {
    // 없으면 광고 SDK 가 쓰는 데이터베이스를 만들지 못해서 켜자마자 죽는다. 디버그 앱에서는 보이지 않는다
    final rules = read('android/app/proguard-rules.pro');
    for (final type in ['androidx.room.RoomDatabase', 'androidx.work.InputMerger']) {
      expect(rules, contains('-keep class * extends $type { <init>(); }'));
    }
  });

  test('App Store 에 한국어와 영어를 쓰는 앱으로 나온다', () {
    final languages = RegExp(r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>', dotAll: true);
    final listed = RegExp('<string>(.+?)</string>').allMatches(languages.firstMatch(plist)![1]!);
    expect(listed.map((m) => m[1]).toSet(), {'en', 'ko'});
  });
}
