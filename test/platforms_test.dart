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

  test('App Store 에 한국어와 영어를 쓰는 앱으로 나온다', () {
    final languages = RegExp(r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>', dotAll: true);
    final listed = RegExp('<string>(.+?)</string>').allMatches(languages.firstMatch(plist)![1]!);
    expect(listed.map((m) => m[1]).toSet(), {'en', 'ko'});
  });
}
