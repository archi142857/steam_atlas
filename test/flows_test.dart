import 'package:flutter/foundation.dart' show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steam_atlas/models/filter_query.dart';
import 'package:steam_atlas/models/locomotive.dart';
import 'package:steam_atlas/screens/compare_screen.dart';
import 'package:steam_atlas/screens/detail_screen.dart';
import 'package:steam_atlas/screens/language_window.dart';
import 'package:steam_atlas/screens/settings_screen.dart';
import 'package:steam_atlas/widgets/common.dart';
import 'package:steam_atlas/widgets/filter_sheet.dart';
import 'package:steam_atlas/widgets/loco_row.dart';
import 'package:steam_atlas/widgets/side_index.dart';

import 'support/app_tester.dart';

/// 화면을 직접 눌러 보는 시험.
void main() {
  setUpAll(loadAppFonts);

  Finder row(String id) => find.byWidgetPredicate((w) => w is LocoRow && w.loco.id == id);

  testWidgets('첫 실행 언어 창: 누르면 뒤 화면까지 바뀌고, 시작하기를 눌러야 닫힌다', (t) async {
    final app = await AppTester.start(t, prefs: const {});
    expect(find.byType(LanguageWindow), findsOneWidget);

    final window = find.descendant(of: find.byType(LanguageWindow), matching: find.byType(Material)).first;

    await app.tapText('한국어');
    expect(app.text('사전'), findsOneWidget);
    expect(t.getRect(window).top, 262); // 확정안의 자리
    await app.tapText('English');
    expect(app.text('Index'), findsOneWidget);
    expect(find.byType(LanguageWindow), findsOneWidget);
    expect(t.getRect(window).top, 262);

    await app.tapText('Start');
    expect(find.byType(LanguageWindow), findsNothing);
    expect((await SharedPreferences.getInstance()).getString('lang'), 'en');
  });

  testWidgets('첫 실행 언어 창: 낮은 화면에 큰 글자여도 시작하기까지 내려간다', (t) async {
    final app = await AppTester.start(t, prefs: const {}, size: const Size(360, 420), textScale: 2);
    expect(t.getRect(app.text('Start')).top, greaterThan(420)); // 처음에는 화면 아래에 있다
    await app.tapText('Start');
    expect(find.byType(LanguageWindow), findsNothing);
  });

  testWidgets('사전 검색: 표제어로 가서 줄을 뒤집고, 없으면 추리고, 검색 단추로 연다', (t) async {
    final app = await AppTester.start(t);
    final field = find.byType(TextField);
    int rows() => t.widgetList<LocoRow>(find.byType(LocoRow)).length;
    expect(rows(), 76);

    await t.enterText(field, '모');
    await app.settle();
    expect(rows(), 76);
    expect(t.widget<LocoRow>(row('kr-moga')).selected, isTrue);
    expect(t.getRect(row('kr-moga')).bottom, lessThan(844 - 91)); // 화면 안에 보인다

    await t.enterText(field, '가형');
    await app.settle();
    expect(rows(), inInclusiveRange(1, 75));
    expect(t.widget<LocoRow>(row('kr-moga')).selected, isFalse);

    await t.enterText(field, '없는이름');
    await app.settle();
    expect(app.text('찾는 기관차가 없어요.'), findsOneWidget);

    await t.enterText(field, '모가');
    await app.settle();
    await t.testTextInput.receiveAction(TextInputAction.search);
    await app.settle();
    expect(t.widget<DetailScreen>(find.byType(DetailScreen)).locoId, 'kr-moga');
  });

  testWidgets('사전 색인: 글자를 누르면 그 묶음이 맨 위로 온다', (t) async {
    final app = await AppTester.start(t);
    final mark = find.descendant(of: find.byType(SideIndex), matching: app.text('ㅇ'));
    await t.tapAt(t.getCenter(mark));
    await app.settle();
    final head = find.descendant(of: find.byType(InkArea), matching: app.text('ㅇ'));
    expect(t.getTopLeft(head).dy - t.getTopLeft(find.byType(InkArea)).dy, closeTo(5, 6));

    await app.tapText('나라');
    expect(find.byType(SideIndex), findsNothing);
    expect(app.text('남아공'), findsOneWidget);
  });

  testWidgets('묶음을 나누는 선은 색인 글자에도, 위쪽 머리의 선에도 닿지 않는다', (t) async {
    final app = await AppTester.start(t);
    final list = find.byType(InkArea), heads = find.byType(LineAbove);
    Rect line(Finder head) => t.getRect(find.descendant(of: head, matching: find.byType(ColoredBox)).last);
    Set<double> ends() => {for (var i = 0; i < heads.evaluate().length; i++) line(heads.at(i)).right};
    Future<double> pick(String mark) async {
      await t.tapAt(t.getCenter(find.descendant(of: find.byType(SideIndex), matching: app.text(mark))));
      await app.settle();
      return t
          .state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable)))
          .position
          .pixels;
    }

    expect(ends(), {390 - SideIndex.touchWidth});
    await pick('ㅇ');
    final head = find.ancestor(of: find.descendant(of: list, matching: app.text('ㅇ')), matching: heads);
    expect(line(head).bottom, t.getRect(list).top); // 탭 줄의 선 바로 밑으로 들어간다
    expect(await pick('ㄱ'), 0);

    await app.tapText('나라');
    expect(ends(), {390}); // 색인이 없으면 끝까지 긋는다

    await app.tapText('연표');
    expect(ends(), {390 - SideIndex.touchWidth});
    await pick('1850');
    expect(line(heads.first).bottom, t.getRect(list).top);
    expect(await pick('1800'), 0);
  });

  testWidgets('비교: 항목에서 두 량을 넣고 나란히 본다', (t) async {
    final app = await AppTester.start(t);
    await app.tap(row('gb-lner-a4-mallard'));
    await app.tapText('비교');
    expect(app.text('비교 중 1/2'), findsOneWidget);
    expect(app.text('한 량 더 고르면 나란히 볼 수 있어요.'), findsOneWidget);
    await app.back();

    await app.tap(row('gb-lner-a3-flyingscotsman'));
    await app.tapText('비교');
    expect(app.text('비교 중 2/2'), findsOneWidget);
    await app.settle(); // 앞의 알림이 내려가고 새 알림이 올라올 때까지
    await app.tapText('나란히 보기');
    expect(find.byType(CompareScreen), findsOneWidget);
    expect(app.texts, contains(startsWith('굵은 숫자가 더 큰 값이에요.')));

    await app.back();
    await app.tapText('비교 중 2/2');
    expect(app.state.compareIds, ['gb-lner-a4-mallard']);
  });

  testWidgets('비교에 넣었다는 알림: 3초 뒤에 사라지고, 항목을 닫은 뒤에 눌러도 비교 화면을 연다', (t) async {
    final app = await AppTester.start(t);
    app.state.toggleCompare('gb-lner-a4-mallard');
    final open = app.text('나란히 보기');
    Future<void> add() async {
      await app.tap(row('gb-lner-a3-flyingscotsman'));
      await app.tapText('비교');
      expect(open, findsOneWidget);
    }

    await add();
    await t.pump(const Duration(seconds: 3));
    await app.settle();
    expect(open, findsNothing);
    await app.tapText('비교 중 2/2');
    await app.back();

    await add();
    await app.back();
    await app.tap(open);
    expect(find.byType(CompareScreen), findsOneWidget);
    await app.settle(); // 알림이 내려갈 때까지
    expect(open, findsNothing);
    await app.back();
    app.state.toggleCompare('gb-lner-a3-flyingscotsman');
    await app.settle();

    // 화면을 읽어 주는 기능을 켜면 3초 안에 단추를 찾기 어려워서 남겨 둔다. 비교 화면에서는 뜻이 없으니 치운다
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await add();
    await t.pump(const Duration(seconds: 10));
    await app.settle();
    expect(open, findsOneWidget);
    await app.back();
    await app.tapText('저장');
    await app.tap(open.first);
    expect(find.byType(CompareScreen), findsOneWidget);
    await app.settle(); // 알림이 내려갈 때까지
    expect(open, findsNothing);
  });

  testWidgets('저장: 나중에 저장한 것이 위에 오고, 편집에서 뺀다', (t) async {
    final app = await AppTester.start(t);
    for (final id in ['kr-moga', 'kr-mika3-129']) {
      await app.tap(row(id));
      await app.tap(find.bySemanticsLabel('저장').last);
      await app.back();
    }
    await app.tapText('저장');
    final saved = t.widgetList<LocoRow>(find.byType(LocoRow)).map((r) => r.loco.id).toList();
    expect(saved, ['kr-mika3-129', 'kr-moga', 'kr-mika3-129', 'kr-moga']); // 저장한 항목, 최근 본 항목

    await app.tapText('편집');
    await app.tap(app.text('빼기').first);
    expect(app.state.favorites, {'kr-moga'});
    await app.tap(app.text('빼기').first);
    expect(app.text('저장한 항목이 없어요.'), findsOneWidget);
    expect(app.text('편집'), findsNothing);
    expect(app.text('완료'), findsNothing);
  });

  testWidgets('필터: 고른 조건이 사전, 연표, 지도에 함께 걸린다', (t) async {
    final app = await AppTester.start(t);
    await app.tapText('필터');
    expect(find.byType(FilterSheet), findsOneWidget);
    await app.tapText('한국 6');
    await app.tapText('6량 보기');
    expect(find.byType(FilterSheet), findsNothing);
    expect(app.text('필터 1'), findsOneWidget);
    expect(t.widgetList<LocoRow>(find.byType(LocoRow)).length, 6);

    await app.tapText('연표');
    expect(app.text('6량, 제작 연도순'), findsOneWidget);
    await app.tapText('지도');
    final places = app.state.repo!.withLocation(app.state.query).length;
    expect(app.text('보존 위치 $places곳'), findsOneWidget);

    await app.tapText('필터 1');
    await app.tapText('초기화');
    await app.tapText('76량 보기');
    expect(app.text('필터'), findsOneWidget);
  });

  testWidgets('지도: 묶음을 누르면 확대하고, 같은 곳에 있으면 목록에서 고른다', (t) async {
    final app = await AppTester.start(t);
    app.state.setQuery(const FilterQuery(countries: {'KR'}, statuses: {LocoStatus.static_}));
    await app.tapText('지도');
    // 처음 화면에서는 한국에 있는 것이 모두 한 묶음이다
    final all = '${app.state.repo!.withLocation(app.state.query).length}';
    await app.tapText(all);
    expect(app.text(all), findsNothing);
    await app.tap(find.bySemanticsLabel(RegExp('^미카3형 129호')));
    expect(app.text('국립대전현충원 호국철도기념관'), findsOneWidget);
    await app.tapText('미카3형 129호');
    expect(t.widget<DetailScreen>(find.byType(DetailScreen)).locoId, 'kr-mika3-129');
    await app.back();

    await app.tapText('2');
    expect(app.text('철도박물관 야외전시장, 의왕'), findsOneWidget);
    await app.tapText('파시5형');
    expect(t.widget<DetailScreen>(find.byType(DetailScreen)).locoId, 'kr-pashi5');
  });

  testWidgets('연표에서 뒤로를 누르면 사전으로 돌아온다', (t) async {
    final app = await AppTester.start(t);
    await app.tapText('연표');
    expect(find.byType(TextField), findsNothing);
    await app.back();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('설정: 어둡게, 미터법만, 기록 지우기', (t) async {
    final app = await AppTester.start(t, prefs: const {
      'lang': 'ko',
      'favorites': ['kr-moga'],
    });
    await app.show(SettingsScreen.push);
    await app.tapText('어둡게');
    expect(Theme.of(t.element(find.byType(SettingsScreen))).brightness, Brightness.dark);
    await app.tapText('미터법만');
    expect(app.state.showOriginalUnits, isFalse);

    await app.tapText('모두 지우기');
    expect(app.text('저장한 항목을 모두 지울까요?'), findsOneWidget);
    await app.tapText('취소');
    expect(app.state.favorites, {'kr-moga'});
    await app.tapText('모두 지우기');
    await app.tapText('모두 지우기');
    expect(app.state.favorites, isEmpty);
  });

  testWidgets('지도 앱과 링크를 열 수 없으면 알린다', (t) async {
    // 안드로이드의 앱 선택창은 전화기에서만 뜬다. 여기서는 브라우저로 넘기는 길을 지난다
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final app = await AppTester.start(t, size: const Size(390, 3000));
    await app.tap(row('kr-moga'));
    await app.tapText('지도 앱에서 열기');
    expect(app.text('지도 앱을 열지 못해 좌표를 복사했어요.'), findsOneWidget);
    await app.tapText('1');
    expect(app.text('링크를 열지 못했어요.'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
