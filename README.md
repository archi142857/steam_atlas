# Steam Atlas

세계 여러 나라의 증기기관차를 모은 백과사전 앱입니다. 1804년 웨일스에서 열차를 끈 페니다렌 기관차부터 2008년에 새로 만든 토네이도까지 16개국 76량을 다룹니다.

기관차마다 역사와 제원, 지금 있는 곳을 정리했고 문장과 수치에는 출처 번호를 달았습니다. 데이터가 앱에 들어 있어 인터넷 없이도 볼 수 있습니다.

| 사전 | 상세 화면 | 지도 |
| --- | --- | --- |
| ![기관차 목록에서 모가형을 찾은 사전 화면](docs/images/dictionary.png) | ![모가형의 삽화와 설명이 나오는 상세 화면](docs/images/detail.png) | ![기관차가 있는 곳을 숫자로 묶어 보여 주는 지도 화면](docs/images/map.png) |

## 기능

- 이름, 별명, 형식, 차량 번호, 차륜 배치, 설계자, 제작사, 보존 상태로 검색. `ㅁㄹㄷ`처럼 초성만 입력해도 맬러드가 나옵니다.
- 가나다순으로 보거나 나라, 시대, 차륜 배치, 보존 상태별로 묶어 보기
- 나라, 시대, 보존 상태, 도색, 생김새 필터. 고른 조건은 연표와 지도에도 적용됩니다.
- 지금 있는 곳을 지도에서 확인하고 지도 앱으로 열기
- 두 량의 제원을 나란히 비교
- 다시 볼 기관차 저장
- 한국어와 영어 화면

사진은 아직 없습니다. 대신 한국 기관차 6량은 삽화로, 나머지 70량은 차륜 배치와 도색, 굴뚝과 운전실 모양에 맞춰 그린 옆모습으로 보여 줍니다. 삽화는 조립 당시, 운행 당시, 보존 모습으로 나뉘며 설정에서 고를 수 있습니다.

## 설치하지 않고 보기

[미리보기 파일](preview/steam-atlas-preview.html)을 내려받아 브라우저로 열면 앱과 같은 화면에서 검색하고 비교해 볼 수 있습니다. 6MB 정도의 HTML 파일 하나이고 인터넷에 연결하지 않아도 열립니다. 온라인 지도와 광고는 앱에만 있습니다. GitHub에서 바로 열면 화면이 나오지 않습니다.

## 실행하기

아직 앱 스토어에 올리지 않아 직접 빌드해야 합니다. [Flutter](https://flutter.dev) 3.47 이상을 설치하고 아래 명령을 차례로 실행합니다.

```bash
git clone https://github.com/Archi142857/steam_atlas.git
cd steam_atlas
flutter run
```

크롬에서 보려면 마지막 명령 대신 아래 두 명령을 실행합니다. 웹 폴더는 저장소에 없어서 첫 번째 명령으로 만듭니다. 이 명령은 처음 한 번만 실행하면 됩니다.

```bash
flutter create . --empty --platforms web --project-name steam_atlas
flutter run -d chrome
```

Flutter 3.47.9에서 웹, 안드로이드, iOS 빌드를 확인했습니다. 안드로이드는 에뮬레이터에서, iOS는 시뮬레이터에서 실행해 봤습니다. 둘 다 실제 기기에서는 아직 실행해 보지 못했습니다. 안드로이드로 처음 빌드할 때는 NDK와 CMake를 1GB 가까이 내려받으므로 시간이 걸립니다.

상세 화면과 비교 화면에는 광고가 하나씩 있습니다. 저장소에는 Google의 테스트 광고 ID만 들어 있어서 직접 빌드한 앱에는 테스트 광고가 나옵니다. 크롬과 안드로이드 9 이하에서는 광고가 나오지 않습니다. 광고를 표시할 때 Google이 수집하는 정보는 [개인정보 처리방침](https://archi142857.github.io/steam_atlas/privacy/)에 적었습니다.

## 데이터

| 항목 | 내용 |
| --- | --- |
| 기관차 | 16개국 76량 |
| 나라별 | 영국 10, 미국 10, 독일 8, 일본 8, 한국 6, 중국 5, 프랑스 5, 인도 4, 남아프리카 4, 러시아와 소련 4, 호주 3, 폴란드 3, 캐나다 2, 스위스 2, 아르헨티나 1, 이탈리아 1 |
| 제작 연도 | 1804~2008년 |
| 출처 | 718건, 13개 언어 |
| 더 읽을거리 | 169건 |

출처와 더 읽을거리는 기관차별 건수를 더한 값이라 같은 자료가 겹치기도 합니다.

한국 기관차는 모가형, 터우1형, 파시5형, 혀기8형, 미카3형 129호와 161호입니다.

확인하지 못한 값은 추정해서 채우지 않고 비워 둡니다. 76량 중 75량은 값을 출처와 대조해 확정했습니다. 인도 WP형은 대표 도색을 정할 자료를 찾지 못해 아직 확인 중이고 앱에도 그렇게 적혀 있습니다.

운행 여부와 전시 장소는 바뀔 수 있으니 찾아가기 전에 보존 기관의 안내를 확인하시기 바랍니다.

## 버전

버전별 변경 사항은 [CHANGELOG.md](CHANGELOG.md)에 있습니다. 1.0 전에는 화면과 데이터 구조가 예고 없이 바뀔 수 있습니다.

## 개발 문서

- [docs/development.md](docs/development.md): 코드 구조, 지도와 도식의 규칙, 테스트
- [docs/data.md](docs/data.md): 데이터 구조와 빌드, 기관차를 추가하는 방법
- [RELEASE.md](RELEASE.md): 스토어 출시 준비

## 라이선스

- 코드와 빌드 설정(`lib/`, `test/`, `android/`, `ios/`, `.github/`, `tools/*.py`, `tools/*.dart`, `tools/*.sh`, HTML 뼈대): [MIT](LICENSE)
- 기관차 데이터, 설명 글, 참고문헌 정리(`assets/data/*.json`, `tools/manuscript/entries.json`, `tools/`의 `build_seed.py`, `verified.py`, `references.py`에 적힌 글): [CC BY-SA 4.0](LICENSE-DATA)
- 기관차 삽화(`assets/illustrations/`)와 그 삽화로 만든 앱 아이콘, 시작 화면 그림: 저작권자의 허락 없이 쓸 수 없습니다. 미리보기와 스크린샷에 들어 있는 삽화도 마찬가지입니다. 쓰고 싶으면 [이슈](https://github.com/Archi142857/steam_atlas/issues)로 문의해 주세요.
- 지도와 글꼴처럼 다른 곳에서 가져온 자료: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)

© 2026 이영표 (LEE YOUNGPYO, [@Archi142857](https://github.com/Archi142857))

## English

Steam Atlas is an offline pocket encyclopedia of steam locomotives, built with Flutter. It covers 76 locomotives from 16 countries, from the 1804 Penydarren locomotive to Tornado, completed in 2008. Each entry gives the locomotive's history, specifications and current location, with numbered sources. The app and its entries are available in both Korean and English. The Android and iOS apps show one ad in each entry and one on the Compare screen. The [privacy policy](https://archi142857.github.io/steam_atlas/en/privacy/) explains what information Google collects when it shows these ads. The code is under the MIT License and the data is under CC BY-SA 4.0. Neither license covers the locomotive illustrations or the app icon and launch screen images made from them. All rights are reserved, and you need permission to use them. To ask, please open an [issue](https://github.com/Archi142857/steam_atlas/issues).
