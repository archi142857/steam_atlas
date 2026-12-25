import '../models/locomotive.dart';

/// 한 형식을 다룬 항목과 한 량을 다룬 항목을 가른다. 표제란의 칸 이름이 여기서 갈린다.
extension EntryKind on Locomotive {
  /// 한 형식을 다룬 항목인가(C57형, 킹급). 한 량이나 고유한 이름을 다룬 항목(맬러드, 미카3형 129호)이면 false.
  ///
  /// 원고의 형식 칸이 데이터에 들어오면 그것으로 가른다. 그때까지는 이름으로 본다.
  bool get isClassEntry => nameEn.contains('Class') && !nameKo.contains('호');

  /// 수량이 이 항목 한 량이 아니라 같은 형식 전체의 수인가. 맬러드에 '수량 35량'이라고 쓰면 맬러드가 35량인 것으로 읽힌다.
  bool get countsClass => !isClassEntry && (quantityNote != null || (quantityBuilt ?? 0) > 1);
}
