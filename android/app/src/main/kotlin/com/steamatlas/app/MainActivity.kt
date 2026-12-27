package com.steamatlas.app

import android.os.Build
import com.google.android.gms.ads.MobileAds
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // 광고 SDK 는 앱 안에서 쓰는 ID(퍼블리셔 퍼스트 파티 ID)를 스스로 만든다. 플러그인에는 안드로이드에서 이것을
        // 끄는 함수가 없어서 여기서 끈다. SDK 를 켠 뒤에만 끌 수 있어서 lib/core/ads.dart 가 때맞춰 부른다.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "steam_atlas/ads")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sdkVersion" -> result.success(Build.VERSION.SDK_INT)
                    "disableFirstPartyId" -> result.success(MobileAds.putPublisherFirstPartyIdEnabled(false))
                    else -> result.notImplemented()
                }
            }
    }
}
