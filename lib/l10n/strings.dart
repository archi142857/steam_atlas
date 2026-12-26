import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../models/locomotive.dart';
import '../state/app_state.dart';

/// 화면 문구. 한국어와 영어를 짝으로 한 곳에 둔다.
///
/// 영어는 디자인의 문구표(`S-terms`)를 따른다. 표에 없는 것은 여기서 짧게 쓰고 디자인에 알린다.
/// 기관차 이름·지명·본문은 데이터의 영어 칸을 쓰므로 여기에 없다. 안내문은 해요체로 쓴다.
enum Msg {
  // 탭
  tabDictionary('사전', 'Index'),
  tabTimeline('연표', 'Timeline'),
  tabMap('지도', 'Map'),
  tabSaved('저장', 'Saved'),

  // 버튼
  filter('필터', 'Filter'),
  compare('비교', 'Compare'),
  save('저장', 'Save'),
  unsave('저장 취소', 'Remove from Saved'),
  settings('설정', 'Settings'),
  back('뒤로', 'Back'),
  clear('지우기', 'Clear'),
  clearAll('모두 지우기', 'Clear all'),
  reset('초기화', 'Reset'),
  resetFilter('필터 초기화', 'Reset filter'),
  edit('편집', 'Edit'),
  done('완료', 'Done'),
  remove('빼기', 'Remove'),
  cancel('취소', 'Cancel'),
  retry('다시 시도', 'Try again'),
  sideBySide('나란히 보기', 'Side by side'),
  openInMaps('지도 앱에서 열기', 'Open in Maps'),
  chooseMapApp('지도 앱 선택', 'Choose a map app'),
  zoomIn('확대', 'Zoom in'),
  zoomOut('축소', 'Zoom out'),
  start('시작하기', 'Start'),

  // 언어 창
  language('언어', 'Language'),
  languageLater('나중에 설정에서 바꿀 수 있어요.', 'You can change this later in Settings.'),

  // 사전
  searchHint('이름, 형식, 차륜 배치', 'Name, class or 4-6-2'),
  searchLabel('기관차 검색', 'Search locomotives'),
  indexName('가나다', 'A-Z'),
  indexCountry('나라', 'Country'),
  indexEra('시대', 'Era'),
  indexWheel('차륜 배치', 'Wheels'),
  indexStatus('보존 상태', 'Status'),
  noMatch('찾는 기관차가 없어요.', 'No matching locomotives.'),
  noFilterMatch('필터에 맞는 기관차가 없어요.', 'No locomotives match the filter.'),

  // 표제란과 제원
  nameLabel('이름', 'Name'),
  classLabel('형식', 'Class'),
  wheelArrangement('차륜 배치', 'Wheel arrangement'),
  built('제작', 'Built'),
  numberBuilt('수량', 'Number built'),
  classTotal('같은 형식', 'Class total'),
  status('보존 상태', 'Status'),
  nickname('별명', 'Nickname'),
  specifications('제원', 'Specifications'),
  basis('기준', 'Basis'),
  gauge('궤간', 'Gauge'),
  standardGauge('표준궤', 'Standard gauge'),
  narrowGauge('협궤', 'Narrow gauge'),
  broadGauge('광궤', 'Broad gauge'),
  driverDiameter('동륜 지름', 'Driver diameter'),
  leadingWheelDiameter('선륜 지름', 'Leading wheel diameter'),
  trailingWheelDiameter('종륜 지름', 'Trailing wheel diameter'),
  cylinderSize('실린더', 'Cylinder size'),
  cylinders('실린더 수', 'Cylinders'),
  cylinderLayout('실린더', 'Cylinders'),
  boilerPressure('보일러 압력', 'Boiler pressure'),
  wheelbase('축거', 'Wheelbase'),
  waterCapacity('물탱크', 'Water capacity'),
  topSpeed('최고속도', 'Top speed'),
  recordSpeed('속도 기록', 'Record speed'),
  tractiveEffort('견인력', 'Tractive effort'),
  powerOutput('출력', 'Power output'),
  weight('중량', 'Weight'),
  length('전장', 'Length'),
  noData('자료 없음', 'No data'),
  noSpecs('제원을 아직 확인하지 못했어요.', 'No specifications confirmed yet.'),
  inReview('아직 확인하지 못한 내용이 있어요.', 'Some details in this entry are not confirmed yet.'),

  // 항목의 절
  history('연혁', 'History'),
  location('지금 있는 곳', 'Location'),
  sources('출처', 'Sources'),
  furtherReading('더 읽을거리', 'Further reading'),
  noneSurvive('남아 있는 차량이 없어요.', 'None survive.'),
  noLocation('지금 있는 곳을 확인하지 못했어요.', 'Its location has not been confirmed.'),
  noFurtherReading('이 형식만 다룬 책은 아직 찾지 못했어요.', 'No books on this class alone have been found yet.'),
  generalReferences('여러 나라를 함께 다룬 책', 'Books covering several countries'),
  entryNotFound('항목을 찾지 못했어요.', 'Entry not found.'),
  diagramCaption('차륜 배치와 생김새만 간단히 나타낸 그림', 'Simplified diagram of the wheel arrangement and shape'),
  tenderEstimated('탄수차 크기는 추정', 'tender size estimated'),
  provisionalDrawing('실물과 다른 곳이 있는 임시 그림', 'Provisional drawing, inaccurate in places'),
  // 광고 위에 적을 수 있는 말을 구글이 정해 두었다. 'Ad' 로 줄이지 않는다(support.google.com/adsense/answer/1346295)
  ad('광고', 'Advertisement'),

  // 지도
  working('운행 가능', 'Working'),
  staticDisplay('정태 보존', 'Static display'),
  underRestoration('복원 중', 'Under restoration'),
  replica('복제품', 'Replica'),
  noPlaces('필터에 맞는 보존 위치가 없어요.', 'No locations match the filter.'),

  // 저장과 비교
  savedEntries('저장한 항목', 'Saved entries'),
  recentlyViewed('최근 본 항목', 'Recently viewed'),
  noSaved('저장한 항목이 없어요.', 'No saved entries.'),
  noRecent('최근 본 항목이 없어요.', 'Nothing viewed yet.'),
  noCompare('항목 화면에서 비교를 누르면 여기에 추가돼요.', 'Tap Compare on an entry to add it here.'),
  oneMore('한 량 더 고르면 나란히 볼 수 있어요.', 'Choose one more to see them side by side.'),
  boldIsLarger('굵은 숫자가 더 큰 값이에요.', 'Bold marks the larger value.'),
  weightSameBasis('중량은 둘 다 기관차만 잰 값이에요.', 'Both weights are for the locomotive only.'),
  weightSameBasisTender('중량은 둘 다 탄수차를 포함한 값이에요.', 'Both weights include the tender.'),
  weightDifferentBasis(
    '중량은 한쪽만 탄수차를 포함한 값이라 비교하지 않았어요.',
    'Only one weight includes the tender, so the weights can’t be compared.',
  ),
  weightUnknownBasis(
    '중량은 탄수차를 포함한 값인지 확인하지 못해 비교하지 않았어요.',
    'The weights can’t be compared because it’s unclear whether they include the tender.',
  ),

  // 필터
  country('나라', 'Country'),
  era('시대', 'Era'),
  notableOnly('대표 기관차만', 'Notable only'),
  liveryColor('도색 계열', 'Livery color'),
  shape('생김새', 'Shape'),
  all('모두', 'All'),
  filterScope('사전, 연표, 지도에 함께 적용돼요.', 'Applies to Index, Timeline and Map.'),

  // 설정
  display('화면', 'Display'),
  appearance('밝기', 'Appearance'),
  followDevice('기기 설정', 'Device'),
  light('밝게', 'Light'),
  dark('어둡게', 'Dark'),
  illustrations('삽화', 'Illustrations'),
  defaultView('기본 모습', 'Default view'),
  defaultViewHelp(
    '고른 모습의 삽화가 없으면 다른 모습이 나와요.',
    'If that view is not available, another one is shown.',
  ),
  units('단위', 'Units'),
  metricOnly('미터법만', 'Metric only'),
  withOriginalUnits('원래 단위 함께', 'With original units'),
  onlineMap('온라인 지도', 'Online map'),
  onlineMapHelp('켜면 도로와 지명까지 보여요. 데이터를 써요.', 'Shows roads and place names. Uses data.'),
  savedData('기록', 'Saved data'),
  about('정보', 'About'),
  entries('수록', 'Entries'),
  factChecked('출처 대조', 'Fact-checked'),
  references('참고문헌', 'References'),
  mapData('지도 데이터', 'Map data'),
  version('버전', 'Version'),
  privacyPolicy('개인정보 처리방침', 'Privacy policy'),
  contact('문의와 광고 신고', 'Contact us or report an ad'),
  licenses('오픈소스 라이선스', 'Open-source licenses'),
  ownLicenses('코드는 MIT, 데이터는 CC BY-SA 4.0', 'Code: MIT, data: CC BY-SA 4.0'),
  illustrationRights('삽화는 허락 없이 쓸 수 없음', 'Illustrations: all rights reserved'),
  clearSavedTitle('저장한 항목을 모두 지울까요?', 'Clear all saved entries?'),
  clearRecentTitle('최근 본 항목을 모두 지울까요?', 'Clear all recently viewed entries?'),

  // 알림
  loadFailed('데이터를 불러오지 못했어요.', 'Could not load the data.'),
  linkFailed('링크를 열지 못했어요.', 'Could not open the link.'),
  mapsFailed('지도 앱을 열지 못해 좌표를 복사했어요.', 'Could not open a map app, so the coordinates were copied.'),
  coordinatesCopied('좌표를 복사했어요.', 'Coordinates copied.'),
  compareAdded('비교에 넣었어요.', 'Added to Compare.'),
  compareReplaced('먼저 넣은 항목을 빼고 비교에 넣었어요.', 'Added to Compare. The first entry was removed.');

  const Msg(this.ko, this.en);

  final String ko;
  final String en;

  String of(Lang lang) => lang == Lang.en ? en : ko;
}

/// 숫자나 이름이 들어가는 문구와, 데이터에 영어가 없는 분류 이름.
class Phrases {
  const Phrases(this.lang);
  final Lang lang;

  bool get _en => lang == Lang.en;

  static String _n(int n) {
    final s = '$n';
    return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  }

  static String _plural(int n, String one, String many) => n == 1 ? one : many;

  /// 필터 버튼 — 켜 둔 것이 있으면 개수를 붙인다.
  String filterButton(int active) => active == 0 ? Msg.filter.of(lang) : '${Msg.filter.of(lang)} $active';

  /// 연표 머리 — '76량, 제작 연도순'.
  String byYear(int n) =>
      _en ? '${_n(n)} ${_plural(n, 'locomotive', 'locomotives')}, by year built' : '${_n(n)}량, 제작 연도순';

  /// 기간은 한국어에서 물결표, 영어에서 붙임표로 잇는다.
  String _span(int from, Object to) => _en ? '$from-$to' : '$from~$to';

  /// 시대 머리의 기간과 수. '1880~1919, 13량', 끝이 열린 시대는 '1980~현재, 2량'.
  String eraRange(Era era, int n) {
    final to = era.to >= 2100 ? (_en ? 'present' : '현재') : era.to;
    return '${_span(era.from, to)}, ${locomotives(n)}';
  }

  /// 제작 연도. '1938', 여러 해에 걸쳐 만들었으면 '1936~1945', 모르면 null.
  String? built(Locomotive l) {
    final from = l.builtFrom, to = l.builtTo;
    if (from == null) return null;
    return to == null || to == from ? '$from' : _span(from, to);
  }

  /// '13량' / '13 locomotives'.
  String locomotives(int n) => _en ? '${_n(n)} ${_plural(n, 'locomotive', 'locomotives')}' : '${_n(n)}량';

  /// 지도 머리 — '보존 위치 68곳'.
  String places(int n) => _en ? '${_n(n)} ${_plural(n, 'location', 'locations')}' : '보존 위치 ${_n(n)}곳';

  /// 지도 묶음의 읽기 이름 — '4곳'.
  String cluster(int n) => _en ? '${_n(n)} locations' : '${_n(n)}곳';

  /// 필터 시트의 보기 버튼 — '6량 보기'.
  String show(int n) => _en ? 'Show ${_n(n)}' : '${_n(n)}량 보기';

  /// 상세의 비교 버튼.
  String comparing(int n) => _en ? 'Comparing $n/2' : '비교 중 $n/2';

  /// 설정 '수록' — '76량, 16개국'.
  String collection(int locos, int countries) => _en
      ? '${_n(locos)} ${_plural(locos, 'locomotive', 'locomotives')}, ${_n(countries)} ${_plural(countries, 'country', 'countries')}'
      : '${_n(locos)}량, ${_n(countries)}개국';

  /// 설정 '출처 대조' — '71량 확정, 5량 확인 중'.
  String verified(int done, int left) {
    if (left == 0) return _en ? '${_n(done)} confirmed' : '${_n(done)}량 확정';
    return _en ? '${_n(done)} confirmed, ${_n(left)} in review' : '${_n(done)}량 확정, ${_n(left)}량 확인 중';
  }

  /// 문헌 수 — '109건' / '109'.
  String works(int n) => _en ? _n(n) : '${_n(n)}건';

  /// 비교의 실린더 수 — '3기통' / '3'.
  String cylinderCount(int n) => _en ? '$n' : '$n기통';

  /// 접어 둔 나라 전반 문헌 — '한국 증기기관차 전반'. 영어는 미국과 영국 앞에 the 를 붙인다.
  String countryReferences(String country) {
    if (!_en) return '$country 증기기관차 전반';
    return 'Steam locomotives of ${const {'UK', 'USA'}.contains(country) ? 'the ' : ''}$country';
  }

  /// 나라 이름. 목록·연표·필터에 쓰는 짧은 이름이고, 표에 없는 나라는 데이터의 이름을 쓴다.
  String country(Country? c, {String fallback = ''}) {
    if (c == null) return fallback;
    final short = _shortCountry[c.code];
    if (short != null) return _en ? short.$2 : short.$1;
    return _en ? c.nameEn : c.nameKo;
  }

  static const _shortCountry = <String, (String, String)>{
    'ZA': ('남아공', 'South Africa'),
    'RU': ('러시아', 'Russia'),
    'US': ('미국', 'USA'),
    'GB': ('영국', 'UK'),
  };

  String era(Era e) => _en ? e.nameEn : e.nameKo;
  String eraNote(Era e) => _en && e.noteEn.isNotEmpty ? e.noteEn : e.note;

  String shape(LocoShape s) => _en && s.nameEn.isNotEmpty ? s.nameEn : s.nameKo;

  String liveryFamily(LiveryFamily f) => _en
      ? switch (f) {
          LiveryFamily.black => 'Black',
          LiveryFamily.gray => 'Gray',
          LiveryFamily.green => 'Green',
          LiveryFamily.blue => 'Blue',
          LiveryFamily.red => 'Red',
          LiveryFamily.yellow => 'Yellow',
        }
      : f.labelKo;

  /// 궤간 이름. 표준궤가 정해지기 전의 1,321 mm 와 1,422 mm(페니다렌, 로코모션 1호)는 협궤라고 부르지 않아 null 이다.
  String? gaugeClass(int mm) => switch (mm) {
        1435 => Msg.standardGauge.of(lang),
        > 1435 => Msg.broadGauge.of(lang),
        <= 1067 => Msg.narrowGauge.of(lang),
        _ => null,
      };
}

extension StringsContext on BuildContext {
  /// 지금 화면 언어. 언어를 바꾸면 이 값을 쓰는 화면이 다시 그려진다.
  Lang get lang => select<AppState, Lang>((a) => a.lang);

  String t(Msg m) => m.of(lang);
  Phrases get phrases => Phrases(lang);

  /// 단추를 누른 뒤처럼 화면을 그리는 중이 아닐 때.
  Phrases get phrasesRead => Phrases(read<AppState>().lang);
}
