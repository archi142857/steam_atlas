import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart' show FlutterMap;
import 'package:flutter_test/flutter_test.dart' show LiveWidgetController, WidgetController, find;
import 'package:google_mobile_ads/google_mobile_ads.dart' show AdWidget;
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steam_atlas/app.dart';
import 'package:steam_atlas/core/ads.dart';
import 'package:steam_atlas/core/illustrations.dart' show IllustrationPhase;
import 'package:steam_atlas/core/map_geometry.dart';
import 'package:steam_atlas/core/tabs.dart';
import 'package:steam_atlas/models/locomotive.dart' show Lang;
import 'package:steam_atlas/screens/compare_screen.dart';
import 'package:steam_atlas/screens/detail_screen.dart';
import 'package:steam_atlas/screens/settings_screen.dart';
import 'package:steam_atlas/state/app_state.dart';
import 'package:steam_atlas/widgets/common.dart';
import 'package:steam_atlas/widgets/side_index.dart';

/// 기기나 시뮬레이터에서 앱을 열고 화면을 스스로 넘긴다.
///
///     flutter run -d <기기> -t tools/walk_through.dart
///
/// 앱이 켜지는지, 광고와 온라인 지도가 나오는지는 빌드와 위젯 시험으로 알 수 없어서 이렇게 본다. 스토어에 낼
/// 스크린샷(en-1~6, ko-1~6)도 이것으로 찍는다. 앱에 저장된 것은 지우고 시작한다.
///
/// 화면마다 `SHOT 이름` 을 적고 밖에서 찍기를 기다린다. 다 넘기면 `WALK done` 을 적고 앱을 닫는다.
/// GitHub 의 맥에서는 .github/workflows/ios-build.yml 이 아이폰과 아이패드 시뮬레이터로 돌린다(tools/walk_ios.py).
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

  /// 맨 위의 화면을 닫고 다 사라질 때까지 기다린다. 그 전에는 다음 단추가 눌리지 않는다. 느린 맥에서는 몇 초 걸린다.
  Future<void> back() async {
    late final TransitionRoute<dynamic> top;
    Navigator.of(app())
      ..popUntil((route) {
        top = route as TransitionRoute; // 맨 위의 것만 보고 닫지 않는다
        return true;
      })
      ..pop();
    await top.completed.timeout(const Duration(seconds: 30));
    await _drawn();
  }

  Future<void> tab(AppTab tab) async {
    await t.tap(find.descendant(of: find.byType(AtlasNavBar), matching: find.byType(InkWell)).at(tab.index));
    await _drawn(); // 새 탭이 그려진 뒤에 돌아온다
  }

  if (!await _until(() => state.isReady)) throw StateError('데이터를 읽지 못했다: ${state.error}');
  await _shot('0-language');
  await t.tap(find.byType(SolidTap)); // 시작하기
  await _seconds(1);

  // 스토어에 낼 여섯 화면. 검색 결과에 나오는 앞의 셋에 그림이 큰 것을 둔다. 광고에 남의 상표가 나올 수 있어서 광고 없이 찍는다
  for (final lang in [Lang.en, Lang.ko]) {
    final name = lang.name;
    state
      ..setLang(lang)
      ..setThemeMode(ThemeMode.light)
      ..setIllustrationPhase(IllustrationPhase.built)
      ..clearCompare();
    open((c) => DetailScreen.push(c, 'kr-moga'));
    await _shot('$name-1-entry');
    await back();
    await tab(AppTab.dictionary);
    await _seconds(1);
    // 삽화가 있는 한국 기관차가 위쪽에 나오게 넘긴다. 영어는 KNR 로 시작하는 다섯 량, 한국어는 모가형과 미카3형 두 량이다
    t.widget<SideIndex>(find.byType(SideIndex)).onPick(lang == Lang.en ? 'K' : 'ㅁ');
    await _shot('$name-2-index');
    await tab(AppTab.map);
    await _seconds(1);
    _aim(t.widget<FlutterMap>(find.byType(FlutterMap)));
    await _shot('$name-3-map', after: 4);
    state
      ..toggleCompare('kr-mika3-129')
      ..toggleCompare('kr-pashi5');
    open(CompareScreen.push);
    await _shot('$name-4-compare');
    await back();
    await tab(AppTab.timeline);
    await _shot('$name-5-timeline');
    state
      ..setThemeMode(ThemeMode.dark)
      ..setIllustrationPhase(IllustrationPhase.service); // 관광열차를 끌던 때의 파란 칠
    open((c) => DetailScreen.push(c, 'kr-mika3-161'));
    await _shot('$name-6-entry-dark');
    await back();
  }
  state
    ..setThemeMode(ThemeMode.light)
    ..setIllustrationPhase(IllustrationPhase.built);

  // 광고. 아이패드에서는 첫 항목에 온 광고를 다음 항목에서 쓴다
  ads.on = true;
  open((c) => DetailScreen.push(c, 'jp-d51'));
  await _until(() => ads.answered.contains(AdPlace.entry), seconds: 120);
  await _seconds(1);
  await back();
  open((c) => DetailScreen.push(c, 'kr-teou'));
  await _seconds(2);
  final entryAd = find.byType(AdWidget, skipOffstage: false);
  if (!await _until(() => entryAd.evaluate().isNotEmpty, seconds: 10)) {
    debugPrint('WALK ad entry: 자리에 없다');
  } else {
    await Scrollable.ensureVisible(t.element(entryAd), alignment: .4); // 위아래가 같이 보이게
    await _shot('7-ad-entry', after: 5);
  }
  await back();
  open(CompareScreen.push);
  await _until(() => ads.answered.contains(AdPlace.compare), seconds: 120);
  await _shot('8-ad-compare', after: 5);
  await back();

  state.setOnlineTiles(true);
  await tab(AppTab.map);
  await _shot('9-online-map', after: 8);
  open(SettingsScreen.push);
  await _shot('10-settings');
  debugPrint('WALK licenses: ${await LicenseRegistry.licenses.length}');
}

/// 스토어 그림에 핀이 많이 나오게 지도를 옮긴다. 처음 여는 자리는 한국이 가운데라 전화기에서는 핀이 여섯 개뿐이다.
void _aim(FlutterMap map) {
  final camera = map.mapController!.camera;
  final width = camera.nonRotatedSize.width;
  if (width > MapGeometry.worldSizePx(camera.minZoom!) * .8) {
    map.mapController!.move(LatLng(camera.center.latitude, 15), camera.zoom); // 아이패드에는 핀이 모두 들어온다
  } else {
    // 영국부터 호주까지. 화면에 경도 178도가 들어오게 하고, 위쪽 끝에 붙여 남극을 덜 보인다
    final zoom = math.max(camera.minZoom!, MapGeometry.worldFitZoom(width * 360 / 178));
    map.mapController!.move(const LatLng(MapGeometry.maxLatitude, 74), zoom);
  }
}

/// 밖에서 다 찍었다고 알리는 곳. 여기에 화면 이름을 붙인 파일이 생기면 다음 화면으로 넘긴다. 앱이 그 파일을 볼 수 있는
/// 시뮬레이터에서만 준다(tools/walk_ios.py). 없으면 3초 기다린다.
const _shots = String.fromEnvironment('SHOTS');

/// 화면이 다 넘어가고 그림을 읽을 때까지 [after] 초 기다린 뒤에 찍을 때가 됐다고 알린다.
Future<void> _shot(String name, {int after = 2}) async {
  await _seconds(after);
  await _drawn();
  debugPrint('SHOT $name');
  if (_shots.isEmpty) return _seconds(3);
  if (!await _until(File('$_shots$name').existsSync, seconds: 180)) {
    debugPrint('WALK shot $name: 찍지 못했다');
  }
}

/// 지금 화면을 GPU 가 다 그릴 때까지 기다린다. 막 켜진 시뮬레이터처럼 기기가 바쁘면 그리는 일이 몇 초 밀린다.
Future<void> _drawn() async {
  final binding = SchedulerBinding.instance;
  var last = -1, asked = -1;
  void seen(List<FrameTiming> frames) => last = frames.last.frameNumber;
  binding
    ..addTimingsCallback(seen)
    ..addPostFrameCallback((_) => asked = PlatformDispatcher.instance.frameData.frameNumber)
    ..scheduleFrame();
  if (!await _until(() => asked >= 0 && last >= asked, seconds: 10)) {
    debugPrint('WALK drawn: $asked 번째 화면이 그려지지 않았다');
  }
  binding.removeTimingsCallback(seen);
}

Future<void> _seconds(int n) => Future<void>.delayed(Duration(seconds: n));

/// [done] 이 될 때까지 [seconds] 초까지 기다린다.
Future<bool> _until(bool Function() done, {int seconds = 30}) async {
  for (var i = 0; i < seconds * 10 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return done();
}

/// 스크린샷을 찍는 동안에는 받지 않다가 [on] 이 되면 구글의 시험 광고를 받는다.
class _LateAds extends AdSource {
  final _google = GoogleAds();
  bool on = false;

  /// 답을 들은 자리.
  final answered = <AdPlace>{};

  /// 막 켜진 시뮬레이터는 받을 수 있는 광고도 못 받을 때가 있어서 세 번까지 묻는다.
  @override
  Future<LoadedAd?> load(AdPlace place, int width) async {
    if (!on) return null;
    LoadedAd? ad;
    for (var tries = 0; ad == null && tries < 3; tries++) {
      if (tries > 0) await _seconds(5);
      ad = await _google.load(place, width);
      debugPrint('WALK ad ${place.name}: ${ad == null ? '오지 않았다' : '${ad.size.width}x${ad.size.height}'}');
    }
    answered.add(place);
    return ad;
  }
}
