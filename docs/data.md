# 데이터 문서

기관차 데이터의 구조와, 값을 고치거나 기관차를 추가하는 방법을 적는다. 데이터의 라이선스는 CC BY-SA 4.0이다([LICENSE-DATA](../LICENSE-DATA)).

## 파일

| 파일 | 내용 |
| --- | --- |
| `assets/data/locomotives.json` | 기관차 76량, 시대 6개, 도색 43종, 생김새 10종, 여러 나라를 함께 다룬 책 5권 |
| `assets/data/countries.json` | 16개국의 이름과 설명, 나라별 참고문헌 44건 |
| `tools/build_seed.py` | 위 두 파일을 만드는 스크립트. 기관차 초안과 도색, 생김새, 나라 목록이 들어 있다. |
| `tools/verified.py` | 출처를 대조해 정한 값과 이유 |
| `tools/manuscript/entries.json` | 기관차마다 한국어와 영어로 쓴 원고. 시대, 나라, 생김새 설명과 참고문헌도 들어 있다. |
| `tools/references.py` | 참고문헌의 서지를 어디서 확인했는지 적은 목록 |
| `tools/check_facts.py` | 바로잡은 값이 다시 바뀌지 않았는지, 앱에 나오는 글에 금지한 부호가 없는지 확인하는 스크립트 |

`assets/data/`의 JSON은 스크립트로 만드는 파일이므로 직접 고치지 않는다.

## 빌드

```bash
python3 tools/build_seed.py
python3 tools/check_facts.py
python3 tools/build_preview.py
```

윈도우에서는 `python3` 대신 `python`을 쓴다. `build_seed.py`는 규칙에 어긋나는 값이 있으면 어느 기관차의 어느 칸인지 출력하고 멈춘다.

## 기관차 항목의 구조

맬러드 항목을 줄인 예다. `…`는 생략한 부분이다.

```json
{
  "id": "gb-lner-a4-mallard",
  "nameKo": "맬러드", "nameEn": "Mallard",
  "nicknameKo": null, "nicknameEn": null,
  "classDesignation": "LNER A4형", "classDesignationEn": "LNER Class A4",
  "roadNumber": "4468",
  "countryCode": "GB",
  "era": "golden",
  "operators": ["LNER", "British Railways"],
  "builders": ["Doncaster Works"],
  "designer": "Nigel Gresley",
  "builtFrom": 1938, "builtTo": 1938,
  "quantityBuilt": 35, "quantityNote": null,
  "withdrawnYear": 1963,
  "wheel": { "whyte": "4-6-2", "uic": "2'C1' h3", "typeName": "Pacific" },
  "gaugeMm": 1435,
  "tenderAxles": 4,
  "livery": "lner-garter-blue",
  "shape": "streamlined",
  "serviceType": "express",
  "status": "static",
  "survivors": 6,
  "specs": {
    "lengthMm": 21650,
    "weightT": 104.6, "weightBasis": "loco",
    "driverDiameterMm": 2032,
    "boilerPressureBar": 17.2,
    "cylinders": 3,
    "tractiveEffortKn": 157.7,
    "powerKw": null,
    "topSpeedKmh": null,
    "recordSpeedKmh": 201.2,
    "leadingWheelDiameterMm": 965,
    "trailingWheelDiameterMm": 1118,
    "cylinderSize": "470 × 660",
    "wheelbaseMm": null,
    "waterL": 22730
  },
  "specsBasis": { "ko": "4468호 맬러드, A4형 표준 치수", "en": "…" },
  "specNotes": {
    "recordSpeedKmh": { "orig": "125 mph", "noteKo": "1938년 7월 3일 스토크 뱅크. …", "noteEn": "…", "src": [7, 2] }
  },
  "location": {
    "nameKo": "국립철도박물관, 요크", "nameEn": "National Railway Museum, York",
    "noteKo": "정태 전시", "noteEn": "Static display",
    "lat": 53.9606, "lon": -1.0965,
    "query": "National Railway Museum York",
    "src": [9, 8, 10]
  },
  "iconic": true,
  "gloss": { "ko": "1938년 증기기관차 속도 세계 기록을 세운 영국의 유선형 급행 기관차.", "en": "…", "src": [1, 2] },
  "body": [{ "ko": "…", "en": "…", "src": [1, 3] }],
  "history": [{ "date": "1938-03-03", "approx": false, "ko": "동커스터 공장에서 4468호로 완성", "en": "…", "src": [3, 8] }],
  "tags": ["속도기록", "유선형"], "tagsEn": ["Speed record", "Streamlined"],
  "sources": [{ "n": 1, "kind": "museum", "tier": "primary", "lang": "en", "ko": "…", "en": "…", "url": "…" }],
  "furtherReading": [{ "kind": "book", "author": "…", "title": "…", "publisher": "…", "year": 1973, "lang": "en", "isbn": null, "url": null, "noteKo": "…", "noteEn": "…", "via": "…" }],
  "verified": true
}
```

- 확인하지 못한 값은 `null`로 둔다. 0이나 추정한 값을 넣지 않는다.
- `classDesignation`과 `classDesignationEn`은 한국어와 영어로 적은 형식 기호다. 로켓호처럼 형식이 없는 기관차는 둘 다 `null`이다.
- `src`는 같은 항목의 `sources`에 있는 번호(`n`)다. 번호는 화면에 나오는 순서(뜻풀이, 본문, 제원, 연혁, 지금 있는 곳)대로 1부터 매긴다.
- 앱에 나오는 글에는 가운뎃점, 줄표, 분수 빗금(U+2044)을 쓰지 않는다. 쓰면 `check_facts.py`가 실패한다. 기간과 구간은 한국어에서 `~`로, 영어에서 `-`로 잇고, 분수는 `9/16`처럼 적는다.
- 제원은 미터법으로 적는다. 자료에 다른 단위로 적혀 있으면 그 값을 `specNotes`의 `orig`에 남긴다.
- `topSpeedKmh`는 설계나 규정에서 정한 최고속도이고, `recordSpeedKmh`는 시험이나 운행에서 나온 기록이다.
- `weightBasis`는 중량의 기준이다. `loco`는 기관차만 잰 값이고 `locoAndTender`는 탄수차를 포함한 값이다.
- `quantityNote`는 자료마다 수량이 달라 숫자 하나로 적을 수 없을 때 쓴다. `4,700량 이상` 같은 문구를 한국어와 영어로 적는다.
- `location.query`는 지도 앱에 넘기는 시설 이름이다. 특정 시설이 아니면 비워 둔다.
- `iconic`은 대표 기관차 35량을 표시한다.
- `verified`는 값을 확정했는지 나타낸다. 지금 `false`인 것은 인도 WP형 하나다. 이유는 `tools/verified.py`의 `_whyVerified`에 있다.

용도와 보존 상태에는 다음 값만 쓴다.

| 칸 | 값 |
| --- | --- |
| `serviceType` | `express`(급행 여객), `passenger`(여객), `mixed`(객화 겸용), `freight`(화물), `tank`(탱크식), `articulated`(관절식), `narrow`(협궤), `rack`(치차식) |
| `status` | `operational`(운행), `operable`(동태 보존), `static`(정태 보존), `restoration`(복원 중), `scrapped`(해체), `replica`(복제품) |

시대(`era`)는 빌드할 때 제작을 시작한 해로 계산한다. 초안에 적은 시대는 참고용이고, 계산한 값과 다르면 바뀐다.

## 값이 정해지는 순서

1. `tools/build_seed.py`의 `LOCOS`에 있는 초안에서 시작한다.
2. `tools/verified.py`의 값으로 초안을 덮어쓴다. `VERIFIED`, `RECHECK`, `RESEARCH` 순서로 적용한다.
3. 원고(`tools/manuscript/entries.json`)의 내용을 합친다. 이름, 별명, 형식 기호, 뜻풀이, 본문, 연혁, 제원 주석, 지금 있는 곳, 출처, 참고문헌은 원고에서 가져온다.

제작 연도, 수량, 보존 상태, 차륜 배치, 궤간, 주요 제원은 `verified.py`와 원고에 모두 들어 있다. 둘이 다르면 빌드가 멈추고 어느 칸이 다른지 알려 준다.

## 값 고치기

`tools/verified.py`에 값과 이유, 출처를 함께 적는다.

```python
"kr-moga": {
    "wheel.whyte": "2-6-0T", "serviceType": "tank", "tenderAxles": 0,
    "_why": "모가형은 탄수차가 없는 탱크식(2-6-0T)이다.",
    "_src": [KO + "모가형_증기_기관차", EN + "Sentetsu_Mogai-class"],
},
```

- 원고에도 있는 값이면 원고의 값과 같아야 빌드된다.
- 확인할 수 없는 값은 `None`으로 비운다.
- 자료가 서로 다르거나 근거를 찾지 못해 정할 수 없으면 `"_verified": False`를 넣는다.
- 자료의 단위를 확인한다. 영국 자료의 톤은 대개 롱톤(1.016 t)이고, 견인력은 lbf로 적힌 것이 많다.
- 중량에는 기준(`specs.weightBasis`)을 함께 적는다.

원고(`tools/manuscript/entries.json`)는 직접 고치지 않고, 새 원고가 나오면 파일을 통째로 바꾼다. 바꾸는 순서는 [tools/manuscript/README.md](../tools/manuscript/README.md)에 있다. 앱 글꼴에 없는 한자가 새로 들어오면 `flutter test`가 실패한다. 이때 할 일은 [개발 문서](development.md#글꼴과-색)에 있다.

## 기관차 추가하기

`LOCOS`에 초안을 넣는다. 원고에도 같은 `id`의 항목이 있어야 하고, 한쪽에만 있으면 빌드가 멈춘다. 다음은 C62형 초안을 줄인 예다.

```python
loco("jp-c62", "C62형", "JNR Class C62",
     "JNR C62", "JP", "twilight", "4-6-4",
     no="C62 2", built=1948, builtTo=1949, qty=49, gauge=1067, service="express",
     weight=145.2, driver=1750, pressure=15.0, cyl=2,
     status="static", survivors=3, iconic=True,
     tender=4, livery="jnr-black", shape="classic", **KYOTO),
```

빌드할 때 스크립트가 다음을 검사한다.

- 시대, 나라, 용도, 보존 상태, 궤간, 도색, 생김새가 정해 둔 값인가
- 제작 연도와 퇴역 연도의 앞뒤가 맞는가
- 해체한 기관차에 보존 장소나 현존 수량이 적혀 있지 않은가
- 좌표, 동륜 지름, 속도, 탄수차의 차축 수가 있을 수 있는 범위인가
- 값이 있는 제원마다 출처가 있는가
- 형식 기호에 한국어와 영어가 모두 있는가
- 탱크식 기관차에 탄수차가 붙어 있지 않은가
- 어느 기관차도 쓰지 않는 도색이나 생김새가 남아 있지 않은가
- 출처 번호가 화면에 나오는 순서대로 이어지는가

## 도색 추가하기

`tools/build_seed.py`의 `LIVERIES`에 `id`, 한국어 이름, 영어 이름, 기준색을 한 줄로 적는다. 나머지 색은 빌드할 때 기준색으로 계산한다.

```python
("nswgr-green", "NSWGR 그린", "NSWGR Green", "#1F5540"),
```

- 한 형식의 도색이 시기마다 달랐더라도 대표 도색 하나만 고른다. 대표 도색을 정할 자료가 없으면 `livery`를 비우고 그 기관차의 `id`를 `tools/build_seed.py`의 `NO_LIVERY`와 `test/dataset_test.dart`의 도색 테스트에 추가한다.
- 보일러, 운전실과 탄수차, 굴뚝, 바퀴 중 한 부분만 색이 다르면 `LIVERY_ACCENTS`에 보조색을 적는다. 지금은 9종에 보조색이 있다. 띠나 선처럼 도식으로 나타낼 수 없는 무늬는 넣지 않는다.
- 필터에 나오는 색 계열(검정, 회색, 녹색, 파랑, 빨강, 노랑)도 기준색으로 계산한다.
- JSON에 있는 `bodyDark`, `lineDark`, `edgeDark`는 지금 화면에서 쓰지 않는다.

## 나라 추가하기

1. `tools/build_seed.py`의 `COUNTRIES`에 나라를 넣는다.
2. 원고에 나라 설명과 참고문헌이 있는지 확인하고, `tools/references.py`의 `COUNTRY_REFS`에 그 문헌의 서지를 어디서 확인했는지 적는다.
3. `assets/flags/`에 국기 SVG를 넣는다. 방법은 [assets/flags/README.md](../assets/flags/README.md)에 있다. 국기가 없으면 `flutter test`가 실패한다.

## 참고문헌

앱에 나오는 서지와 메모는 모두 원고에서 가져온다. `tools/references.py`에는 서지를 어디서 확인했는지(`via`) 남긴다.

- 도서관 목록, 출판사, 학술 데이터베이스 등에서 서지를 확인한 문헌만 넣는다.
- 나라별 참고문헌이나 여러 나라를 함께 다룬 책을 원고에 추가하면 `tools/references.py`에도 `via`와 함께 적는다. 없으면 빌드가 멈춘다.
- 확인하지 못한 연도는 비워 둔다.
- `url`에는 도서관, 출판사, 학술 데이터베이스, 공식 기관의 주소만 넣는다. 위키백과 주소를 넣으면 테스트가 실패한다.
