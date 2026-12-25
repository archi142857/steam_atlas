import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// 앱 버전. 설정과 라이선스 화면에 보인다. pubspec.yaml 과 같은지는 test/strings_test.dart 가 확인한다.
const appVersion = '0.2.1';

/// 라이선스 화면 첫머리의 권리 표시. 그 아래에 `Msg.ownLicenses` 와 `Msg.illustrationRights` 를 한 줄씩 적는다.
const appCopyright = '© 2026 이영표 (LEE YOUNGPYO)';

var _registered = false;

/// 번들한 글꼴과 세계 지도의 라이선스 전문을 '오픈소스 라이선스' 화면에 싣는다.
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
  });
}
