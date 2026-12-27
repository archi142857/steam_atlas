import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' show LiveWidgetController, WidgetController, find;
import 'package:google_mobile_ads/google_mobile_ads.dart' show AdWidget;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steam_atlas/app.dart';
import 'package:steam_atlas/core/ads.dart';
import 'package:steam_atlas/core/tabs.dart';
import 'package:steam_atlas/models/locomotive.dart' show Lang;
import 'package:steam_atlas/screens/compare_screen.dart';
import 'package:steam_atlas/screens/detail_screen.dart';
import 'package:steam_atlas/screens/settings_screen.dart';
import 'package:steam_atlas/state/app_state.dart';
import 'package:steam_atlas/widgets/common.dart';

/// 기기나 시뮬레이터에서 앱을 열고 화면을 스스로 넘긴다.
///
///     flutter run -d <기기> -t tools/walk_through.dart
///
/// 앱이 켜지는지, 광고와 온라인 지도가 나오는지는 빌드와 위젯 시험으로 알 수 없어서 이렇게 본다. 스토어에 낼
/// 스크린샷(en-1~6, ko-1~6)도 이것으로 찍는다. 앱에 저장된 것은 지우고 시작한다.
///
/// 화면마다 `SHOT 이름` 을 적고 밖에서 찍기를 기다린다. 다 넘기면 `WALK done` 을 적고 앱을 닫는다.
/// GitHub 의 맥에서는 .github/workflows/ios-build.yml 이 아이폰과 아이패드 시뮬레이터로 돌린다.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var problems = 0;
  void report(Object error, StackTrace? stack) {
    problems++;
    debugPrint('WALK problem: $error ${stack.toString().split('\n').take(5).join(' ')}');
  }

  FlutterError.onError = (details) {
    if (details.library == 'image resource service') {
      debugPrint('WALK image: ${details.exceptionAsString()}'); // 지도 타일을 못 받은 것은 앱의 잘못이 아니다
    } else {
      report(details.exceptionAsString(), details.stack);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    report(error, stack);
    return true;
  };

  try {
    await _walk();
    debugPrint('WALK done, problems: $problems');
  } catch (error, stack) {
    report(error, stack);
    debugPrint('WALK failed');
  }
  await _seconds(1);
  exit(0);
}

Future<void> _walk() async {
  await (await SharedPreferences.getInstance()).clear();
  final state = AppState();
  final ads = _LateAds();
  runApp(SteamAtlasApp(state: state, ads: ads));

  WidgetController.hitTestWarningShouldBeFatal = true; // 누른 것이 빗나가면 멈춘다
  final t = LiveWidgetController(WidgetsBinding.instance);
  BuildContext app() => t.element(find.byType(AppShell, skipOffstage: false));
  void open(Future<void> Function(BuildContext context) push) => unawaited(push(app()));
  Future<void> back() {
    Navigator.of(app()).pop();
    return _seconds(1); // 화면이 다 돌아와야 다음을 누를 수 있다
  }

  Future<void> tab(AppTab tab) =>
      t.tap(find.descendant(of: find.byType(AtlasNavBar), matching: find.byType(InkWell)).at(tab.index));

  if (!await _until(() => state.isReady)) throw StateError('데이터를 읽지 못했다: ${state.error}');
  await _shot('0-language');
  await t.tap(find.byType(SolidTap)); // 시작하기
  await _seconds(1);

  // 스토어에 낼 여섯 화면. 광고에 남의 상표가 나올 수 있어서 광고 없이 찍는다
  for (final lang in [Lang.en, Lang.ko]) {
    final name = lang.name;
    state
      ..setLang(lang)
      ..setThemeMode(ThemeMode.light)
      ..clearCompare();
    await tab(AppTab.dictionary);
    await _shot('$name-1-index');
    open((c) => DetailScreen.push(c, 'kr-moga'));
    await _shot('$name-2-entry');
    await back();
    await tab(AppTab.map);
    await _shot('$name-3-map', after: 4);
    await tab(AppTab.timeline);
    await _shot('$name-4-timeline');
    state
      ..toggleCompare('kr-pashi5')
      ..toggleCompare('gb-lner-a4-mallard');
    open(CompareScreen.push);
    await _shot('$name-5-compare');
    await back();
    state.setThemeMode(ThemeMode.dark);
    open((c) => DetailScreen.push(c, 'kr-mika3-129'));
    await _shot('$name-6-entry-dark');
    await back();
  }
  state.setThemeMode(ThemeMode.light);

  // 광고. 아이패드에서는 첫 항목에 온 광고를 다음 항목에서 쓴다
  ads.on = true;
  open((c) => DetailScreen.push(c, 'jp-d51'));
  await _until(() => ads.answers > 0);
  await _seconds(1);
  await back();
  open((c) => DetailScreen.push(c, 'kr-teou'));
  await _seconds(2);
  final entryAd = find.byType(AdWidget, skipOffstage: false);
  if (entryAd.evaluate().isEmpty) {
    debugPrint('WALK ad entry: 자리에 없다');
  } else {
    await Scrollable.ensureVisible(t.element(entryAd), alignment: .4); // 위아래가 같이 보이게
    await _shot('7-ad-entry');
  }
  await back();
  final before = ads.answers;
  open(CompareScreen.push);
  await _until(() => ads.answers > before);
  await _shot('8-ad-compare');
  await back();

  state.setOnlineTiles(true);
  await tab(AppTab.map);
  await _shot('9-online-map', after: 8);
  open(SettingsScreen.push);
  await _shot('10-settings');
  debugPrint('WALK licenses: ${await LicenseRegistry.licenses.length}');
}

/// 찍은 그림이 놓이는 곳. 여기에 `이름.png` 를 붙인 파일이 생기면 다음 화면으로 넘긴다. 앱이 그 파일을 볼 수 있는
/// 시뮬레이터에서만 준다. 없으면 3초 기다린다.
const _shots = String.fromEnvironment('SHOTS');

/// 화면이 다 넘어가고 그림을 읽을 때까지 [after] 초 기다린 뒤에 찍을 때가 됐다고 알린다.
Future<void> _shot(String name, {int after = 2}) async {
  await _seconds(after);
  debugPrint('SHOT $name');
  if (_shots.isEmpty) return _seconds(3);
  if (!await _until(File('$_shots$name.png').existsSync)) debugPrint('WALK shot $name: 찍지 못했다');
}

Future<void> _seconds(int n) => Future<void>.delayed(Duration(seconds: n));

/// [done] 이 될 때까지 30초까지 기다린다.
Future<bool> _until(bool Function() done) async {
  for (var i = 0; i < 300 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return done();
}

/// 스크린샷을 찍는 동안에는 받지 않다가 [on] 이 되면 구글의 시험 광고를 받는다.
class _LateAds extends AdSource {
  final _google = GoogleAds();
  bool on = false;
  int answers = 0;

  @override
  Future<LoadedAd?> load(AdPlace place, int width) async {
    if (!on) return null;
    final ad = await _google.load(place, width);
    answers++;
    debugPrint('WALK ad ${place.name}: ${ad == null ? '오지 않았다' : '${ad.size.width}x${ad.size.height}'}');
    return ad;
  }
}
