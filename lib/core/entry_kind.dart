import '../models/locomotive.dart';

/// 한 형식을 다룬 항목과 한 량을 다룬 항목을 가른다. 표제란의 칸 이름이 여기서 갈린다.
extension EntryKind on Locomotive {
  /// 한 형식을 다룬 항목인가(C57형, 킹급). 한 량이나 고유한 이름을 다룬 항목(맬러드, 미카3형 129호)이면 false.
  ///
  /// 이름으로 가른다. 형식 칸과 견주면 1호 기관차(영어 이름이 형식 이름)와 킹급(형식은 6000형)이 어긋난다.
  bool get isClassEntry => nameEn.contains('Class') && !nameKo.contains('호');

  /// 수량이 이 항목 한 량이 아니라 같은 형식 전체의 수인가. 맬러드에 '수량 35량'이라고 쓰면 맬러드가 35량인 것으로 읽힌다.
  bool get countsClass => !isClassEntry && (quantityNote != null || (quantityBuilt ?? 0) > 1);

  /// 표제란에서 이름 아래에 적을 형식(맬러드 → LNER A4형, 킹급 → GWR 6000형).
  ///
  /// 형식이 없는 기관차(로켓호)와, 형식을 다룬 항목 가운데 이름에 형식 기호가 이미 있는 것(05형)은 null.
  String? classLine(Lang lang) {
    final symbol = classDesignation?.split(' ').last.replaceFirst(RegExp(r'[형급]$'), '');
    if (symbol == null || (isClassEntry && nameKo.contains(symbol))) return null;
    final line = classOf(lang);
    return line == nameOf(lang) ? null : line; // 1호 기관차의 영어 이름은 형식 이름과 같다
  }
}
