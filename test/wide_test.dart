import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/screens/compare_screen.dart';
import 'package:steam_atlas/screens/detail_screen.dart';
import 'package:steam_atlas/screens/settings_screen.dart';
import 'package:steam_atlas/widgets/common.dart';
import 'package:steam_atlas/widgets/loco_illustration.dart';
import 'package:steam_atlas/widgets/side_index.dart';

import 'support/app_tester.dart';

/// 넓은 화면에서 내용이 가운데 상자([WideBox]) 안에 놓이는지 본다.
void main() {
  setUpAll(loadAppFonts);

  const tablet = Size(1032, 1376);
  const prefs = {
    'lang': 'ko',
    'favorites': ['kr-moga', 'us-up-bigboy-4014'],
    'recent': ['za-classgl'],
  };

  /// 폭 [width] 의 가운데 상자를 벗어난 글.
  List<String> outside(WidgetTester t, double width, {Finder? within}) {
    final middle = t.view.physicalSize.width / 2;
    final all = find.byType(RichText);
    return [
      for (final e in (within == null ? all : find.descendant(of: within, matching: all)).evaluate())
        if (t.getRect(find.byElementPredicate((x) => x == e)) case final r
            when r.left < middle - width / 2 || r.right > middle + width / 2)
          '${(e.widget as RichText).text.toPlainText()} ${r.left}~${r.right}',
    ];
  }

  testWidgets('아이패드: 목록과 설정은 720 안에, 지도는 화면 전체에 놓인다', (t) async {
    final app = await AppTester.start(t, size: tablet, prefs: prefs);
    expect(outside(t, 720), isEmpty, reason: '사전');
    expect(t.getRect(find.byType(SideIndex)).right, (1032 + 720) / 2);
    for (final tab in ['연표', '저장']) {
      await app.tapText(tab);
      expect(outside(t, 720), isEmpty, reason: tab);
    }
    app.state
      ..toggleCompare('de-drg-05')
      ..toggleCompare('za-classgl');
    for (final (name, open) in [('비교', CompareScreen.push), ('설정', SettingsScreen.push)]) {
      await app.show(open);
      await app.settle(); // 앞 화면이 다 사라질 때까지
      expect(outside(t, 720), isEmpty, reason: name);
      await app.back();
    }
    await app.tapText('지도');
    expect(t.getRect(find.byType(ClipRect).first).width, 1032);
  });

  testWidgets('아이패드: 항목 화면은 삽화가 960, 글과 표가 720 이다', (t) async {
    final app = await AppTester.start(t, size: tablet);
    await app.show((c) => DetailScreen.push(c, 'kr-moga'));
    expect(t.getRect(find.byType(ShadedIllustration)).width, 960);
    expect(t.getRect(find.byType(PageHeader)).width, WideBox.picture);
    for (final title in ['형식', '제원', '연혁']) {
      expect(t.getRect(app.text(title)).left, greaterThanOrEqualTo((1032 - 720) / 2 + 16), reason: title);
    }
    expect(outside(t, 720, within: find.byType(RuledBox).first), isEmpty);
  });

  testWidgets('폭 840 부터 넓은 화면이다', (t) async {
    final app = await AppTester.start(t, size: const Size(839, 1000));
    expect(t.getRect(find.byType(SideIndex)).right, 839);
    t.view.physicalSize = const Size(840, 1000);
    await app.settle();
    expect(t.getRect(find.byType(SideIndex)).right, (840 + 720) / 2);
  });

  testWidgets('상자 밖의 빈 곳을 밀어도 목록이 움직인다', (t) async {
    final app = await AppTester.start(t, size: tablet, prefs: prefs);
    double offset() => t.stateList<ScrollableState>(find.byType(Scrollable)).last.position.pixels;

    Future<void> drag(String reason) async {
      expect(offset(), 0, reason: reason);
      await t.dragFrom(const Offset(40, 1000), const Offset(0, -300));
      await app.settle();
      expect(offset(), greaterThan(0), reason: reason);
    }

    await drag('사전');
    await app.show((c) => DetailScreen.push(c, 'kr-moga'));
    await drag('항목');
    await app.back();
    await app.tapText('연표');
    await drag('연표');
  });

  testWidgets('화면을 돌려도 보던 자리를 잃지 않는다', (t) async {
    final app = await AppTester.start(t, size: const Size(390, 844));
    await app.show((c) => DetailScreen.push(c, 'kr-moga'));
    final list = t.state<ScrollableState>(
        find.descendant(of: find.byType(DetailScreen), matching: find.byType(Scrollable)).first);
    list.position.jumpTo(400);
    await app.settle();
    t.view.physicalSize = const Size(844, 390);
    await app.settle();
    expect(list.mounted, isTrue);
    expect(list.position.pixels, 400);
  });
}
