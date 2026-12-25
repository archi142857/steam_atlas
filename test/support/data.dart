import 'dart:convert';
import 'dart:io';

import 'package:steam_atlas/data/locomotive_repository.dart';
import 'package:steam_atlas/models/locomotive.dart';

/// 앱에 넣는 JSON 을 파일에서 바로 읽는다. 위젯 없이 도는 시험이 쓴다.
LocomotiveDataset loadDataset() {
  Map<String, dynamic> read(String name) =>
      jsonDecode(File('assets/data/$name').readAsStringSync()) as Map<String, dynamic>;
  List<T> list<T>(Object? raw, T Function(Map<String, dynamic>) make) =>
      [for (final e in (raw as List?) ?? const []) make(e as Map<String, dynamic>)];

  final locos = read('locomotives.json');
  return LocomotiveDataset(
    locomotives: list(locos['locomotives'], Locomotive.fromJson),
    eras: list(locos['eras'], Era.fromJson),
    liveries: list(locos['liveries'], Livery.fromJson),
    shapes: list(locos['shapes'], LocoShape.fromJson),
    generalReferences: Reference.listFrom(locos['references']),
    countries: list(read('countries.json')['countries'], Country.fromJson),
  );
}

final hangul = RegExp('[\u1100-\u11FF\u3130-\u318F\uAC00-\uD7A3]');
