import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steam_atlas/app.dart';
import 'package:steam_atlas/data/locomotive_repository.dart';
import 'package:steam_atlas/state/app_state.dart';

/// 앱 전체를 실제 데이터와 글꼴로 띄우는 화면 시험의 뼈대.
///
/// 글이 칸을 넘치면 Flutter 가 예외를 내므로, 화면을 열어 보는 것만으로 넘침을 잡는다.
/// 시험 파일마다 `setUpAll(loadAppFonts)` 를 불러야 글자 폭이 앱과 같다.
class AppTester {
  AppTester._(this.t, this.state);

  final WidgetTester t;
  final AppState state;

  static Future<AppTester> start(
    WidgetTester t, {
    Map<String, Object> prefs = const {'lang': 'ko'},
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = const FakeViewPadding(top: 44, bottom: 34)
      ..viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final app = AppTester._(t, AppState(source: const _SharedData()));
    await t.runAsync(app.state.init);
    await t.pumpWidget(SteamAtlasApp(state: app.state));
    await app.settle();
    return app;
  }

  /// 화면 전환과 그림 읽기까지 기다린다. 글 상자의 커서가 계속 깜빡여 pumpAndSettle 은 끝나지 않는다.
  Future<void> settle([int rounds = 4]) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 4)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder finder) async {
    await t.ensureVisible(finder);
    await t.pump();
    await t.tap(finder);
    await settle();
  }

  /// 화면의 글을 찾는다. 낱말 안의 줄바꿈을 막는 보이지 않는 글자는 없는 셈 친다.
  Finder text(String s) =>
      find.byWidgetPredicate((w) => w is RichText && _plain(w) == s, description: '"$s"');

  Future<void> tapText(String s) => tap(text(s).last);

  /// 전화기의 뒤로. 앞 화면이 다 사라질 때까지 기다린다.
  Future<void> back() async {
    await t.binding.handlePopRoute();
    await settle(8);
  }

  /// [open] 이 여는 화면(닫을 때까지 끝나지 않는다)을 띄우고 기다린다.
  Future<void> show(Future<void> Function(BuildContext context) open) async {
    unawaited(open(t.element(find.byType(AppShell))));
    await settle();
  }

  /// 지금 화면에 놓인 글.
  List<String> get texts => t.widgetList<RichText>(find.byType(RichText)).map(_plain).toList();

  static String _plain(RichText w) => w.text.toPlainText(includePlaceholders: false).replaceAll('\u2060', '');
}

/// 데이터는 시험 파일마다 한 번만 읽는다.
class _SharedData implements LocomotiveSource {
  const _SharedData();
  static LocomotiveDataset? _data;

  @override
  Future<LocomotiveDataset> load() async => _data ??= await const AssetLocomotiveSource().load();
}

/// pubspec 에 적은 글꼴을 시험에 싣는다. 싣지 않으면 모든 글자가 네모로 그려져 폭이 달라진다.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final families = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in families.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}
