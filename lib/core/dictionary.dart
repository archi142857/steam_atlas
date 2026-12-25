import '../data/locomotive_repository.dart';
import '../l10n/strings.dart';
import '../models/locomotive.dart';
import 'hangul.dart';

/// 사전 목록의 차례(색인 탭) — 가나다, 나라, 시대, 차륜 배치, 보존 상태.
enum DictionaryOrder {
  name(Msg.indexName),
  country(Msg.indexCountry),
  era(Msg.indexEra),
  wheel(Msg.indexWheel),
  status(Msg.indexStatus);

  const DictionaryOrder(this.label);
  final Msg label;
}

/// 목록의 한 묶음 — 머리글과 그 아래 항목들.
class DictionarySection {
  const DictionarySection(this.label, this.items);
  final String label;
  final List<Locomotive> items;
}

/// 사전 목록을 만들고, 친 글자로 표제어를 찾는다. 위젯 없이 시험한다.
///
/// 검색은 전자사전처럼 움직인다: 친 글자로 시작하는 표제어가 있으면 목록은 그대로 두고 그 자리로 간다([headword]).
/// 그런 표제어가 없으면(형식 '4-6-2', 별명, 이름 가운데 낱말) 맞는 항목만 추린다([matches]).
class Dictionary {
  const Dictionary._();

  /// 오른쪽 색인 글자. 한국어는 ㄱ–ㅎ 과 라틴 글자(A), 숫자(0). 영어는 A–Z 와 숫자(0).
  static List<String> marks(Lang lang) => lang == Lang.en ? _marksEn : _marksKo;

  static const _marksKo = ['ㄱ', 'ㄴ', 'ㄷ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅅ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ', 'A', '0'];
  static final _marksEn = [for (var c = 0x41; c <= 0x5A; c++) String.fromCharCode(c), '0'];

  /// 된소리는 예사소리 칸에 넣는다.
  static const _plain = {'ㄲ': 'ㄱ', 'ㄸ': 'ㄷ', 'ㅃ': 'ㅂ', 'ㅆ': 'ㅅ', 'ㅉ': 'ㅈ'};

  /// 표제어가 들어갈 색인 칸.
  static String markOf(String headword, Lang lang) {
    final key = initials(headword.trim());
    if (key.isEmpty) return '0';
    final first = String.fromCharCode(key.runes.first);
    if (lang == Lang.ko) {
      final c = _plain[first] ?? first;
      if (_marksKo.contains(c)) return c;
      return _isLetter(first) ? 'A' : '0';
    }
    final upper = first.toUpperCase();
    return _marksEn.contains(upper) && upper != '0' ? upper : '0';
  }

  static bool _isLetter(String s) => s.toUpperCase() != s.toLowerCase();

  /// 숫자 토막은 수로 견주는 이름 순서 — '10형'이 '9600형'보다, '2-8-2'가 '2-10-0'보다 앞에 온다.
  static int compare(String a, String b) {
    final x = _chunks(a), y = _chunks(b);
    for (var i = 0; i < x.length && i < y.length; i++) {
      final m = int.tryParse(x[i]), n = int.tryParse(y[i]);
      final d = m != null && n != null ? m.compareTo(n) : x[i].compareTo(y[i]);
      if (d != 0) return d;
    }
    final d = x.length.compareTo(y.length);
    return d != 0 ? d : a.compareTo(b);
  }

  static final _chunk = RegExp(r'\d+|\D+');
  static List<String> _chunks(String s) => _chunk.allMatches(s.toLowerCase()).map((m) => m[0]!).toList();

  /// 연표에서 자리를 정하는 해.
  static int yearOf(Locomotive l) => l.builtFrom ?? l.builtTo ?? 0;

  /// 연표의 차례. 같은 해에 만든 것은 이름 순서다.
  static int byYear(Locomotive a, Locomotive b, Lang lang) {
    final d = yearOf(a).compareTo(yearOf(b));
    return d != 0 ? d : compare(a.nameOf(lang), b.nameOf(lang));
  }

  /// 보존 상태의 차례(필터 시트와 같다).
  static const statusOrder = [
    LocoStatus.operational,
    LocoStatus.operable,
    LocoStatus.static_,
    LocoStatus.restoration,
    LocoStatus.replica,
    LocoStatus.scrapped,
  ];

  /// [items] 를 고른 차례로 묶는다. 묶음 안은 늘 이름 순서다.
  static List<DictionarySection> sections(
    LocomotiveRepository repo,
    Iterable<Locomotive> items,
    DictionaryOrder order,
    Lang lang,
  ) {
    final p = Phrases(lang);
    final sorted = items.toList()..sort((a, b) => compare(a.nameOf(lang), b.nameOf(lang)));

    List<DictionarySection> group<K>(K Function(Locomotive) key, Iterable<K> keys, String Function(K) label) {
      final map = <K, List<Locomotive>>{};
      for (final l in sorted) {
        (map[key(l)] ??= []).add(l);
      }
      return [
        for (final k in keys)
          if (map[k] case final list?) DictionarySection(label(k), list),
      ];
    }

    switch (order) {
      case DictionaryOrder.name:
        return group((l) => markOf(l.nameOf(lang), lang), marks(lang), (m) => m);
      case DictionaryOrder.country:
        String label(String code) => p.country(repo.country(code), fallback: code);
        final codes = {for (final l in sorted) l.countryCode}.toList()
          ..sort((a, b) => compare(label(a), label(b)));
        return group((l) => l.countryCode, codes, label);
      case DictionaryOrder.era:
        return group((l) => l.eraId, [for (final e in repo.eras) e.id], (id) => p.era(repo.era(id)!));
      case DictionaryOrder.wheel:
        final wheels = {for (final l in sorted) l.wheel.whyte}.toList()..sort(compare);
        return group((l) => l.wheel.whyte, wheels, (w) => w);
      case DictionaryOrder.status:
        return group((l) => l.status, statusOrder, (s) => s.label(lang));
    }
  }

  /// 친 글자로 시작하는 첫 표제어. 목록에 보이는 차례대로 찾는다. 없으면 null.
  static Locomotive? headword(Iterable<Locomotive> inOrder, String typed, Lang lang) {
    if (typed.trim().isEmpty) return null;
    final cho = isChoseongQuery(typed);
    final key = cho ? initials(typed) : typingKey(typed);
    if (key.isEmpty) return null;
    for (final l in inOrder) {
      final name = l.nameOf(lang);
      if ((cho ? initials(name) : typingKey(name)).startsWith(key)) return l;
    }
    return null;
  }

  /// 이름, 별명, 형식, 번호, 차륜 배치, 설계자, 운영사, 제작사, 태그, 보존 상태 어디에든 친 글자가 있는 항목.
  /// '4-6-2' 는 '462' 로 쳐도 찾는다.
  static List<Locomotive> matches(Iterable<Locomotive> items, String typed) {
    final cho = isChoseongQuery(typed);
    final key = cho ? initials(typed) : typingKey(typed);
    if (key.isEmpty) return const [];
    final digits = RegExp(r'^\d{3,}$').hasMatch(key);
    return [
      for (final l in items)
        if ((cho ? initials(l.searchIndex) : typingKey(l.searchIndex)).contains(key) ||
            (digits && l.wheel.whyte.replaceAll('-', '').startsWith(key)))
          l,
    ];
  }
}
