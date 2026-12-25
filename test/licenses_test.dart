import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/core/licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('번들한 글꼴과 세계 지도의 라이선스 전문이 라이선스 화면에 실린다', () async {
    LicenseRegistry.reset();
    registerLicenses();
    registerLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    expect([for (final e in entries) ...e.packages], ['Hahmlet', 'Noto Sans KR', 'world-atlas']);
    expect([for (final e in entries) e.paragraphs.first.text], everyElement(startsWith('Copyright ')));
  });

  test('세계 지도의 고지는 THIRD_PARTY_NOTICES.md 와 같다', () {
    String read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');
    expect(read('THIRD_PARTY_NOTICES.md'), contains(read('assets/map/world-atlas-ISC.txt').trim()));
  });
}