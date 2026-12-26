import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:steam_atlas/core/theme.dart';
import 'package:steam_atlas/models/locomotive.dart';
import 'package:steam_atlas/screens/detail_screen.dart';

import 'support/app_tester.dart';
import 'support/data.dart';

/// 76량의 항목 화면을 모두 끝까지 그려 본다. 누르는 자리가 44 보다 작으면 실패한다.
void main() {
  setUpAll(loadAppFonts);

  Future<void> openAll(
    WidgetTester t,
    Lang lang, {
    required double width,
    required double textScale,
    required void Function(AppTester app, Locomotive l) check,
  }) async {
    // 목록은 보이는 데까지만 그리므로 화면을 길게 잡아 한 번에 다 그린다
    final app =
        await AppTester.start(t, prefs: {'lang': lang.name}, size: Size(width, 9000), textScale: textScale);
    for (final l in app.state.repo!.all) {
      await t.pumpWidget(
        ChangeNotifierProvider.value(
          value: app.state,
          child: MaterialApp(theme: AppTheme.light(), home: DetailScreen(key: ValueKey(l.id), locoId: l.id)),
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull, reason: l.id);
      expect(app.splitWords(long: textScale == 1), isEmpty, reason: l.id);
      await expectLater(t, meetsGuideline(iOSTapTargetGuideline), reason: l.id);
      check(app, l);
    }
  }

  testWidgets('한국어, 좁은 전화기에 큰 글자: 넘치는 곳이 없고 절이 다 있다', (t) async {
    await openAll(t, Lang.ko, width: 320, textScale: 1.6, check: (app, l) {
      final texts = app.texts.toSet();
      expect(texts, containsAll(['제원', '지금 있는 곳', '더 읽을거리']), reason: l.id);
      expect(texts.contains('연혁'), l.history.isNotEmpty, reason: l.id);
      expect(texts.contains('출처'), l.sources.isNotEmpty, reason: l.id);
      expect(texts.contains('실물과 다른 곳이 있는 임시 그림'), app.state.illustrations.isProvisional(l.id), reason: l.id);
    });
  });

  testWidgets('영어: 넘치는 곳이 없고, 원어로 두는 책과 자료 제목 말고는 한글이 없다', (t) async {
    await openAll(t, Lang.en, width: 360, textScale: 1, check: (app, l) {
      final original = {
        for (final r in l.furtherReading) '${r.citation}.',
        for (final s in l.sources) s.of(Lang.en),
      };
      final korean = app.texts.where((s) => hangul.hasMatch(s) && !original.contains(s));
      expect(korean, isEmpty, reason: l.id);
    });
  });
}
