import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// 광고를 두는 자리. 한 화면에 하나씩만 둔다.
enum AdPlace {
  /// 항목 화면의 제원과 연혁 사이. 글과 같이 넘어간다.
  entry,

  /// 비교 화면의 맨 아래. 움직이지 않는다.
  compare,
}

/// 받아 온 광고 하나. 다 쓰면 [dispose] 로 버린다.
class LoadedAd {
  LoadedAd({required this.size, required this.view, required this.dispose, DateTime? at})
      : at = at ?? DateTime.now();
  final Size size;
  final Widget view;
  final VoidCallback dispose;

  /// 받은 때.
  final DateTime at;
}

/// 광고를 받아 오는 곳. 앱에서는 [GoogleAds], 시험에서는 가짜를 넣는다. 없으면 광고 자리도 없다.
abstract class AdSource {
  /// 자리마다 다음에 쓸 광고 하나와 그것을 달라고 한 폭.
  final _next = <AdPlace, (int, Future<LoadedAd?>)>{};

  /// 폭 [width] 에 맞는 광고를 하나 받아 온다. 인터넷이 없거나 받을 광고가 없으면 null 이다.
  @protected
  Future<LoadedAd?> load(AdPlace place, int width);

  /// 두었던 광고를 준다. 없거나 받은 지 한 시간이 지났으면 새로 받아 온다.
  Future<LoadedAd?> take(AdPlace place, int width) async {
    if (_next.remove(place) case (final asked, final coming)?) {
      if (asked == width) {
        final ad = await coming;
        if (ad != null && DateTime.now().difference(ad.at) < const Duration(hours: 1)) return ad;
        ad?.dispose();
      } else {
        unawaited(coming.then((ad) => ad?.dispose())); // 화면을 돌려서 폭이 달라졌다
      }
    }
    return load(place, width);
  }

  /// 다음에 쓸 광고를 미리 받아 둔다.
  void prepare(AdPlace place, int width) => _next[place] ??= (width, load(place, width));

  /// 보이지 못한 광고를 다음에 쓰게 둔다.
  void keep(AdPlace place, int width, LoadedAd ad) {
    if (_next.remove(place) case (_, final coming)?) unawaited(coming.then((ad) => ad?.dispose()));
    _next[place] = (width, Future.value(ad));
  }
}

/// 구글 애드몹(AdMob)의 배너.
///
/// 개인정보 처리방침과 두 스토어에 적은 답이 아래 설정을 전제로 한다. 바꾸면 그것도 같이 고친다.
/// - 맞춤 광고를 요청하지 않고, 검색어나 보고 있는 기관차를 넘기지 않는다([_request]).
/// - 전체이용가(G) 광고만 받는다.
/// - SDK 가 앱 안에서 쓰려고 만드는 ID(퍼블리셔 퍼스트 파티 ID)를 끈다.
/// - 기기의 광고 ID 를 읽지 않는다. 안드로이드는 매니페스트에서 권한을 빼고, iOS 는 추적 허락을 묻지 않는다.
class GoogleAds extends AdSource {
  /// 안드로이드와 iOS 에서만 쓸 수 있다.
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  // 저장소에는 구글의 시험용 광고 ID 만 둔다. 스토어에 올릴 때 --dart-define 으로 진짜 ID 를 준다(RELEASE.md)
  static const _entryUnit = String.fromEnvironment('AD_UNIT_ENTRY');
  static const _compareUnit = String.fromEnvironment('AD_UNIT_COMPARE');
  static const _androidTestUnit = 'ca-app-pub-3940256099942544/9214589741';
  static const _iosTestUnit = 'ca-app-pub-3940256099942544/2435281174';

  static const _request = AdRequest(nonPersonalizedAds: true);
  static const _native = MethodChannel('steam_atlas/ads');

  Future<bool>? _started;

  static String _unit(AdPlace place) {
    final own = switch (place) { AdPlace.entry => _entryUnit, AdPlace.compare => _compareUnit };
    if (own.isNotEmpty) return own;
    return defaultTargetPlatform == TargetPlatform.iOS ? _iosTestUnit : _androidTestUnit;
  }

  @override
  Future<LoadedAd?> load(AdPlace place, int width) async {
    try {
      if (!await (_started ??= _start())) return null;
      return await _banner(place, width);
    } catch (_) {
      // 광고가 고장 나도 앱은 그대로 쓸 수 있어야 한다
      _started = null;
      return null;
    }
  }

  /// 앱을 켤 때 부르지 않고, 광고 자리가 있는 화면을 처음 열 때 부른다.
  ///
  /// 안드로이드 9 까지는 켜지 않고 false 를 준다. 플러그인이 광고를 넣는 방식(texture layer)으로는 배너의 내용이 그려지지
  /// 않고 하얗게 비어 나왔다(안드로이드 9 에뮬레이터). 글과 같이 넘어가는 배너는 끊길 수 있어서 구글도 10 부터 쓰라고
  /// 권한다. https://developers.google.com/admob/flutter/banner 의 'Scrolling limitation on Android 9 and below'
  Future<bool> _start() async {
    final android = defaultTargetPlatform == TargetPlatform.android;
    if (android && (await _native.invokeMethod<int>('sdkVersion'))! < 29) return false;
    final sdk = MobileAds.instance;
    await sdk.updateRequestConfiguration(RequestConfiguration(maxAdContentRating: MaxAdContentRating.g));
    await sdk.setSameAppKeyEnabled(false); // 퍼블리셔 퍼스트 파티 ID 의 옛 이름. iOS 에서만 듣는다
    await sdk.initialize();
    if (android) await _native.invokeMethod<bool>('disableFirstPartyId'); // 안드로이드는 켠 뒤에만 끌 수 있다
    return true;
  }

  Future<LoadedAd?> _banner(AdPlace place, int width) async {
    final size = switch (place) {
      AdPlace.entry => AdSize.getInlineAdaptiveBannerAdSize(width, 100),
      // 구글은 이 함수 대신 화면 높이의 20%(150)까지 커지는 large 를 권한다. 표를 볼 자리를 그만큼 내주지 않으려고
      // 전화기에서 60 안팎인 이것을 쓴다
      AdPlace.compare =>
        // ignore: deprecated_member_use
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width),
    };
    if (size == null) return null;

    // 애드몹에서 자동 새로고침을 켜 두면 아래 둘이 다시 불린다. 처음 답만 듣는다
    final loaded = Completer<bool>();
    void answer(bool ok) => loaded.isCompleted ? null : loaded.complete(ok);
    final banner = BannerAd(
      adUnitId: _unit(place),
      size: size,
      request: _request,
      listener: BannerAdListener(
        onAdLoaded: (_) => answer(true),
        onAdFailedToLoad: (_, __) => answer(false),
      ),
    );
    AdSize? real;
    try {
      await banner.load();
      if (await loaded.future) real = await banner.getPlatformAdSize();
    } finally {
      if (real == null) unawaited(banner.dispose());
    }
    if (real == null) return null;
    return LoadedAd(
      size: Size(real.width.toDouble(), real.height.toDouble()),
      view: AdWidget(ad: banner),
      dispose: banner.dispose,
    );
  }
}
