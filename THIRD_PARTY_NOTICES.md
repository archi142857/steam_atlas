# 제3자 자료 고지 (Third-party notices)

이 저장소와 앱, 미리보기에 들어 있는 제3자 자료와 그 라이선스, 삽화를 그릴 때 참고한 자료를 적는다. 코드는 `LICENSE`(MIT), 기관차 데이터는 `LICENSE-DATA`(CC BY-SA 4.0)를 따른다. 기관차 삽화와 그 삽화로 만든 앱 아이콘, 시작 화면 그림에는 어느 쪽도 적용되지 않는다. 이 그림들은 저작권자의 허락 없이 쓸 수 없다.
Dart 패키지(flutter_map, provider, flutter_svg, shared_preferences, url_launcher, android_intent_plus, latlong2, google_mobile_ads 등)의 라이선스는
Flutter가 빌드할 때 모은다. 앱 설정의 '오픈소스 라이선스'(`showLicensePage`)에서 볼 수 있다.

## 세계 지도 폴리곤: Natural Earth (퍼블릭 도메인), world-atlas (ISC)

`assets/map/world_110m.json`은 `world-atlas` npm 패키지의 TopoJSON에 있는 Natural Earth 1:110m 문화 벡터(국가 경계)를
`tools/build_worldmap.py`로 변환한 파일이다.

- Natural Earth: 퍼블릭 도메인. "Made with Natural Earth. Free vector and raster map data @ naturalearthdata.com."
- world-atlas: https://github.com/topojson/world-atlas

world-atlas의 라이선스 전문은 아래와 같다. 같은 글을 `assets/map/world-atlas-ISC.txt`와 앱 설정의 '오픈소스 라이선스'에서도 볼 수 있고, 미리보기 HTML에는 앞부분 주석에 들어 있다.

```
Copyright 2013-2019 Michael Bostock

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH
REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY
AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT,
INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM
LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR
OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR
PERFORMANCE OF THIS SOFTWARE.
```

## 글꼴: Hahmlet, Noto Sans KR (SIL Open Font License 1.1)

`assets/fonts/`에 있는 글꼴 두 가지다. 라이선스 전문은 같은 폴더의 `Hahmlet-OFL.txt`와 `NotoSansKR-OFL.txt`에 있고, 앱 설정의 '오픈소스 라이선스'에서도 볼 수 있다.

| 파일 | 저작권 표시 | 원본 |
| --- | --- | --- |
| `Hahmlet.ttf` | Copyright 2020 The Hahmlet Project Authors (https://github.com/hyper-type/hahmlet) | https://github.com/google/fonts/tree/main/ofl/hahmlet |
| `NotoSansKR.ttf` | Copyright 2014-2021 Adobe (http://www.adobe.com/), with Reserved Font Name 'Source' | https://github.com/google/fonts/tree/main/ofl/notosanskr |

둘 다 원본을 고친 글꼴이다. 굵기는 400~700만 남겼고 Noto Sans KR의 한자는 앱 데이터에 나오는 글자만 남겼다. 만드는 방법은 `tools/build_fonts.py`에 있다.

## 삽화의 참고 자료

한국 기관차 삽화는 문헌에 적힌 제원을 바탕으로, 아래 사진과 도면에서 치수를 재고 모양과 칠을 살펴 옆모습을 새로 그린 것이다. 사진과 도면은 저장소와 앱에 넣지 않았다. 표의 라이선스는 삽화가 아니라 사진과 도면의 것이다. '공개 라이선스 없음'이라고 적은 사진의 권리는 사이트 운영자나 사진을 제공한 사람에게 있다. 앱 아이콘과 시작 화면 그림은 모가형 삽화로 만들었으므로 참고 자료도 모가형과 같다.

| 삽화 | 참고한 사진과 도면 | 저작자와 라이선스 |
| --- | --- | --- |
| 모가형 | [Railway Master Mechanic, 1898년 3월호](https://archive.org/details/railwaymastermec21newy) 34~35쪽의 제원표와 완성 사진 | 퍼블릭 도메인 |
| 모가형 | [Mogai class locomotive blueprint.jpg](https://commons.wikimedia.org/wiki/File:Mogai_class_locomotive_blueprint.jpg) | 저작자 미상, CC BY-SA 4.0 |
| 모가형 | [(Locomotive on bridge over streetcar) (4096127652).jpg](https://commons.wikimedia.org/wiki/File:%28Locomotive_on_bridge_over_streetcar%29_%284096127652%29.jpg) | Cornell University Library, 알려진 저작권 제한 없음 |
| 모가형 | 『朝鮮鉄道史 第1巻』(조선총독부 철도국, 1929)의 [조선에서 처음 조립한 기관차 사진](https://dl.ndl.go.jp/pid/1234921/1/128)과 [104호 사진](https://dl.ndl.go.jp/pid/1234921/1/866) | 퍼블릭 도메인 |
| 터우1형 | [Railway Master Mechanic, 1906년 4월호](https://archive.org/details/railwaymastermec30newy) 112~113쪽의 제원표와 완성 사진 | 퍼블릭 도메인 |
| 터우1형 | 『朝鮮鉄道史 第1巻』(조선총독부 철도국, 1929)의 [603호 사진](https://dl.ndl.go.jp/pid/1234921/1/868) | 퍼블릭 도메인 |
| 터우1형 | [1953년 7월 23일 대전의 3호](https://donsdepot.irm.org/ktw13.jpg) | Don Ross (Don's Depot), 공개 라이선스 없음 |
| 파시5형 | [Spoorwegmuseum Zuid Korea 02.JPG](https://commons.wikimedia.org/wiki/File:Spoorwegmuseum_Zuid_Korea_02.JPG) | Smiley.toerist, CC BY-SA 4.0 |
| 파시5형 | [URM Steam locomotive No 23.JPG](https://commons.wikimedia.org/wiki/File:URM_Steam_locomotive_No_23.JPG) | Nils Öberg, CC BY-SA 3.0 |
| 파시5형 | [Pashiko.JPG](https://commons.wikimedia.org/wiki/File:Pashiko.JPG) | 저작자 미상, 퍼블릭 도메인 |
| 파시5형 | [Korean railway crane.JPG](https://commons.wikimedia.org/wiki/File:Korean_railway_crane.JPG) | Pluskwa, CC BY-SA 3.0 |
| 파시5형 | [Korea Railroad SL Pasi 5 23.jpg](https://commons.wikimedia.org/wiki/File:Korea_Railroad_SL_Pasi_5_23.jpg) | 조사부장, CC BY-SA 3.0 |
| 파시5형 | [Name boards of steam locomotives in Korean train museum.jpg](https://commons.wikimedia.org/wiki/File:Name_boards_of_steam_locomotives_in_Korean_train_museum.jpg) | Jjw, CC BY-SA 4.0 |
| 파시5형 | 『機械工学年鑑 昭和16年』(일본기계학회, 1941)의 [파시5형 사진](https://dl.ndl.go.jp/pid/1139246/1/182) | 퍼블릭 도메인 |
| 파시5형 | [1953년 5월 5일 수원의 2호](https://donsdepot.irm.org/kpc52.jpg), [1953년 9월 5일 용산의 12호](https://donsdepot.irm.org/kpc512.jpg), [1954년 3월 30일 용산의 23호](https://donsdepot.irm.org/kpc523.jpg) | Don Ross (Don's Depot), 공개 라이선스 없음 |
| 파시5형 | [1967년 12월 17일 수색의 23호](https://donsdepot.irm.org/dr1401/rg0115.jpg) | Robert Gaddie (Don's Depot), 공개 라이선스 없음 |
| 혀기8형 | [KNR-Hyeogi-8-28-20191021-130614.jpg](https://commons.wikimedia.org/wiki/File:KNR-Hyeogi-8-28-20191021-130614.jpg) | LERK, CC BY-SA 4.0 |
| 혀기8형 | [1953년 11월 15일 수원의 28호](https://donsdepot.irm.org/khk8-28.jpg) | Don Ross (Don's Depot), 공개 라이선스 없음 |
| 혀기8형 | [수원의 28호, 날짜 없음](https://donsdepot.irm.org/dr0601/jc3.jpg) | John Cummings Collection (Don's Depot), 공개 라이선스 없음 |
| 혀기8형 | [1968년 1월 21일 수원의 28호](https://donsdepot.irm.org/dr1401/rg0003.jpg), [1968년 9월 2일 수원의 28호](https://donsdepot.irm.org/dr1401/rg0013.jpg) | Robert Gaddie (Don's Depot), 공개 라이선스 없음 |
| 혀기8형 | [2012년 1월 19일 서울의 28호](https://donsdepot.irm.org/dr0500/jnm001.jpg) | John Nichols Middleton (Don's Depot), 공개 라이선스 없음 |
| 혀기8형 | [국립어린이과학관의 28호, 날짜 없음](https://www.kurogane-rail.jp/kurogane-doc/korea-sl/ekorea-sl.html) | Noz. S. Shiozaki (Kurogane no Michi), 공개 라이선스 없음 |
| 미카3형 | [Daejeon National Cemetery, Hoguk Railway Memorial Hall 02.jpg](https://commons.wikimedia.org/wiki/File:Daejeon_National_Cemetery,_Hoguk_Railway_Memorial_Hall_02.jpg), [04.jpg](https://commons.wikimedia.org/wiki/File:Daejeon_National_Cemetery,_Hoguk_Railway_Memorial_Hall_04.jpg), [05.jpg](https://commons.wikimedia.org/wiki/File:Daejeon_National_Cemetery,_Hoguk_Railway_Memorial_Hall_05.jpg) | Exj, CC BY-SA 4.0 |
| 미카3형 | [20250816 국립대전현충원 호국열차기념관.jpg](https://commons.wikimedia.org/wiki/File:20250816_%EA%B5%AD%EB%A6%BD%EB%8C%80%EC%A0%84%ED%98%84%EC%B6%A9%EC%9B%90_%ED%98%B8%EA%B5%AD%EC%97%B4%EC%B0%A8%EA%B8%B0%EB%85%90%EA%B4%80.jpg) | NZ 토끼들, CC BY-SA 4.0 |
| 미카3형 | [URM Steam locomotive No 161.JPG](https://commons.wikimedia.org/wiki/File:URM_Steam_locomotive_No_161.JPG) | Nils Öberg, CC BY-SA 3.0 |
| 미카3형 | [Korean steam locomotive no. 161.JPG](https://commons.wikimedia.org/wiki/File:Korean_steam_locomotive_no._161.JPG) | Pluskwa, CC BY-SA 3.0 |
| 미카3형 | [SEOUL RAILWAY MUSEUM SOUTH KOREA OCT 2012 (8214203812).jpg](https://commons.wikimedia.org/wiki/File:SEOUL_RAILWAY_MUSEUM_SOUTH_KOREA_OCT_2012_%288214203812%29.jpg) | calflier001, CC BY-SA 2.0 |
| 미카3형 | [Spoorwegmuseum Zuid Korea 11.JPG](https://commons.wikimedia.org/wiki/File:Spoorwegmuseum_Zuid_Korea_11.JPG) | Smiley.toerist, CC BY-SA 4.0 |
| 미카3형 | [Korean Railroad SL Mika 3 161.jpg](https://commons.wikimedia.org/wiki/File:Korean_Railroad_SL_Mika_3_161.jpg) | 조사부장, CC BY-SA 3.0 |
| 미카3형 | [Mika-style Steam Locomotive No. 304 side.jpg](https://commons.wikimedia.org/wiki/File:Mika-style_Steam_Locomotive_No._304_side.jpg) | Trainholic, CC BY-SA 4.0 |
| 미카3형 | [Sentetsu mikasa97 (1939).png](https://commons.wikimedia.org/wiki/File:Sentetsu_mikasa97_%281939%29.png) | Kisha Seizo Kaisha, 퍼블릭 도메인 |
| 미카3형 | [1982년 4월 부산과 경주의 161호](https://www.kurogane-rail.jp/kurogane-doc/korea-mikasa/ekorea-mikasa.html) | Noz. S. Shiozaki (Kurogane no Michi), 공개 라이선스 없음 |
| 미카3형 | [1987년 4월 대전의 129호](https://donsdepot.irm.org/dr0100/jg104.jpg), [1987년 5월 5일 의정부 부근의 129호](https://donsdepot.irm.org/dr0300/jg105.jpg) | James Gunning (Don's Depot), 공개 라이선스 없음 |
| 미카3형 | [129호, 날짜 없음](https://donsdepot.irm.org/dr1105/ty002.jpg) | Toshihide Yamada (Don's Depot), 공개 라이선스 없음 |

## 광고: Google 모바일 광고 SDK

안드로이드와 iOS 앱은 `google_mobile_ads` 패키지(Apache License 2.0)와 Google 모바일 광고 SDK로 광고를 보여 준다. 이 SDK는 오픈소스가 아니고 [AdMob 약관](https://developers.google.com/admob/terms)을 따른다. 안드로이드용 SDK와 이 SDK가 쓰는 Google Play 서비스 라이브러리에는 [Android Software Development Kit License](https://developer.android.com/studio/terms.html)가 적용된다. SDK와 라이브러리는 저장소에 넣지 않았고 빌드할 때 내려받는다.

## 안드로이드 라이브러리

안드로이드 앱에는 플러그인이 쓰는 라이브러리도 들어간다. AndroidX, Kotlin, Okio, Guava를 비롯한 대부분은 Apache License 2.0을 따르고 일부는 MIT나 BSD 라이선스를 따른다. 라이선스 전문은 `assets/licenses/android.json`에 있다. Google 라이브러리 안에 들어 있는 오픈소스의 고지도 이 파일에 함께 넣었다. 안드로이드 앱에서는 설정의 '오픈소스 라이선스'에서 볼 수 있다.

## iOS 라이브러리

iOS용 Google 모바일 광고 SDK 안에는 다른 라이브러리도 들어 있다. CCTZ, OpenSSL, TCMalloc은 Apache License 2.0을 따르고 NanoPB는 zlib 라이선스를 따른다. Open Measurement는 오픈소스가 아니고 Open Measurement License 1.0을 따른다. 이 라이선스는 광고가 의도한 대로 보였는지 확인하는 데에만 쓰도록 허락한다. 라이선스 전문은 `assets/licenses/ios.json`에 있다. iOS 앱에서는 설정의 '오픈소스 라이선스'에서 볼 수 있다.

## 온라인 지도 타일 (선택 기능)

설정에서 온라인 지도를 켰을 때만 `tile.openstreetmap.org` 타일을 받는다. 지도 데이터 © OpenStreetMap 기여자, ODbL.
타일을 쓸 때는 OpenStreetMap의 [타일 사용 정책](https://operations.osmfoundation.org/policies/tiles/)을 따른다.

## 데이터 출처

기관차의 제원과 이력에 관한 사실은 위키백과(CC BY-SA 4.0), 각국 철도 박물관, 공식 문화유산 기록, 서적을 참고했다.
항목별 웹 출처와 더 읽을거리는 `assets/data/locomotives.json`의 `sources`와 `furtherReading`에, 나라별 참고문헌은 `assets/data/countries.json`의 `references`에, 대조한 근거는 `tools/verified.py`에 있다.
