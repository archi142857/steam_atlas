# 광고 SDK 가 끌어오는 WorkManager 2.7.0 과 Room 2.2.5 는 아래 두 종류의 클래스를 이름으로 찾아 만든다. 거기 든 규칙은
# AGP 9 전에 쓴 것이라 생성자를 남기지 않고, 그러면 릴리스 앱이 켜자마자 죽는다. 디버그 앱에서는 보이지 않는다.
# https://developer.android.com/build/releases/agp-9-0-0-release-notes 의 android.r8.strictFullModeForKeepRules
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.InputMerger { <init>(); }
