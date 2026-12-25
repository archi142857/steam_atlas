import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:steam_atlas/core/illustrations.dart';
import 'package:steam_atlas/data/locomotive_repository.dart';
import 'package:steam_atlas/models/locomotive.dart';
import 'package:steam_atlas/state/app_state.dart';

import 'support/data.dart';

class _Source implements LocomotiveSource {
  _Source({this.failures = 0});
  static final _data = loadDataset();

  /// 앞의 몇 번은 읽기에 실패한다.
  int failures;

  @override
  Future<LocomotiveDataset> load() async => failures-- > 0 ? throw StateError('못 읽음') : _data;
}

Future<AppState> _open({int failures = 0}) async {
  final app = AppState(source: _Source(failures: failures));
  await app.init();
  return app;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('처음 켠 상태: 밝게, 원래 단위 함께, 온라인 지도 끔, 삽화는 조립 당시', () async {
    final app = await _open();
    expect(app.themeMode, ThemeMode.light);
    expect(app.showOriginalUnits, isTrue);
    expect(app.onlineTiles, isFalse);
    expect(app.illustrationPhase, IllustrationPhase.built);
    expect(app.favoriteLocos, isEmpty);
    expect(app.recentLocos, isEmpty);
  });

  test('언어는 시작하기를 눌러야 남고, 그 뒤로는 묻지 않는다', () async {
    final first = await _open();
    expect(first.needsLanguageChoice, isTrue);
    first
      ..setLang(Lang.en)
      ..setLang(Lang.ko)
      ..setLang(Lang.en);
    expect(first.lang, Lang.en);
    expect((await _open()).needsLanguageChoice, isTrue); // 고르다 만 채 끈 경우

    first.confirmLang();
    expect(first.needsLanguageChoice, isFalse);
    final second = await _open();
    expect(second.needsLanguageChoice, isFalse);
    expect(second.lang, Lang.en);

    second.setLang(Lang.ko); // 설정에서 바꾸면 바로 남는다
    expect((await _open()).lang, Lang.ko);
  });

  test('저장한 항목은 나중에 저장한 것이 앞이고, 다시 켜도 차례가 같다', () async {
    final app = await _open();
    for (final id in ['kr-moga', 'gb-lner-a4-mallard', 'kr-mika3-129']) {
      app.toggleFavorite(id);
    }
    app.toggleFavorite('gb-lner-a4-mallard');
    expect(app.favoriteLocos.map((l) => l.id), ['kr-mika3-129', 'kr-moga']);
    expect((await _open()).favoriteLocos.map((l) => l.id), ['kr-mika3-129', 'kr-moga']);

    app.clearFavorites();
    expect((await _open()).favoriteLocos, isEmpty);
  });

  test('최근 본 항목은 겹치지 않고 20개까지 남는다', () async {
    final app = await _open();
    final ids = app.repo!.all.take(AppState.recentLimit + 3).map((l) => l.id).toList();
    ids.forEach(app.addRecent);
    app
      ..addRecent(ids[10])
      ..addRecent(ids[10]);
    expect(app.recentIds.length, AppState.recentLimit);
    expect(app.recentIds.first, ids[10]);
    expect(app.recentIds.toSet().length, app.recentIds.length);
    expect((await _open()).recentIds, app.recentIds);
  });

  test('데이터에서 빠진 항목이 기록에 남아 있어도 건너뛴다', () async {
    SharedPreferences.setMockInitialValues({
      'favorites': ['없는-항목', 'kr-moga'],
      'recent': ['없는-항목'],
    });
    final app = await _open();
    expect(app.favoriteLocos.map((l) => l.id), ['kr-moga']);
    expect(app.recentLocos, isEmpty);
  });

  test('데이터를 못 읽으면 오류로 남고, 다시 시도하면 기록이 겹치지 않게 읽는다', () async {
    SharedPreferences.setMockInitialValues({
      'lang': 'ko',
      'favorites': ['kr-moga'],
      'recent': ['kr-moga'],
    });
    final app = await _open(failures: 1);
    expect(app.error, isNotNull);
    expect(app.isReady, isFalse);
    expect(app.needsLanguageChoice, isFalse);

    await app.init();
    expect(app.error, isNull);
    expect(app.isReady, isTrue);
    expect(app.recentIds, ['kr-moga']);
    expect(app.favoriteLocos.length, 1);
  });

  test('설정은 다시 켜도 남는다', () async {
    (await _open())
      ..setThemeMode(ThemeMode.dark)
      ..setShowOriginalUnits(false)
      ..setOnlineTiles(true)
      ..setIllustrationPhase(IllustrationPhase.preserved);
    final app = await _open();
    expect(app.themeMode, ThemeMode.dark);
    expect(app.showOriginalUnits, isFalse);
    expect(app.onlineTiles, isTrue);
    expect(app.illustrationPhase, IllustrationPhase.preserved);
  });
}
