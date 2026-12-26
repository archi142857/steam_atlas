import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// 앱 버전. 설정과 라이선스 화면에 보인다. pubspec.yaml 과 같은지는 test/strings_test.dart 가 확인한다.
const appVersion = '0.2.1';

/// 앱 ID. `android/` 와 `ios/` 에도 같은 값이 있다(같은지는 test/platforms_test.dart 가 확인한다).
/// 온라인 지도의 타일을 받을 때 어느 앱인지 이 이름으로 밝힌다.
const appId = 'com.steamatlas.app';

/// 라이선스 화면 첫머리의 권리 표시. 그 아래에 `Msg.ownLicenses` 와 `Msg.illustrationRights` 를 한 줄씩 적는다.
const appCopyright = '© 2026 이영표 (LEE YOUNGPYO)';

var _registered = false;

/// 번들한 글꼴, 세계 지도와 네이티브 라이브러리의 라이선스 전문을 '오픈소스 라이선스' 화면에 싣는다.
/// Dart 패키지와 Flutter 의 것은 Flutter 가 싣는다.
void registerLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Hahmlet', 'fonts/Hahmlet-OFL.txt'),
      ('Noto Sans KR', 'fonts/NotoSansKR-OFL.txt'),
      ('world-atlas', 'map/world-atlas-ISC.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/$file'));
    }

    // 패키지가 받아 오는 네이티브 라이브러리의 것은 그 플랫폼의 앱에만 넣는다(pubspec.yaml).
    // 파일은 tools/build_android_licenses.py 와 tools/build_ios_licenses.py 가 만든다
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android when !kIsWeb => 'android',
      TargetPlatform.iOS when !kIsWeb => 'ios',
      _ => null,
    };
    if (platform == null) return;
    final native = jsonDecode(await rootBundle.loadString('assets/licenses/$platform.json')) as Map;
    for (final notice in (native['notices'] as List).cast<Map>()) {
      yield LicenseEntryWithLineBreaks((notice['names'] as List).cast(), notice['text'] as String);
    }
  });
}
