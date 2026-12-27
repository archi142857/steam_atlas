import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/app.dart';
import 'package:steam_atlas/core/ads.dart';
import 'package:steam_atlas/core/links.dart';
import 'package:steam_atlas/models/locomotive.dart';
import 'package:steam_atlas/screens/compare_screen.dart';
import 'package:steam_atlas/screens/detail_screen.dart';
import 'package:steam_atlas/screens/settings_screen.dart';
import 'package:steam_atlas/widgets/ad_slots.dart';
import 'package:steam_atlas/widgets/filter_sheet.dart';

import 'support/app_tester.dart';
import 'support/fake_ads.dart';

/// 광고 자리. 항목 화면은 제원과 연혁 사이, 비교 화면은 맨 아래에 하나씩이고, 광고를 받지 못하면 자리도 없다.
void main() {
  setUpAll(loadAppFonts);

  final view = find.byType(FakeAdView, skipOffstage: false); // 가로 화면에서는 처음에 화면 밖에 있다
  const inline = Size(358, 100), anchored = Size(390, 61);

  Future<void> openEntry(AppTester app, [String id = 'kr-moga']) async {
    await app.show((c) => DetailScreen.push(c, id));
    await app.settle(); // 앞 화면이 다 사라질 때까지
  }

  Future<void> openCompare(AppTester app) async {
    app.state
      ..toggleCompare('kr-moga')
      ..toggleCompare('us-up-bigboy-4014');
    await app.show(CompareScreen.push);
    await app.settle();
  }

  ScrollPosition list(WidgetTester t, Type screen) => t
      .stateList<ScrollableState>(find.descendant(of: find.byType(screen), matching: find.byType(Scrollable)))
      .first
      .position;

  /// 항목 화면을 광고가 가운데에 오게 넘긴다.
  Future<void> scrollToAd(AppTester app) async {
    final position = list(app.t, DetailScreen);
    position.jumpTo(position.pixels + app.t.getRect(view).center.dy - app.t.view.physicalSize.height / 2);
    await app.settle();
  }

  /// [screen] 에서 높이 [bottom] 위로 보이는 글과 그 자리.
  List<(String, Offset)> visible(WidgetTester t, Type screen, double bottom) => [
        for (final e in find.descendant(of: find.byType(screen), matching: find.byType(RichText)).evaluate())
          if ((e.renderObject! as RenderBox).localToGlobal(Offset.zero) case final at when at.dy < bottom)
            ((e.widget as RichText).text.toPlainText(), at),
      ];

  Future<Uint8List> pixels(WidgetTester t) async => (await t.runAsync(() async {
        final image = await (t.binding.renderViews.single.debugLayer! as OffsetLayer)
            .toImage(Offset.zero & t.view.physicalSize);
        final bytes = await image.toByteData();
        image.dispose();
        return bytes!.buffer.asUint8List();
      }))!;

  for (final size in const [Size(390, 844), Size(844, 390)]) {
    testWidgets('광고를 받지 못하면 화면이 광고가 없는 앱과 똑같다 ($size)', (t) async {
      Future<List<Uint8List>> shots(FakeAds? ads, {required bool answers}) async {
        await t.pumpWidget(const SizedBox()); // 앞에서 띄운 앱을 치운다
        final app = await AppTester.start(t, size: size, ads: ads);
        final result = <Uint8List>[];
        for (final (screen, open) in [(DetailScreen, openEntry), (CompareScreen, openCompare)]) {
          await open(app);
          if (answers) ads?.send(null);
          for (final at in [0.0, 400.0, double.infinity]) {
            final position = list(t, screen);
            position.jumpTo(at.clamp(0, position.maxScrollExtent));
            await app.settle(2);
            result.add(await pixels(t));
          }
          await app.back();
        }
        return result;
      }

      final without = await shots(null, answers: false);
      final failing = FakeAds(), silent = FakeAds();
      final failed = await shots(failing, answers: true);
      final waiting = await shots(silent, answers: false);
      expect(failing.asked.map((a) => a.$1), [AdPlace.entry, AdPlace.compare]);
      expect(silent.asked, failing.asked);
      for (var i = 0; i < without.length; i++) {
        expect(listEquals(without[i], failed[i]), isTrue, reason: '받지 못함, 그림 $i');
        expect(listEquals(without[i], waiting[i]), isTrue, reason: '답이 없음, 그림 $i');
      }
    });
  }

  testWidgets('항목 화면: 제원과 연혁 사이에 들어가고, 보고 있던 글은 움직이지 않는다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, ads: ads);
    await openEntry(app);
    expect(ads.asked, [(AdPlace.entry, 358)]);
    expect(view, findsNothing);

    final before = visible(t, DetailScreen, 844);
    ads.send(inline);
    await app.settle(1);
    expect(visible(t, DetailScreen, 844), before);
    final ad = t.getRect(view);
    expect(ad.size, inline);
    expect(ad.top, greaterThan(844), reason: '화면 밖에서 끼운다');
    final label = t.getRect(app.text('광고'));
    expect(label.top - t.getRect(find.byType(EntryAd, skipOffstage: false)).top, 20, reason: '제원 표의 마지막 선에서');
    expect(ad.top - label.bottom, 8);
    expect(t.getRect(app.text('연혁')).top - ad.bottom, 20 + 1 + 28);

    await scrollToAd(app);
    expect(view, findsOneWidget);
    expect(ads.asked, hasLength(2), reason: '화면에 나오면 다음에 쓸 것을 하나 받아 둔다');
    list(t, DetailScreen).jumpTo(0);
    await app.settle();
    await scrollToAd(app);
    expect(ads.asked, hasLength(2), reason: '넘겨도 다시 받지 않는다');
  });

  testWidgets('항목 화면: 자리가 보일 때 광고가 오면 그 자리가 화면 아래로 나갈 때까지 기다린다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, ads: ads);
    await openEntry(app);
    final position = list(t, DetailScreen);
    // 연혁의 제목이 화면 가운데에 오게 내린다
    position.jumpTo(t.getRect(app.text('연혁')).top - 400);
    await app.settle();
    final before = visible(t, DetailScreen, 844);
    ads.send(inline);
    await app.settle();
    expect(view, findsNothing);
    expect(visible(t, DetailScreen, 844), before);

    position.jumpTo(position.maxScrollExtent); // 지나쳐 내려가도 끼우지 않는다. 읽던 글이 밀린다
    await app.settle();
    expect(view, findsNothing);

    position.jumpTo(0);
    await app.settle();
    expect(view, findsOneWidget);
    expect(t.getRect(view).top, greaterThan(844));
  });

  testWidgets('아이패드의 항목 화면: 자리가 처음부터 보여서, 못 끼운 광고를 다음 항목에서 처음부터 보인다', (t) async {
    const size = Size(468, 60);
    const height = 3000.0; // 원고가 길어져도 자리가 처음부터 보이게 아이패드(1376)보다 길게 잡는다
    final ads = FakeAds();
    final app = await AppTester.start(t, size: const Size(1032, height), ads: ads);
    await openEntry(app, 'kr-mika3-161');
    final before = visible(t, DetailScreen, height);
    ads.send(size);
    await app.settle();
    expect(view, findsNothing);
    expect(visible(t, DetailScreen, height), before);
    await app.back();

    late double top;
    for (final (i, id) in ['us-nw-611', 'gb-rocket'].indexed) {
      unawaited(DetailScreen.push(t.element(find.byType(AppShell)), id));
      await t.pump();
      await t.pump(const Duration(milliseconds: 16)); // 화면이 막 들어오기 시작했다
      expect(view, findsOneWidget);
      await app.settle(8);
      top = t.getRect(view).top;
      expect(t.getRect(view).bottom, lessThan(height));
      expect(t.getRect(view).left, t.getRect(app.text('연혁')).left, reason: '글의 왼쪽 끝에 맞춘다');
      expect(ads.disposed, i);
      expect(ads.asked, hasLength(2 + i), reason: '하나씩만 앞서 받는다');
      ads.send(size);
      await app.back();
      expect(ads.disposed, i + 1, reason: '보인 광고는 버린다');
    }

    // '광고'까지만 보이고 광고는 아직 화면 아래에 있다. 떠날 때 버리지 않는다
    t.view.physicalSize = Size(1032, top - 4);
    await openEntry(app, 'gb-rocket');
    expect(t.getRect(app.text('광고')).bottom, lessThan(top - 4));
    expect(t.getRect(view).top, top);
    await app.back();
    expect((ads.asked.length, ads.disposed), (3, 2));
  });

  testWidgets('비교 화면: 두 량이 찼을 때만 받고, 맨 아래에 제 자리를 갖는다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, ads: ads);
    app.state.toggleCompare('kr-moga');
    await app.show(CompareScreen.push);
    await app.settle();
    expect(ads.asked, isEmpty, reason: '한 량');

    app.state.toggleCompare('us-up-bigboy-4014');
    await app.settle();
    expect(ads.asked, [(AdPlace.compare, 390)]);
    final position = list(t, CompareScreen);
    final before = visible(t, CompareScreen, 700);
    ads.send(anchored);
    await app.settle(1);
    expect(visible(t, CompareScreen, 700), before);

    final ad = t.getRect(view);
    expect(ad.size, anchored);
    expect(ad.bottom, 844 - 34 - 6);
    final area = position.context.notificationContext!.findRenderObject()! as RenderBox;
    expect((area.localToGlobal(Offset.zero) & area.size).bottom, ad.top - 7, reason: '표는 광고 밑으로 들어가지 않는다');
    position.jumpTo(position.maxScrollExtent);
    await app.settle();
    final last = find.descendant(of: find.byType(CompareScreen), matching: find.byType(RichText)).last;
    expect(t.getRect(last).bottom, lessThan(ad.top - 30), reason: '끝까지 내리면 마지막 글이 광고 위로 다 나온다');

    app.state.toggleCompare('kr-moga'); // 한 량을 빼면 광고도 없다
    await app.settle();
    expect(view, findsNothing);
  });

  testWidgets('화면에 나온 광고는 떠날 때 버리고, 나오지 못한 것은 다음에 쓴다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, ads: ads);
    Future<void> check(Future<void> Function(AppTester) open,
        {required int asked, required int disposed}) async {
      await open(app);
      expect((ads.asked.length, ads.disposed), (asked, disposed));
    }

    await check(openEntry, asked: 1, disposed: 0);
    await app.back();
    ads.send(inline); // 떠난 뒤에 왔다
    await check(openEntry, asked: 1, disposed: 0);
    expect(view, findsOneWidget);
    await app.back(); // 거기까지 내려가지 않고 떠났다

    await check(openEntry, asked: 1, disposed: 0);
    expect(view, findsOneWidget);
    await scrollToAd(app);
    await app.back();
    expect((ads.asked.length, ads.disposed), (2, 1));
    ads.send(null); // 미리 받으려던 것을 받지 못했다
    await check(openEntry, asked: 3, disposed: 1);
    await app.back();

    ads.asked.clear();
    ads.send(null);
    await check(openCompare, asked: 1, disposed: 1);
    await app.back();
    ads.send(anchored);
    app.state.clearCompare();
    await check(openCompare, asked: 1, disposed: 1);
    expect(view, findsOneWidget);
    await app.back();
    expect((ads.asked.length, ads.disposed), (1, 2));
  });

  testWidgets('두었던 광고가 한 시간이 지났거나 화면의 폭이 달라졌으면 버리고 새로 받는다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, ads: ads);
    await openEntry(app);
    ads.send(inline, at: DateTime.now().subtract(const Duration(minutes: 61)));
    await app.back();
    await openEntry(app);
    expect((ads.asked.length, ads.disposed), (2, 1));
    ads.send(inline, at: DateTime.now().subtract(const Duration(minutes: 58)));
    await app.back();

    t.view.physicalSize = const Size(360, 720);
    await openEntry(app);
    expect(ads.asked.last, (AdPlace.entry, 328));
    expect((ads.asked.length, ads.disposed), (3, 2));
  });

  testWidgets('다른 화면에서는 광고를 받지 않는다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, prefs: const {}, ads: ads); // 첫 실행의 언어 창부터
    await app.tapText('Start');
    unawaited(showFilterSheet(t.element(find.byType(TextField))));
    await app.settle();
    await app.back();
    for (final tab in ['Timeline', 'Map', 'Saved']) {
      await app.tapText(tab);
    }
    await app.show(SettingsScreen.push);
    expect(ads.asked, isEmpty);
  });

  testWidgets('목록이 자리를 버릴 만큼 멀리 올라갔다 와도 그 광고가 그대로 있다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, size: const Size(844, 390), textScale: 2, ads: ads);
    await openEntry(app);
    expect(find.byType(EntryAd, skipOffstage: false), findsNothing);
    final position = list(t, DetailScreen);
    position.jumpTo(300); // 목록이 자리를 만든다
    await app.settle();
    ads.send(const Size(468, 60));
    await app.settle();
    final there = position.pixels + t.getRect(view).center.dy - 195;
    expect(there, greaterThan(300 + 195), reason: '아직 보이지 않았다');
    for (final (at, asked) in [(0.0, 1), (there, 2), (0.0, 2), (there, 2)]) {
      position.jumpTo(at);
      await app.settle();
      expect((ads.asked.length, ads.disposed), (asked, 0));
    }
    expect(t.getRect(view).center.dy, closeTo(195, 1));
  });

  testWidgets('화면을 돌려서 광고보다 좁아지면 빼고, 다시 넓어지면 되돌린다', (t) async {
    final ads = FakeAds();
    final app = await AppTester.start(t, size: const Size(844, 390), ads: ads);
    for (final (open, asked, size) in [
      (openEntry, (AdPlace.entry, 720 - 32), const Size(688, 90)),
      (openCompare, (AdPlace.compare, 844), const Size(844, 58)),
    ]) {
      await open(app);
      expect(ads.asked.last, asked);
      ads.send(size);
      await app.settle();
      for (final (screen, count) in const [(Size(844, 390), 1), (Size(390, 844), 0), (Size(844, 390), 1)]) {
        t.view.physicalSize = screen;
        await app.settle();
        expect(view, findsNWidgets(count), reason: '$screen');
        expect(t.takeException(), isNull);
      }
      await app.back();
    }
    expect(ads.asked, hasLength(2), reason: '돌려도 다시 받지 않는다');
  });

  for (final (name, lang, size, scale) in const [
    ('좁은 전화기에 글자 두 배, 영어', Lang.en, Size(320, 640), 2.0),
    ('좁은 전화기에 글자 두 배, 한국어', Lang.ko, Size(320, 640), 2.0),
    ('가로로 눕힌 전화기', Lang.en, Size(844, 390), 1.3),
    ('아이패드', Lang.ko, Size(1032, 1376), 1.0),
  ]) {
    testWidgets('광고가 있어도 넘치는 곳이 없다: $name', (t) async {
      final ads = FakeAds();
      final app =
          await AppTester.start(t, size: size, textScale: scale, prefs: {'lang': lang.name}, ads: ads);
      for (final open in [openEntry, openCompare]) {
        await open(app);
        final (place, width) = ads.asked.last;
        ads.send(Size(width.toDouble(), place == AdPlace.entry ? 100 : 60));
        await app.settle();
        expect(view, findsOneWidget);
        expect(t.takeException(), isNull);
        expect(app.splitWords(long: scale == 1), isEmpty);
        await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
        await app.back();
      }
    });
  }

  test('안내 페이지는 앱의 언어에 맞는 것을 연다', () {
    const site = 'https://archi142857.github.io/steam_atlas';
    expect([for (final p in SitePage.values) p.url(Lang.ko)], ['$site/privacy/', '$site/support/']);
    expect([for (final p in SitePage.values) p.url(Lang.en)], ['$site/en/privacy/', '$site/en/support/']);
  });
}
