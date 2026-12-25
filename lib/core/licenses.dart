import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// 앱 버전. 설정과 라이선스 화면에 보인다. pubspec.yaml 과 같은지는 test/strings_test.dart 가 확인한다.
const appVersion = '0.2.0';

/// 라이선스 화면 첫머리의 권리 표시. 그 아래에 `Msg.ownLicenses` 를 적는다.
const appCopyright = '© 2026 이영표 (LEE YOUNGPYO)';

var _registered = false;

/// 번들한 글꼴의 라이선스 전문을 '오픈소스 라이선스' 화면에 싣는다.
void registerFontLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Hahmlet', 'Hahmlet-OFL.txt'),
      ('Noto Sans KR', 'NotoSansKR-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
}
