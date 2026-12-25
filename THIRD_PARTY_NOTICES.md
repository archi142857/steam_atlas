# 제3자 자료 고지 (Third-party notices)

이 저장소와 앱, 미리보기에 들어 있는 제3자 자료와 그 라이선스, 삽화를 그릴 때 참고한 자료를 적는다. 코드는 `LICENSE`(MIT), 기관차 데이터는 `LICENSE-DATA`(CC BY-SA 4.0)를 따른다. 기관차 삽화에는 어느 쪽도 적용되지 않는다. 삽화는 저작권자의 허락 없이 쓸 수 없다.
Dart 패키지(flutter_map, provider, flutter_svg, shared_preferences, url_launcher, android_intent_plus, latlong2 등)의 라이선스는
Flutter가 빌드할 때 모은다. 앱 설정의 '오픈소스 라이선스'(`showLicensePage`)에서 볼 수 있다.

## 국기 SVG: flag-icons (MIT)

`assets/flags/*.svg` 16개. https://github.com/lipis/flag-icons
저장소에만 있고 앱과 미리보기에는 넣지 않는다.

```
The MIT License (MIT)

Copyright (c) 2013 Panayiotis Lipiridis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
```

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

한국 기관차 삽화는 문헌에 적힌 제원을 바탕으로, 아래 사진과 도면에서 치수를 재고 모양과 칠을 살펴 옆모습을 새로 그린 것이다. 사진과 도면은 저장소와 앱에 넣지 않았다. 표의 라이선스는 삽화가 아니라 사진과 도면의 것이다.

| 삽화 | 참고한 사진과 도면 | 저작자와 라이선스 |
| --- | --- | --- |
| 모가형 | [Railway Master Mechanic, 1898년 3월호](https://archive.org/details/railwaymastermec21newy) 34~35쪽의 제원표와 제작 사진 | 퍼블릭 도메인 |
| 모가형 | [Mogai class locomotive blueprint.jpg](https://commons.wikimedia.org/wiki/File:Mogai_class_locomotive_blueprint.jpg) | 저작자 미상, CC BY-SA 4.0 |
| 모가형 | [(Locomotive on bridge over streetcar) (4096127652).jpg](https://commons.wikimedia.org/wiki/File:%28Locomotive_on_bridge_over_streetcar%29_%284096127652%29.jpg) | Cornell University Library, 알려진 저작권 제한 없음 |
| 터우1형 | [Sentetsu Tehoi.png](https://commons.wikimedia.org/wiki/File:Sentetsu_Tehoi.png) | 경부철도, 퍼블릭 도메인 |
| 파시5형 | [Spoorwegmuseum Zuid Korea 02.JPG](https://commons.wikimedia.org/wiki/File:Spoorwegmuseum_Zuid_Korea_02.JPG) | Smiley.toerist, CC BY-SA 4.0 |
| 파시5형 | [URM Steam locomotive No 23.JPG](https://commons.wikimedia.org/wiki/File:URM_Steam_locomotive_No_23.JPG) | Nils Öberg, CC BY-SA 3.0 |
| 파시5형 | [Pashiko.JPG](https://commons.wikimedia.org/wiki/File:Pashiko.JPG) | 저작자 미상, 퍼블릭 도메인 |
| 혀기8형 | [KNR-Hyeogi-8-28-20191021-130614.jpg](https://commons.wikimedia.org/wiki/File:KNR-Hyeogi-8-28-20191021-130614.jpg) | LERK, CC BY-SA 4.0 |
| 미카3형 | [250207 연천역 미카 3 161 1.jpg](https://commons.wikimedia.org/wiki/File:250207_%EC%97%B0%EC%B2%9C%EC%97%AD_%EB%AF%B8%EC%B9%B4_3_161_1.jpg) (실물이 아닌 모형) | Aspere, CC0 |
| 미카3형 | [Sentetsu mikasa97 (1939).png](https://commons.wikimedia.org/wiki/File:Sentetsu_mikasa97_%281939%29.png) | Kisha Seizo Kaisha, 퍼블릭 도메인 |
| 미카3형 | [Daejeon National Cemetery, Hoguk Railway Memorial Hall 01.jpg](https://commons.wikimedia.org/wiki/File:Daejeon_National_Cemetery,_Hoguk_Railway_Memorial_Hall_01.jpg), [02.jpg](https://commons.wikimedia.org/wiki/File:Daejeon_National_Cemetery,_Hoguk_Railway_Memorial_Hall_02.jpg), [05.jpg](https://commons.wikimedia.org/wiki/File:Daejeon_National_Cemetery,_Hoguk_Railway_Memorial_Hall_05.jpg) | Exj, CC BY-SA 4.0 |

미카3형 129호의 보존 모습을 그릴 때 본 사진은 파일 이름을 기록해 두지 않았다. 표의 세 장은 그림과 대조해 위키미디어 공용에서 찾은 것이다.

## 온라인 지도 타일 (선택 기능)

설정에서 온라인 지도를 켰을 때만 `tile.openstreetmap.org` 타일을 받는다. 지도 데이터 © OpenStreetMap 기여자, ODbL.
타일을 쓸 때는 OpenStreetMap의 [타일 사용 정책](https://operations.osmfoundation.org/policies/tiles/)을 따른다.

## 데이터 출처

기관차의 제원과 이력에 관한 사실은 위키백과(CC BY-SA 4.0), 각국 철도 박물관, 공식 문화유산 기록, 서적을 참고했다.
항목별 웹 출처와 더 읽을거리는 `assets/data/locomotives.json`의 `sources`와 `furtherReading`에, 나라별 참고문헌은 `assets/data/countries.json`의 `references`에, 대조한 근거는 `tools/verified.py`에 있다.
