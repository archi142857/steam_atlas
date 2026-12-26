import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:steam_atlas/core/ads.dart';

/// 시험용 광고. 앱이 달라고 하면 적어 두었다가 [send] 를 부를 때 보낸다.
class FakeAds extends AdSource {
  /// 앱이 달라고 한 자리와 폭.
  final asked = <(AdPlace, int)>[];
  final _waiting = <Completer<LoadedAd?>>[];

  /// 앱이 버린 광고의 수.
  int disposed = 0;

  @override
  Future<LoadedAd?> load(AdPlace place, int width) {
    asked.add((place, width));
    final waiting = Completer<LoadedAd?>();
    _waiting.add(waiting);
    return waiting.future;
  }

  /// 기다리는 자리에 광고를 보낸다. [size] 가 null 이면 받지 못한 것이다. [at] 은 받은 때.
  void send(Size? size, {DateTime? at}) {
    for (final w in _waiting) {
      w.complete(size == null
          ? null
          : LoadedAd(size: size, view: const FakeAdView(), dispose: () => disposed++, at: at));
    }
    _waiting.clear();
  }
}

class FakeAdView extends StatelessWidget {
  const FakeAdView({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Color(0xFFDCE6F2));
}
