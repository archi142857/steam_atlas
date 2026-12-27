import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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

  test('출시 워크플로는 손으로만 돌고, tools/release.sh 가 찾는 비밀값을 모두 넘긴다', () {
    const ads = ['APP_ID', 'UNIT_ENTRY', 'UNIT_COMPARE'];
    final script = read('tools/release.sh');
    for (final (flow, keys, store) in [
      (
        'android-release',
        ['KEYSTORE_BASE64', 'KEYSTORE_PASSWORD', 'KEY_ALIAS', 'KEY_PASSWORD'].map((k) => 'STEAM_ATLAS_$k'),
        'ANDROID',
      ),
      ('ios-release', ['KEY_ID', 'ISSUER_ID', 'KEY_P8'].map((k) => 'ASC_$k'), 'IOS'),
    ]) {
      final text = read('.github/workflows/$flow.yml').replaceAll('\r', '');
      expect(text, contains('\non:\n  workflow_dispatch:\n'), reason: flow);
      expect(text, isNot(matches(RegExp('^  (push|schedule|pull_request|workflow_run)', multiLine: true))));
      final given = RegExp(r'(\w+): \$\{\{ secrets\.(\w+) \}\}').allMatches(text).toList();
      expect(given.map((m) => m[1]).toSet(), {...keys, for (final id in ads) 'ADMOB_${store}_$id'},
          reason: flow);
      for (final m in given) {
        expect(m[1], m[2], reason: '다른 비밀값을 넘긴다');
      }
      expect(script, matches('need ${keys.join(' ')}[\\\\\\s]+\\\$\\(ad_names $store\\)'), reason: flow);
    }
  });

  test('확인만 하는 워크플로는 비밀값을 쓰지 않고, 모두 같은 Flutter 로 빌드한다', () {
    final versions = <String?>{};
    for (final flow in ['android-build', 'android-release', 'ios-build', 'ios-release']) {
      final text = read('.github/workflows/$flow.yml');
      if (flow.endsWith('build')) expect(text, isNot(contains('secrets.')), reason: flow);
      versions.add(RegExp(r'FLUTTER_VERSION: (\S+)').firstMatch(text)![1]);
    }
    expect(versions, hasLength(1));
  });

  test('App Store 에 한국어와 영어를 쓰는 앱으로 나온다', () {
    final languages = RegExp(r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>', dotAll: true);
    final listed = RegExp('<string>(.+?)</string>').allMatches(languages.firstMatch(plist)![1]!);
    expect(listed.map((m) => m[1]).toSet(), {'en', 'ko'});
  });

  test('앱 아이콘과 시작 화면의 그림이 정해진 크기로 있다', () {
    // PNG 의 폭과 높이, 색의 종류(2 는 투명 채널이 없는 것)
    (int, int, int) png(String path) {
      final header = ByteData.sublistView(File(path).readAsBytesSync());
      return (header.getUint32(16), header.getUint32(20), header.getUint8(25));
    }

    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final images = ((jsonDecode(read('$ios/Contents.json')) as Map)['images'] as List).cast<Map>();
    for (final image in images) {
      final (width, height, colors) = png('$ios/${image['filename']}');
      expect((width, height), (1024, 1024));
      if (image['appearances'] == null) expect(colors, 2, reason: '투명 채널이 있으면 App Store 가 받지 않는다');
    }
    expect(images, hasLength(3), reason: '보통, 어둡게, 색조');

    const res = 'android/app/src/main/res';
    for (final (density, half) in [('mdpi', 2), ('hdpi', 3), ('xhdpi', 4), ('xxhdpi', 6), ('xxxhdpi', 8)]) {
      for (final (file, width, height) in [
        ('mipmap-$density/ic_launcher', 48, 48),
        ('mipmap-$density/ic_launcher_foreground', 108, 108),
        ('mipmap-$density/ic_launcher_monochrome', 108, 108),
        ('drawable-$density/splash_icon', 288, 288),
        ('drawable-$density/launch_image', 192, 72),
      ]) {
        final (w, h, _) = png('$res/$file.png');
        expect((w, h), (width * half ~/ 2, height * half ~/ 2), reason: file);
      }
    }
  });

  test('기기를 어둡게 해 두어도 시작 화면은 흰 바탕이다. 앱이 처음에는 밝게 열린다', () {
    const res = 'android/app/src/main/res';
    for (final values in ['values-v31', 'values-night-v31']) {
      expect(read('$res/$values/styles.xml'),
          contains('<item name="android:windowSplashScreenBackground">@android:color/white</item>'));
    }
    for (final values in ['values', 'values-night']) {
      expect(read('$res/$values/styles.xml'),
          contains('<item name="android:windowBackground">@drawable/launch_background</item>'));
    }
    for (final drawable in ['drawable', 'drawable-v21']) {
      expect(read('$res/$drawable/launch_background.xml'),
          contains('<item android:drawable="@android:color/white" />'));
    }
  });
}
