# 자료조사 원고

`entries.json` 은 기관차 76량의 한영 원고다. 직접 고치지 않고, 새 판을 받으면 파일을 통째로 바꾼다.
어느 판인지는 파일 앞의 `generated` 에 적혀 있다.

항목에는 이름과 별명, 형식 기호(`classDesignation`), 표제란 값(`head`), 뜻풀이, 본문, 연혁, 제원, 지금 있는 곳, 출처, 더 읽을거리가 들어 있다.
글은 한국어와 영어가 짝을 이루고 문장마다 출처 번호가 붙는다. 제원에는 미터법 값, 출처에 적힌 원래 단위(`orig`), 주석(`note`)이 있다.
항목 앞에는 시대, 나라, 생김새 설명과 태그 대응표, 참고문헌(`references`, 종합과 나라별)이 있다.

근거 인용문과 정정안은 레포에 넣지 않는다.

## 앱에 들어가는 순서

`tools/build_seed.py` 가 `tools/manuscript.py` 로 이 파일을 읽는다.

1. 초안(`LOCOS`) 위에 출처 대조본(`tools/verified.py`)을 VERIFIED, RECHECK, RESEARCH 순서로 덧씌운다.
2. 그 값이 원고의 표제란, 궤간, 제원과 같은지 확인한다. 하나라도 다르면 빌드가 멈춘다.
3. 나머지(이름, 별명, 형식 기호, 설명 글, 제원 주석, 새 제원, 위치, 출처, 참고문헌)는 원고에서 그대로 가져온다.

형식 기호는 앱 데이터에서 `classDesignation`(한국어)과 `classDesignationEn`(영어)으로 나뉜다. 형식 기호가 없는 기관차는 둘 다 비어 있다.

참고문헌의 서지를 어디서 확인했는지(`via`)는 `tools/references.py` 에 적는다. 새로 들어온 종합 문헌이나 나라별 문헌이 거기에 없으면 빌드가 멈춘다.

원래 단위(`orig`)는 출처에 적힌 그대로라 설명이 섞여 있다. 화면에는 수치와 단위만 뽑아 쓴다.
뽑은 결과는 `python3 tools/manuscript.py` 로 볼 수 있다. 규칙으로 뽑히지 않는 것은 `ORIG_DISPLAY` 에 직접 적었다.

## 새 판으로 바꿀 때

1. `entries.json` 을 새 판으로 바꾼다.
2. `python3 tools/build_seed.py` 를 돌린다. 앱 값과 다른 칸이 목록으로 나온다.
3. 받아들일 값은 이유와 출처를 달아 `tools/verified.py` 의 `RESEARCH` 에 옮긴다. 받아들이지 않을 값은 원고에서 고친 새 판을 받는다.
4. `python3 tools/build_seed.py && python3 tools/check_facts.py && python3 tools/build_preview.py` 로 다시 만들고 검사한다.
