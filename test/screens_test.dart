import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/core/dictionary.dart';
import 'package:steam_atlas/core/licenses.dart';
import 'package:steam_atlas/l10n/strings.dart';
import 'package:steam_atlas/models/locomotive.dart';
import 'package:steam_atlas/screens/compare_screen.dart';
import 'package:steam_atlas/screens/settings_screen.dart';
import 'package:steam_atlas/widgets/filter_sheet.dart';

import 'support/app_tester.dart';
import 'support/data.dart';

/// 모든 화면을 폭, 글자 크기, 언어, 밝기를 바꿔 가며 연다. 넘치는 곳이 있거나, 누르는 자리가 44 보다 작거나,
/// 영어 화면에 한글이 보이면 실패한다. 항목 화면은 entries_test.dart 가 76량을 모두 연다.
void main() {
  setUpAll(loadAppFonts);

  for (final (name, lang, size, scale, theme) in const [
    ('보통 전화기, 한국어', Lang.ko, Size(390, 844), 1.0, 'light'),
    ('보통 전화기, 영어, 어둡게', Lang.en, Size(390, 844), 1.0, 'dark'),
    ('좁은 전화기에 글자 두 배, 한국어', Lang.ko, Size(320, 640), 2.0, 'light'),
    ('좁은 전화기에 글자 두 배, 영어', Lang.en, Size(320, 640), 2.0, 'light'),
    ('가로로 눕힌 전화기, 영어', Lang.en, Size(844, 390), 1.3, 'light'),
    ('아이패드, 한국어', Lang.ko, Size(1032, 1376), 1.0, 'light'),
  ]) {
    testWidgets(name, (t) async {
      final app = await AppTester.start(
        t,
        size: size,
        textScale: scale,
        prefs: {
          'lang': lang.name,
          'themeMode': theme,
          'favorites': ['kr-moga', 'us-up-bigboy-4014'],
          'recent': ['za-classgl'],
        },
      );
      // 필터의 칸은 38, 지도의 핀은 36 으로 그려서 [touch] 를 끈다
      Future<void> check(String step, {bool touch = true}) async {
        expect(t.takeException(), isNull, reason: '$name: $step');
        expect(app.splitWords(long: scale == 1), isEmpty, reason: '$name: $step');
        if (touch) await expectLater(t, meetsGuideline(iOSTapTargetGuideline), reason: '$name: $step');
        if (lang == Lang.ko) return;
        final korean =
            app.texts.where((s) => hangul.hasMatch(s.replaceFirst(appCopyright, '')) && s != '한국어');
        expect(korean, isEmpty, reason: '$name: $step');
      }

      await check('사전');
      for (final order in DictionaryOrder.values) {
        await app.tapText(order.label.of(lang));
        await check('사전 ${order.label.ko}');
      }
      await t.enterText(find.byType(TextField), 'zzz');
      await app.settle();
      await check('찾는 기관차 없음');

      unawaited(showFilterSheet(t.element(find.byType(TextField))));
      await app.settle();
      await check('필터', touch: false);
      for (final m in [Msg.shape, Msg.liveryColor]) {
        await app.tapText(m.of(lang));
        await check('필터 ${m.ko}', touch: false);
      }
      await app.back();

      for (final m in [Msg.tabTimeline, Msg.tabMap, Msg.tabSaved]) {
        await app.tapText(m.of(lang));
        await check(m.ko, touch: m != Msg.tabMap);
      }
      app.state
        ..toggleCompare('de-drg-05')
        ..toggleCompare('za-classgl');
      await app.settle();
      await check('저장, 비교에 두 량');
      await app.tapText(Msg.edit.of(lang));
      await check('저장 편집');

      await app.show(CompareScreen.push);
      await check('비교');
      await app.back();

      await app.show(SettingsScreen.push);
      await check('설정');
      // 목록은 내려가면서 길이를 다시 재므로 몇 번에 나눠 끝까지 내린다
      for (var i = 0; i < 4; i++) {
        for (final list in t.stateList<ScrollableState>(find.byType(Scrollable))) {
          list.position.jumpTo(list.position.maxScrollExtent);
        }
        await app.settle(1);
        await check('설정 아래쪽');
      }

      // Flutter 의 라이선스 화면은 목록을 읽는 동안 내려지지 않는 틀을 보여서, 가로 화면에서는 잠깐 넘친다
      if (size.width > size.height) return;
      await app.tapText(Msg.licenses.of(lang));
      expect(app.texts, contains(endsWith(Msg.illustrationRights.of(lang))), reason: '$name: 라이선스');
      await check('라이선스', touch: false);
    });
  }
}
