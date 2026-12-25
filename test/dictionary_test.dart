import 'package:flutter_test/flutter_test.dart';
import 'package:steam_atlas/core/dictionary.dart';
import 'package:steam_atlas/core/entry_kind.dart';
import 'package:steam_atlas/core/hangul.dart';
import 'package:steam_atlas/data/locomotive_repository.dart';
import 'package:steam_atlas/models/locomotive.dart';
import 'package:steam_atlas/widgets/side_index.dart';

import 'support/data.dart';

void main() {
  final repo = LocomotiveRepository(loadDataset());

  List<Locomotive> inOrder(Lang lang) =>
      [for (final s in Dictionary.sections(repo, repo.all, DictionaryOrder.name, lang)) ...s.items];
  String? found(String typed, [Lang lang = Lang.ko]) => Dictionary.headword(inOrder(lang), typed, lang)?.id;
  Set<String> matches(String typed) => {for (final l in Dictionary.matches(repo.all, typed)) l.id};

  group('목록의 차례', () {
    test('어느 차례로 묶어도 76량이 한 번씩 나오고, 묶음 안은 이름 순서다', () {
      for (final lang in Lang.values) {
        for (final order in DictionaryOrder.values) {
          final sections = Dictionary.sections(repo, repo.all, order, lang);
          final ids = [for (final s in sections) ...s.items.map((l) => l.id)];
          expect(ids.length, repo.all.length, reason: '$lang $order');
          expect(ids.toSet().length, ids.length, reason: '$lang $order');
          for (final s in sections) {
            expect(s.label, isNotEmpty);
            expect(s.items, isNotEmpty);
            for (var i = 1; i < s.items.length; i++) {
              final a = s.items[i - 1].nameOf(lang), b = s.items[i].nameOf(lang);
              expect(Dictionary.compare(a, b), lessThanOrEqualTo(0), reason: '$a / $b');
            }
          }
        }
      }
    });

    test('가나다 묶음의 머리는 오른쪽 색인의 글자이고 색인과 차례가 같다', () {
      for (final lang in Lang.values) {
        final marks = Dictionary.marks(lang);
        final heads = Dictionary.sections(repo, repo.all, DictionaryOrder.name, lang).map((s) => s.label);
        final at = heads.map(marks.indexOf).toList();
        expect(at, everyElement(greaterThanOrEqualTo(0)));
        expect(at, [...at]..sort());
      }
    });

    test('색인 칸: 된소리는 예사소리, 한글 화면의 라틴 글자는 A, 숫자는 0', () {
      expect(Dictionary.markOf('까치', Lang.ko), 'ㄱ');
      expect(Dictionary.markOf('E형', Lang.ko), 'A');
      expect(Dictionary.markOf('9600형', Lang.ko), '0');
      expect(Dictionary.markOf('Mallard', Lang.en), 'M');
      expect(Dictionary.markOf('9600 Class', Lang.en), '0');
    });

    test('숫자는 수로 견준다', () {
      expect(Dictionary.compare('10형', '9600형'), lessThan(0));
      expect(Dictionary.compare('2-8-2', '2-10-0'), lessThan(0));
      expect(Dictionary.compare('C11형', 'C57형'), lessThan(0));
    });

    test('연표에서 같은 해에 만든 것은 이름 순서다', () {
      List<String> built(int year, Lang lang) => [
            for (final l in repo.all.toList()..sort((a, b) => Dictionary.byYear(a, b, lang)))
              if (Dictionary.yearOf(l) == year) l.nameOf(lang),
          ];
      expect(built(1913, Lang.ko), ['140 C형', '9600형', 'HG 3/4형']);
      expect(built(1913, Lang.en), ['BFD Class HG 3/4', 'JNR Class 9600', 'SNCF Class 140 C']);
    });
  });

  group('검색', () {
    test('치는 도중의 글자도 이어질 표제어와 맞는다', () {
      for (final typed in ['ㅁ', '모', '목', '모가', '모갛', '모가형']) {
        expect(typingKey('모가형').startsWith(typingKey(typed)), isTrue, reason: typed);
      }
      expect(found('모'), 'kr-moga');
      expect(found('목'), 'kr-moga'); // '모가'를 치는 도중
      expect(found('미카 3'), 'kr-mika3-129'); // 띄어쓰기는 무시한다
    });

    test('초성, 풀어 쓴 자모(NFD), 영어 이름', () {
      expect(found('ㅁㄹㄷ'), 'gb-lner-a4-mallard');
      expect(found('\u1106\u1162\u11AF'), 'gb-lner-a4-mallard');
      expect(found('mal', Lang.en), 'gb-lner-a4-mallard');
    });

    test('표제어의 앞이 아니면 자리를 옮기지 않고 맞는 항목을 추린다', () {
      expect(found('가형'), isNull);
      expect(found('  '), isNull);
      expect(matches('가형'), contains('kr-moga'));
      final pacifics = {
        for (final l in repo.all)
          if (l.wheel.whyte.startsWith('4-6-2')) l.id
      };
      expect(matches('4-6-2'), containsAll(pacifics));
      expect(matches('462'), containsAll(pacifics)); // 붙임표 없이 쳐도
      expect(matches('없는이름'), isEmpty);
    });
  });

  test('오른쪽 색인에서 빈 칸을 누르면 다음 칸, 뒤에 없으면 앞 칸으로 간다', () {
    const labels = ['ㄱ', 'ㄴ', 'ㄷ', 'ㄹ'];
    expect(SideIndex.nearest(labels, {'ㄱ', 'ㄷ'}, 0), 'ㄱ');
    expect(SideIndex.nearest(labels, {'ㄱ', 'ㄷ'}, 1), 'ㄷ');
    expect(SideIndex.nearest(labels, {'ㄱ', 'ㄷ'}, 3), 'ㄷ');
    expect(SideIndex.nearest(labels, {}, 2), isNull);
  });

  test('표제란은 한 형식을 다룬 항목과 한 량을 다룬 항목을 가른다', () {
    final moga = repo.byId('kr-moga')!, mallard = repo.byId('gb-lner-a4-mallard')!;
    final mika = repo.byId('kr-mika3-129')!;
    expect([moga.isClassEntry, mallard.isClassEntry, mika.isClassEntry], [true, false, false]);
    // 맬러드의 35량은 같은 형식 전체의 수다
    expect(mallard.countsClass, isTrue);
    expect(moga.countsClass, isFalse);
  });

  test('표제란의 형식 줄: 이름에 형식이 없을 때만 적는다', () {
    String? line(String id, [Lang lang = Lang.ko]) => repo.byId(id)!.classLine(lang);
    expect([line('gb-lner-a4-mallard'), line('gb-lner-a4-mallard', Lang.en)], ['LNER A4형', 'LNER Class A4']);
    expect(line('gb-gwr-king'), 'GWR 6000형');
    expect(line('kr-mika3-129'), '미카3형');
    expect([line('kr-moga'), line('de-drg-05'), line('de-drg-05', Lang.en)], [null, null, null]);
    expect([line('gb-rocket'), line('ar-latrochita')], [null, null]); // 형식이 없는 기관차
    expect([line('jp-class150'), line('jp-class150', Lang.en)], ['JGR 150형', null]); // 영어 이름이 형식 이름이다
  });
}
