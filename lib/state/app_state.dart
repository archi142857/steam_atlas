import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/illustrations.dart';
import '../data/locomotive_repository.dart';
import '../models/filter_query.dart';
import '../models/locomotive.dart';

/// 앱 전역 상태.
///
/// - 데이터 로딩 라이프사이클
/// - 화면들이 공유하는 [FilterQuery]
/// - 언어, 밝기, 저장한 항목, 최근 본 항목, 단위 표시, 삽화 기본 모습 (shared_preferences 에 남긴다)
/// - 삽화 목록(디자인이 넘긴 `assets/illustrations/index.json`)
class AppState extends ChangeNotifier {
  AppState({LocomotiveSource? source})
      : _source = source ?? const AssetLocomotiveSource();

  static const _kTheme = 'themeMode';
  static const _kFavorites = 'favorites';
  static const _kOnlineTiles = 'onlineTiles';
  static const _kOriginalUnits = 'originalUnits';
  static const _kIllustrationPhase = 'illustrationPhase';
  static const _kLang = 'lang';
  static const _kRecent = 'recent';

  /// '최근 본 항목'에 남기는 수.
  static const recentLimit = 20;

  final LocomotiveSource _source;
  SharedPreferences? _prefs;

  LocomotiveRepository? _repo;
  Object? _error;
  bool _loading = false;

  LocomotiveRepository? get repo => _repo;
  Object? get error => _error;
  bool get isLoading => _loading;
  bool get isReady => _repo != null;

  FilterQuery _query = const FilterQuery();
  FilterQuery get query => _query;

  /// 기본은 라이트 — 레이아웃을 라이트 기준으로 잡았다.
  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  /// 온라인 지도 타일 사용 여부.
  ///
  /// **기본은 꺼짐.** 켜면 지도가 도로·지명까지 보이지만 네트워크를 쓰고,
  /// 타일 제공자의 사용 정책을 따라야 한다. 공개 OSM 타일은 앱 프로덕션
  /// 트래픽용이 아니므로, 출시 전에 반드시 자체/상용 타일 URL로 바꿀 것.
  /// (RELEASE.md '지도 타일' 항목 참조)
  bool _onlineTiles = false;
  bool get onlineTiles => _onlineTiles;

  /// 제원표에 원래 단위(42 in, 140 psi …)를 함께 보여 줄지. 기본은 켜짐(설정 '단위').
  bool _showOriginalUnits = true;
  bool get showOriginalUnits => _showOriginalUnits;

  /// 화면과 글의 언어. 처음에는 기기 언어를 따르고(한국어가 아니면 영어), 첫 실행 언어 창과 설정에서 바꾼다.
  Lang _lang = _deviceLang();
  Lang get lang => _lang;

  /// 언어를 고른 적이 있는가. 없으면 첫 실행 언어 창을 띄운다.
  bool _langChosen = false;
  bool get needsLanguageChoice => isReady && !_langChosen;

  static Lang _deviceLang() =>
      PlatformDispatcher.instance.locale.languageCode == 'ko' ? Lang.ko : Lang.en;

  /// 저장한 순서대로(먼저 저장한 것이 앞).
  final Set<String> _favorites = <String>{};
  Set<String> get favorites => Set.unmodifiable(_favorites);

  /// 최근에 본 것이 앞.
  final List<String> _recent = <String>[];
  List<String> get recentIds => List.unmodifiable(_recent);

  /// 삽화 목록. 못 읽으면 비어 있고, 그러면 모든 기관차를 차륜 도식으로 그린다.
  IllustrationIndex _illustrations = IllustrationIndex.empty;
  IllustrationIndex get illustrations => _illustrations;

  /// 설정 '삽화 기본 모습'(조립 당시 · 운행 당시 · 보존 모습). 고르지 않았으면 목록의 기본값(조립 당시).
  IllustrationPhase? _illustrationPhase;
  IllustrationPhase get illustrationPhase => _illustrationPhase ?? _illustrations.defaultPhase;

  /// 이 기관차에 그릴 삽화 판본. 고른 모습이 없으면 목록의 `fallback` 순서로. 삽화가 없으면 null(→ 차륜 도식).
  IllustrationVariant? illustrationFor(String id) => _illustrations.pick(id, illustrationPhase);

  Future<void> init() async {
    if (_loading || _repo != null) return;
    _loading = true;
    _error = null;
    notifyListeners();

    // 설정 복원은 실패해도 앱은 떠야 한다 — 데이터 로딩과 분리해서 감싼다.
    try {
      _prefs = await SharedPreferences.getInstance();
      _themeMode = _parseTheme(_prefs!.getString(_kTheme));
      // '다시 시도'로 또 불려도 두 번 들어가지 않게 비우고 넣는다
      _favorites
        ..clear()
        ..addAll(_prefs!.getStringList(_kFavorites) ?? const []);
      _onlineTiles = _prefs!.getBool(_kOnlineTiles) ?? false;
      _showOriginalUnits = _prefs!.getBool(_kOriginalUnits) ?? true;
      _illustrationPhase = IllustrationPhase.parse(_prefs!.getString(_kIllustrationPhase));
      _recent
        ..clear()
        ..addAll(_prefs!.getStringList(_kRecent) ?? const []);
      final lang = switch (_prefs!.getString(_kLang)) {
        'ko' => Lang.ko,
        'en' => Lang.en,
        _ => null,
      };
      if (lang != null) {
        _lang = lang;
        _langChosen = true;
      }
    } catch (e) {
      debugPrint('설정을 불러오지 못했습니다 (기본값 사용): $e');
    }

    // 삽화 목록도 실패해도 앱은 뜬다 — 그때는 차륜 도식만 그린다.
    try {
      _illustrations = await IllustrationIndex.load();
    } catch (e) {
      debugPrint('삽화 목록을 불러오지 못했습니다 (차륜 도식만 그림): $e');
    }

    try {
      _repo = LocomotiveRepository(await _source.load());
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  static ThemeMode _parseTheme(String? raw) => switch (raw) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };

  static String _themeName(ThemeMode m) => switch (m) {
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
        ThemeMode.dark => 'dark',
      };

  // ── 언어 ────────────────────────────────────────────────
  /// 화면 언어를 바꾼다. 첫 실행 언어 창에서 누르는 동안은 화면만 바뀌고, [confirmLang] 을 불러야 남는다.
  void setLang(Lang value) {
    if (_lang == value) return;
    _lang = value;
    notifyListeners();
    if (_langChosen) _prefs?.setString(_kLang, value.name);
  }

  /// 첫 실행 언어 창의 '시작하기'.
  void confirmLang() {
    if (_langChosen) return;
    _langChosen = true;
    notifyListeners();
    _prefs?.setString(_kLang, _lang.name);
  }

  // ── 테마 ────────────────────────────────────────────────
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    _prefs?.setString(_kTheme, _themeName(mode));
  }

  void setOnlineTiles(bool value) {
    if (_onlineTiles == value) return;
    _onlineTiles = value;
    notifyListeners();
    _prefs?.setBool(_kOnlineTiles, value);
  }

  void setShowOriginalUnits(bool value) {
    if (_showOriginalUnits == value) return;
    _showOriginalUnits = value;
    notifyListeners();
    _prefs?.setBool(_kOriginalUnits, value);
  }

  void setIllustrationPhase(IllustrationPhase value) {
    if (_illustrationPhase == value) return;
    _illustrationPhase = value;
    notifyListeners();
    _prefs?.setString(_kIllustrationPhase, value.name);
  }

  // ── 필터 조작 ────────────────────────────────────────────
  void setQuery(FilterQuery q) {
    _query = q;
    notifyListeners();
  }

  void setText(String text) => setQuery(_query.copyWith(text: text));

  void toggleCountry(String code) => setQuery(
        _query.copyWith(countries: FilterQuery.toggled(_query.countries, code)),
      );

  void toggleEra(String id) =>
      setQuery(_query.copyWith(eras: FilterQuery.toggled(_query.eras, id)));

  void toggleService(ServiceType t) => setQuery(
        _query.copyWith(
            serviceTypes: FilterQuery.toggled(_query.serviceTypes, t)),
      );

  void toggleStatus(LocoStatus s) => setQuery(
        _query.copyWith(statuses: FilterQuery.toggled(_query.statuses, s)),
      );

  void toggleGauge(int mm) =>
      setQuery(_query.copyWith(gauges: FilterQuery.toggled(_query.gauges, mm)));

  void toggleLiveryFamily(LiveryFamily f) => setQuery(
        _query.copyWith(
            liveryFamilies: FilterQuery.toggled(_query.liveryFamilies, f)),
      );

  void toggleShape(String id) =>
      setQuery(_query.copyWith(shapes: FilterQuery.toggled(_query.shapes, id)));

  void setSort(SortBy by, {bool? descending}) =>
      setQuery(_query.copyWith(sortBy: by, descending: descending));

  /// 필터만 지운다. 정렬 기준·방향은 그대로 (프리뷰와 같은 동작).
  void clearFilters() =>
      setQuery(FilterQuery(sortBy: _query.sortBy, descending: _query.descending));

  // ── 비교 ─────────────────────────────────────────────────
  // 두 량을 나란히 놓고 제원을 대조한다. 세션 동안만 유지(저장하지 않는다).
  final List<String> _compare = <String>[];
  List<String> get compareIds => List.unmodifiable(_compare);
  bool isCompared(String id) => _compare.contains(id);

  /// 비교 목록 토글. 최대 2량 — 셋째를 넣으면 가장 먼저 넣은 것이 빠진다. 반환: 넣었으면 true, 뺐으면 false.
  bool toggleCompare(String id) {
    if (_compare.remove(id)) {
      notifyListeners();
      return false;
    }
    if (_compare.length >= 2) _compare.removeAt(0);
    _compare.add(id);
    notifyListeners();
    return true;
  }

  void clearCompare() {
    if (_compare.isEmpty) return;
    _compare.clear();
    notifyListeners();
  }

  List<Locomotive> get compareLocos => _locos(_compare);

  // ── 저장한 항목 ──────────────────────────────────────────
  bool isFavorite(String id) => _favorites.contains(id);

  void toggleFavorite(String id) {
    if (!_favorites.remove(id)) _favorites.add(id);
    notifyListeners();
    _saveFavorites();
  }

  void clearFavorites() {
    if (_favorites.isEmpty) return;
    _favorites.clear();
    notifyListeners();
    _saveFavorites();
  }

  void _saveFavorites() => _prefs?.setStringList(_kFavorites, _favorites.toList());

  /// 나중에 저장한 것이 앞.
  List<Locomotive> get favoriteLocos => _locos(_favorites.toList().reversed);

  // ── 최근 본 항목 ─────────────────────────────────────────
  /// 항목을 열었을 때 부른다. 이미 있으면 맨 앞으로 옮긴다.
  void addRecent(String id) {
    if (_recent.isNotEmpty && _recent.first == id) return;
    _recent
      ..remove(id)
      ..insert(0, id);
    if (_recent.length > recentLimit) _recent.removeRange(recentLimit, _recent.length);
    notifyListeners();
    _saveRecent();
  }

  void clearRecent() {
    if (_recent.isEmpty) return;
    _recent.clear();
    notifyListeners();
    _saveRecent();
  }

  void _saveRecent() => _prefs?.setStringList(_kRecent, _recent.toList());

  List<Locomotive> get recentLocos => _locos(_recent);

  /// id 를 기관차로. 데이터에서 빠진 id 는 건너뛴다.
  List<Locomotive> _locos(Iterable<String> ids) => _repo == null
      ? const []
      : [for (final id in ids) if (_repo!.byId(id) case final l?) l];

  // ── 조회 헬퍼 ────────────────────────────────────────────
  List<Locomotive> get results => _repo?.query(_query) ?? const [];

  /// 기관차의 도색. 데이터가 아직 안 실렸거나 도색이 없으면 null →
  /// 화면은 무채색 도식으로 그린다.
  Livery? liveryOf(Locomotive l) => _repo?.liveryOf(l);

  /// 기관차의 실루엣 유형. 데이터가 아직 없으면 기본형.
  LocoShape shapeOf(Locomotive l) => _repo?.shapeOf(l) ?? LocoShape.fallback;
}
