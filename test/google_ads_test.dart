import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart' show instanceManager;
import 'package:steam_atlas/core/ads.dart';

/// 광고 SDK 에 무엇을 넘기는지 본다. 개인정보 처리방침과 두 스토어에 적은 답이 이것을 전제로 한다.
void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const native = MethodChannel('steam_atlas/ads');
  final calls = <MethodCall>[];
  late String event;
  late Object? realSize;
  late int android;

  /// SDK 가 광고 [id] 에 일어난 일을 알려 온다.
  Future<void> tell(int id, String name) => messenger.handlePlatformMessage(
        instanceManager.channel.name,
        instanceManager.channel.codec.encodeMethodCall(MethodCall('onAdEvent', {
          'adId': id,
          'eventName': name,
          if (name == 'onAdFailedToLoad') 'loadAdError': LoadAdError(2, 'test', 'offline', null),
        })),
        (_) {},
      );

  /// `MainActivity.kt` 가 하는 답.
  Future<Object?> mainActivity(MethodCall call) async {
    calls.add(call);
    return call.method == 'sdkVersion' ? android : true;
  }

  setUp(() {
    calls.clear();
    event = 'onAdLoaded';
    realSize = const AdSize(width: 358, height: 100);
    android = 36;
    messenger.setMockMethodCallHandler(instanceManager.channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'MobileAds#initialize':
          return InitializationStatus({});
        case 'AdSize#getAnchoredAdaptiveBannerAdSize':
          return 61;
        case 'getAdSize':
          return realSize is Exception ? throw realSize! : realSize;
        case 'loadBannerAd':
          final id = (call.arguments as Map)['adId'] as int;
          Future<void>.delayed(Duration.zero, () => tell(id, event));
      }
      return null;
    });
    messenger.setMockMethodCallHandler(native, mainActivity);
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Map<Object?, Object?> sent(String method) =>
      calls.lastWhere((c) => c.method == method).arguments as Map<Object?, Object?>;

  for (final (platform, unit, start) in [
    (
      TargetPlatform.android,
      'ca-app-pub-3940256099942544/9214589741',
      ['sdkVersion', 'MobileAds#updateRequestConfiguration', 'MobileAds#initialize', 'disableFirstPartyId'],
    ),
    (
      TargetPlatform.iOS,
      'ca-app-pub-3940256099942544/2435281174',
      ['MobileAds#updateRequestConfiguration', 'MobileAds#setSameAppKeyEnabled', 'MobileAds#initialize'],
    ),
  ]) {
    test('${platform.name}: 전체이용가의 맞춤이 아닌 광고만, 아무것도 덧붙이지 않고 달라고 한다', () async {
      debugDefaultTargetPlatformOverride = platform;
      expect(GoogleAds.supported, isTrue);
      final ads = GoogleAds();
      final entry = await ads.load(AdPlace.entry, 358);
      expect(entry!.size, const Size(358, 100));

      // 설정을 모두 마친 뒤에 첫 광고를 부른다. `_init` 은 플러그인이 스스로 부르는 정리다
      final methods = [
        for (final c in calls)
          if (c.method != '_init') c.method
      ];
      expect(methods, [...start, 'loadBannerAd', 'getAdSize']);
      expect(sent('MobileAds#updateRequestConfiguration')['maxAdContentRating'], 'G');
      if (platform == TargetPlatform.iOS) {
        expect(sent('MobileAds#setSameAppKeyEnabled')['isEnabled'], isFalse);
      }
      expect(sent('loadBannerAd')['request'], const AdRequest(nonPersonalizedAds: true));
      expect(sent('loadBannerAd')['adUnitId'], unit, reason: '저장소의 앱은 구글의 시험 광고만 받는다');
      final size = sent('loadBannerAd')['size']! as InlineAdaptiveSize;
      expect((size.width, size.maxHeight), (358, 100));

      calls.clear();
      await ads.load(AdPlace.compare, 390);
      expect([
        for (final c in calls) c.method
      ], [
        'AdSize#getAnchoredAdaptiveBannerAdSize',
        'loadBannerAd',
        'getAdSize'
      ], reason: 'SDK 는 한 번만 켠다');
      expect(sent('loadBannerAd')['request'], const AdRequest(nonPersonalizedAds: true));

      calls.clear();
      entry.dispose();
      await pumpEventQueue();
      expect(calls.single.method, 'disposeAd');
    });
  }

  for (final (name, answer, size) in [
    ('광고를 받지 못하면', 'onAdFailedToLoad', null),
    ('받았는데 크기를 모르면', 'onAdLoaded', null),
    ('크기를 묻다가 고장 나면', 'onAdLoaded', PlatformException(code: 'broken')),
  ]) {
    test('$name null 이고, 받아 두었던 것을 버린다', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      event = answer;
      realSize = size;
      expect(await GoogleAds().load(AdPlace.entry, 358).timeout(const Duration(seconds: 5)), isNull);
      expect(calls.last.method, 'disposeAd');
    });
  }

  test('안드로이드 9 까지는 광고를 받지 않고 SDK 도 켜지 않는다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    for (final place in AdPlace.values) {
      calls.clear();
      android = 28;
      expect(await GoogleAds().load(place, 358), isNull);
      expect(calls.single.method, 'sdkVersion');
      android = 29;
      expect(await GoogleAds().load(place, 358), isNotNull);
    }
  });

  test('자동 새로고침으로 다시 불려도 받아 둔 광고는 그대로다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final ad = await GoogleAds().load(AdPlace.entry, 358);
    final id = sent('loadBannerAd')['adId']! as int;
    calls.clear();
    await tell(id, 'onAdLoaded');
    await tell(id, 'onAdFailedToLoad');
    await pumpEventQueue();
    expect(calls, isEmpty);
    expect(ad!.size, const Size(358, 100));
  });

  test('플러그인이 고장 나도 예외를 내지 않고, 다음에 다시 켜 본다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final ads = GoogleAds();
    messenger.setMockMethodCallHandler(
      native,
      (call) =>
          call.method == 'disableFirstPartyId' ? throw PlatformException(code: 'broken') : mainActivity(call),
    );
    expect(await ads.load(AdPlace.entry, 358), isNull);
    messenger.setMockMethodCallHandler(native, mainActivity);
    expect(await ads.load(AdPlace.entry, 358), isNotNull);
  });

  test('안드로이드와 iOS 가 아니면 광고를 쓰지 않는다', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(GoogleAds.supported, isFalse);
  });
}
