# 출시 준비

Google Play와 App Store에 출시하기 전에 할 일을 적는다. 스토어 규칙은 2026년 12월 25일과 27일에 공식 문서에서 확인했다. 규칙은 자주 바뀌므로 제출하기 전에 링크를 다시 확인한다.

아직 어느 스토어에도 출시하지 않았다. 웹, 안드로이드, iOS 빌드는 모두 확인했다. 안드로이드는 에뮬레이터(Android 7.0, 10, 17)에서만 실행해 봤다. iOS는 서명 없이 빌드만 했고, 아이폰에서는 아직 실행해 보지 않았다.

## 정한 것

- 앱 ID: `com.steamatlas.app`. 출시한 뒤에는 바꿀 수 없다.
- 앱 이름: `Steam Atlas`. Google Play에서는 무엇을 다루는 앱인지 알 수 있게 이름 뒤에 짧은 설명을 붙인다.
- 계정 종류: 개인 계정으로 출시한다. 두 스토어 모두 개발자의 법적 이름을 공개한다.
- 온라인 지도: 그대로 둔다. 아래 '지도 타일'의 조건을 지켜야 한다.

## 권리와 개인정보

### 지도 타일

온라인 지도를 켜면 `tile.openstreetmap.org`에서 타일을 받는다. 기부로 운영하는 서버라 [타일 사용 정책](https://operations.osmfoundation.org/policies/tiles/)을 지켜야 한다. 정책을 어기거나 사용량이 많으면 예고 없이 차단될 수 있다.

| 정책 | 지금 앱 |
| --- | --- |
| 요청할 때 어느 앱인지 밝힌다(User-Agent). | 앱 ID(`com.steamatlas.app`)를 넣어 보낸다. |
| 지도에 OpenStreetMap 저작자를 표시한다. | 온라인 지도를 켜면 표시된다. |
| 받은 타일을 저장해 두고 다시 쓴다. | `flutter_map`이 처리한다. |
| 보고 있지 않은 곳의 타일을 미리 받지 않는다. | 넓은 곳을 미리 받는 기능은 없다. 화면 바로 바깥의 한 줄만 더 받는다. |
| 앱을 업데이트하지 않고도 타일 주소를 바꿀 수 있게 한다(권장). | 주소가 코드에 적혀 있어 업데이트해야 바꿀 수 있다. |

### 사진

지금은 사진이 없다. 넣을 때는 다음을 지킨다.

- 위키미디어 공용의 퍼블릭 도메인, CC BY, CC BY-SA 사진처럼 이용 조건이 분명한 것만 고른다. 검색해서 나온 사진을 그대로 쓰지 않는다.
- 사진마다 저작자, 라이선스, 원본 주소를 데이터에 적고 화면에 보여 준다. 지금 데이터에는 이를 적을 칸이 없다.

### 글과 데이터

- 항목의 글은 자료에서 확인한 사실을 바탕으로 새로 썼다. 위키백과(CC BY-SA 4.0)나 나무위키(CC BY-NC-SA 2.0 KR)의 문장을 옮기면 그 라이선스를 따라야 하므로 옮기지 않는다.
- 세계 지도와 글꼴의 라이선스는 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)에 적었다.

### 개인정보 처리방침

두 스토어 모두 개인정보 처리방침을 요구한다. 스토어에 방침의 주소를 적고, 앱 안에서도 방침을 볼 수 있게 해야 한다([Google 사용자 데이터 정책](https://support.google.com/googleplay/android-developer/answer/10144311), [Apple 심사 지침 5.1.1](https://developer.apple.com/app-store/review/guidelines/#data-collection-and-storage)). 한국어와 영어로 써서 GitHub Pages에 올리고 설정 화면에 링크를 넣는다.

방침에는 다음을 적는다.

- 저장한 기관차와 설정은 기기에 남고 개발자에게 전송되지 않는다. 기기 백업이 켜져 있으면 Google 계정이나 iCloud에 백업될 수 있다. 개발자가 운영하는 서버는 없다.
- 광고를 표시할 때 Google의 광고 SDK가 IP 주소, 앱을 실행하거나 광고를 누른 기록, 진단 정보, 앱이나 기기를 구분하는 식별자를 수집한다. Google이 이 정보를 어떻게 쓰는지는 [Google의 안내](https://policies.google.com/technologies/partner-sites)로 링크한다.
- 온라인 지도를 켜면 타일 서버에 접속하고, 이때 서버가 기기의 IP 주소를 알 수 있다.
- 지도 앱이나 출처 링크를 열면 다른 앱이나 사이트로 이동한다.

## 광고

AdMob 배너 광고를 넣는다. 한 화면에 하나만 두고, 화면을 덮는 광고와 맞춤 광고는 쓰지 않는다.

- 테스트할 때는 Google의 [테스트 광고](https://developers.google.com/admob/flutter/banner)만 쓴다. 실제 광고로 테스트하면 계정이 정지될 수 있다. 실제 광고 단위 ID는 저장소에 올리지 않고 빌드할 때 넣는다.
- 모든 광고 요청에서 맞춤 광고를 끄고 광고 등급을 G로 제한한다.
- 광고 SDK를 넣으면 안드로이드 앱에 광고 ID 권한(`AD_ID`)이 자동으로 들어간다. 광고 ID를 쓰지 않으므로 매니페스트에서 이 권한을 뺀다([광고 ID](https://support.google.com/googleplay/android-developer/answer/6048248)).
- iOS에서는 광고 식별자를 읽지 않으므로 추적 허용 창을 띄우지 않는다([사용자 추적 규칙](https://developer.apple.com/support/user-privacy-and-data-use/)).
- 부적절한 광고를 앱에서 신고할 수 있어야 한다([Apple 심사 지침 2.5.18](https://developer.apple.com/app-store/review/guidelines/#software-requirements)). 설정 화면에 문의 페이지 링크를 넣는다.
- 개발자 웹사이트 도메인의 루트 디렉터리에 [`app-ads.txt`](https://support.google.com/admob/answer/9363762)를 둔다. 스토어 등록정보에도 그 웹사이트를 적어야 AdMob이 파일을 찾는다.
- 유럽 경제 지역의 일부 나라와 영국, 스위스에서는 맞춤 광고가 아니어도 이용자의 동의를 받아야 한다([맞춤이 아닌 광고](https://support.google.com/admob/answer/7676680)). 처음에는 유럽 경제 지역과 영국, 스위스를 빼고 출시한다.

광고를 넣거나 앱을 유료로 팔면 사업자등록과 세금 신고가 필요할 수 있으니 세무서나 세무사에게 확인한다.

## 빌드

### 플랫폼 폴더

앱 ID, 앱 이름, 앱 아이콘, 시작 화면, 권한, 서명 설정은 `android/`와 `ios/`에 있다. 앱 ID와 이름, 인터넷 권한, 아이콘과 시작 화면 그림의 크기는 `test/platforms_test.dart`가 확인한다. 서명 키 파일과 비밀번호는 저장소에 올리지 않는다.

### 안드로이드

- 온라인 지도에 필요한 인터넷 권한은 `android/app/src/main/AndroidManifest.xml`에 있다. 기본 지도는 이 권한이 없어도 나온다.
- 서명 키를 만들고 아래 환경 변수를 지정한 뒤 `flutter build appbundle --release`로 `.aab` 파일을 만든다. `STEAM_ATLAS_KEYSTORE_FILE`을 지정하지 않으면 디버그 키로 서명되어 Play에 올릴 수 없다.
  - `STEAM_ATLAS_KEYSTORE_FILE`: 키 파일의 절대 경로
  - `STEAM_ATLAS_KEYSTORE_PASSWORD`: 키 파일의 비밀번호
  - `STEAM_ATLAS_KEY_ALIAS`: 키의 별칭
  - `STEAM_ATLAS_KEY_PASSWORD`: 키의 비밀번호
- Play 앱 서명을 쓰면 업로드 키를 잃어버려도 새 키로 바꿀 수 있다.
- Play는 새 앱과 업데이트에 [targetSdk 36(Android 16) 이상](https://support.google.com/googleplay/android-developer/answer/11926878)을 요구한다. Flutter 3.47.9의 기본값이 36이라 따로 바꿀 것이 없다.
- [16KB 메모리 페이지](https://developer.android.com/guide/practices/page-sizes)를 쓰는 기기도 지원해야 한다. 지원하지 않는 파일을 올리면 Play Console에 경고가 나온다.

### iOS

- 맥이 필요하다. [Xcode 26 이상과 iOS 26 SDK](https://developer.apple.com/news/upcoming-requirements/)로 빌드한다. Flutter 3.47.9가 iOS 15부터 지원하므로 앱의 지원 버전도 iOS 15 이상으로 한다.
- `flutter build ipa --release`로 만든 파일을 Xcode나 Transporter로 올린다.
- `ios/Runner/Info.plist`의 `ITSAppUsesNonExemptEncryption`은 `false`로 적어 두었다. 앱에서 쓰는 암호화가 HTTPS뿐이기 때문이다. 이 값이 있으면 새 버전을 제출할 때 App Store Connect가 암호화에 관해 묻지 않는다([암호화 신고](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)).
- 맥이 없으면 Codemagic이나 GitHub Actions의 맥에서 빌드할 수 있다. 그래도 실제 기기에서 확인하기는 어려우므로 안드로이드부터 출시하는 편이 낫다.
- 저장소의 워크플로(`.github/workflows/ios-build.yml`)는 서명 없이 빌드가 되는지만 확인한다. 스토어에 올리려면 서명해서 `.ipa` 파일을 만드는 단계를 추가해야 한다.

### 확인할 것

- [ ] `flutter analyze`와 `flutter test`
- [ ] 안드로이드 기기와 아이폰에서 실행
- [ ] 릴리스 빌드에서 온라인 지도 켜기
- [ ] 앱 아이콘과 시작 화면
- [ ] 기기의 글자 크기를 가장 크게 했을 때의 화면
- [ ] 설정 화면의 개인정보 처리방침 링크와 문의 링크
- [ ] 인터넷을 끊었을 때 광고 자리가 남지 않는지
- [ ] 스토어에 올릴 안드로이드 파일의 권한 목록에 광고 ID 권한이 없는지
- [ ] 지도 앱에서 열기

## Google Play

1. 개발자 계정을 만든다. 등록비는 25달러이고 한 번만 낸다. 본인 이름의 신분증과 카드를 요구할 수 있고, 개인 계정은 안드로이드 기기를 가지고 있는지도 확인한다([계정 만들기](https://support.google.com/googleplay/android-developer/answer/6112435)).
2. 판매자인지 신고한다. 모든 계정이 2027년 2월 1일까지 신고해야 한다. 유럽 경제 지역과 영국에 배포하지 않으면 판매자가 아니라고 신고할 수 있다. 배포한다면 광고 수익도 판매자로 볼 근거가 된다. 판단은 개발자가 직접 해야 한다([판매자 상태 선언](https://support.google.com/googleplay/android-developer/answer/17594752)).
3. 개인 계정은 비공개 테스트를 먼저 해야 한다. 테스터 12명 이상이 14일 동안 계속 참여해야 정식 출시를 신청할 수 있다. 중간에 나갔다가 다시 들어온 사람은 14일을 처음부터 다시 계산한다. 시간이 가장 오래 걸리므로 계정을 만들면 바로 테스터를 모은다([테스트 요건](https://support.google.com/googleplay/android-developer/answer/14151465)).
4. 스토어 등록정보를 입력한다. 간단한 설명과 자세한 설명, 아이콘(512×512), 그래픽 이미지(1024×500), 휴대전화 스크린샷 2~8장이 필요하다([이미지 규격](https://support.google.com/googleplay/android-developer/answer/9866151)).
5. 데이터 보안 양식과 콘텐츠 등급 설문을 작성하고 광고가 있다고 표시한다. 데이터 보안 양식에는 광고 SDK가 수집하는 정보를 적는다([데이터 보안](https://support.google.com/googleplay/android-developer/answer/10787469), [광고 SDK가 수집하는 정보](https://developers.google.com/admob/android/privacy/play-data-disclosure)).
6. 대상 연령은 13세 이상으로 한다. 13세 미만을 넣으면 가족 정책을 따라야 하고 쓸 수 있는 광고 SDK도 제한된다([대상 연령](https://support.google.com/googleplay/android-developer/answer/9867159)).

개인 계정은 법적 이름, 국가, 개발자 이메일이 Play에 공개된다. Play에서 수익을 내면 주소도 공개된다. 광고만 있는 앱도 여기에 해당하는지는 문서에 나오지 않으므로 등록할 때 확인한다([공개되는 정보](https://support.google.com/googleplay/android-developer/answer/13628312)).

## App Store

1. Apple Developer Program에 가입한다. 회비는 1년에 99달러다. 개인으로 가입하면 법적 이름이 판매자 이름으로 표시된다([가입](https://developer.apple.com/programs/enroll/)).
2. 거래자인지 신고한다. EU에 출시하지 않아도 신고해야 한다. 거래자로 신고하면 주소, 전화번호, 이메일이 앱 페이지에 공개된다([거래자 신고](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)).
3. 스크린샷을 준비한다. 다이내믹 아일랜드가 있는 아이폰에서 찍은 것이 한 장 이상 필요하다. 아이패드를 지원하면 13형 아이패드에서 찍은 것도 한 장 이상 있어야 한다([스크린샷 규격](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)).
4. 앱 아이콘은 따로 올리지 않는다. 빌드에 넣은 아이콘이 App Store에도 표시된다. 출시한 뒤에 아이콘을 바꾸려면 새 버전을 올려야 한다([앱 아이콘](https://developer.apple.com/help/app-store-connect/manage-app-information/add-an-app-icon/)).
5. 앱 개인정보 항목에 광고 SDK가 수집하는 정보를 적고([광고 SDK가 수집하는 정보](https://developers.google.com/admob/ios/privacy/data-disclosure)), 연령 등급 질문에는 광고가 있다고 답한다.
6. 심사 메모에 로그인 없이 모든 기능을 쓸 수 있다는 것과 광고의 위치, 신고 방법을 적는다.
7. 출시할 나라를 고른다. 중국 본토에 출시하려면 ICP 신고 번호가 필요하고, 책 내용이 든 앱은 출판 허가도 받아야 한다([앱 정보](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/)). 처음에는 중국 본토도 빼고 출시한다.

## 스토어 밖에서 배포할 때

Google은 신원을 확인하지 않은 개발자의 앱을 안드로이드 기기에 설치하기 어렵게 하고 있다. 2026년 9월 30일에 브라질, 인도네시아, 싱가포르, 태국에서 시작했고 2027년에 다른 나라로 확대한다. GitHub에서 APK를 배포하려면 [개발자 확인 안내](https://developer.android.com/developer-verification)에서 최신 규칙을 확인한다. 취미로 만든 앱이라면 신분증과 등록비 없이 기기 50대까지 배포할 수 있는 계정도 있다.
