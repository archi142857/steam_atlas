# 국기

[flag-icons](https://github.com/lipis/flag-icons)의 4x3 SVG다. 라이선스는 MIT이고 전문은 같은 폴더의 `LICENSE`에 있다. 지금은 테스트에서만 쓰고 앱과 미리보기에는 넣지 않는다.

파일 이름은 ISO 3166-1 alpha-2 코드를 소문자로 적은 것이다(`kr.svg`, `gb.svg`). `countries.json`의 `code`를 소문자로 바꾸면 파일 이름이 된다.

## 나라를 추가할 때

```bash
npm install flag-icons
cp node_modules/flag-icons/flags/4x3/<code>.svg assets/flags/
```

## 러시아와 소련

`RU`는 러시아와 소련을 함께 묶은 항목이라 지금의 러시아 국기를 쓴다. 두 시기를 나눠 표시하려면 나라 코드를 나눠야 한다.
