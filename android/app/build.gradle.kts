plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 스토어에 올릴 때 쓰는 서명 키. 키 파일과 비밀번호는 저장소에 두지 않고 환경 변수로만 받는다.
val uploadKeystore: String? = System.getenv("STEAM_ATLAS_KEYSTORE_FILE")?.takeIf { it.isNotBlank() }

// 광고를 받는 앱 ID(AdMob). 저장소에는 구글의 시험용 ID 만 두고, 스토어에 올릴 때 환경 변수로 바꾼다.
val adMobAppId: String =
    System.getenv("STEAM_ATLAS_ADMOB_APP_ID")?.takeIf { it.isNotBlank() } ?: "ca-app-pub-3940256099942544~3347511713"

android {
    namespace = "com.steamatlas.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // 스토어에 올린 뒤에는 바꿀 수 없다. iOS 와 지도 타일(lib/screens/map_screen.dart)도 같은 값을 쓴다.
        applicationId = "com.steamatlas.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // 둘 다 pubspec.yaml 의 version 에서 온다.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["adMobAppId"] = adMobAppId
    }

    signingConfigs {
        if (uploadKeystore != null) {
            create("upload") {
                storeFile = file(uploadKeystore)
                storePassword = System.getenv("STEAM_ATLAS_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("STEAM_ATLAS_KEY_ALIAS")
                keyPassword = System.getenv("STEAM_ATLAS_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // 키를 주지 않으면 디버그 키로 서명한다. 기기에서 돌려 볼 수는 있지만 Play 에는 올릴 수 없다.
            signingConfig = signingConfigs.getByName(if (uploadKeystore != null) "upload" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
