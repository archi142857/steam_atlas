#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Google Fonts 의 원본 글꼴 두 벌 → assets/fonts/ (글자와 굵기를 줄인 가변 글꼴)

원본(둘 다 SIL Open Font License 1.1):
  https://github.com/google/fonts/tree/main/ofl/hahmlet      Hahmlet[wght].ttf
  https://github.com/google/fonts/tree/main/ofl/notosanskr   NotoSansKR[wght].ttf

쓰는 법:
  python -I -X utf8 tools/build_fonts.py <Hahmlet[wght].ttf> <NotoSansKR[wght].ttf>

- 굵기는 400–700 만 남긴다(화면에서 쓰는 범위).
- 원본에 있는 한글, 라틴, 키릴, 가나, 기호는 모두 남기고 한자는 앱 데이터에 나오는 것만 남긴다.
  그래서 원고에 한글이나 영어가 늘어도 다시 만들 필요가 없다. 새 한자가 들어오면 다시 돌린다
  (test/fonts_test.dart 가 빠진 글자를 알려 준다).
- Hahmlet 원본에는 한글이 2,788자뿐이고 한자와 가나가 없다. 없는 글자는 Noto Sans KR 로,
  거기에도 없는 글자(중국 간체, 폴란드어 부호 따위)는 기기 글꼴로 그린다. 데이터에 나오는데
  원본에 없는 글자는 만들 때 알려 준다.
- 필요한 것: fontTools (pip install fonttools)
"""
import json
import os
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "fonts")
TEXT_SOURCES = (
    "assets/data/locomotives.json",
    "assets/data/countries.json",
    "assets/illustrations/index.json",
)

# 데이터에 없어도 남길 범위
RANGES = (
    (0x0020, 0x024F),  # 라틴
    (0x02B0, 0x036F),  # 덧붙는 부호
    (0x0370, 0x052F),  # 그리스, 키릴
    (0x1E00, 0x1EFF),  # 라틴 추가
    (0x2000, 0x22FF),  # 문장 부호, 위첨자, 통화, 글자꼴 기호, 화살표, 수학
    (0x2460, 0x24FF),  # 원 숫자
    (0x25A0, 0x26FF),  # 도형
    (0x3000, 0x30FF),  # 한중일 부호, 가나
    (0x3130, 0x318F),  # 한글 호환 자모(색인)
    (0xAC00, 0xD7A3),  # 한글 음절 전부
    (0xFF00, 0xFFEF),  # 전각
)

FEATURES = ["calt", "case", "ccmp", "kern", "liga", "lnum", "locl", "mark", "mkmk", "pnum", "tnum"]


def data_chars():
    """앱 데이터의 모든 글자."""
    chars = set()

    def walk(o):
        if isinstance(o, str):
            chars.update(map(ord, o))
        elif isinstance(o, dict):
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)

    for rel in TEXT_SOURCES:
        with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
            walk(json.load(f))
    return chars


def build(src, name):
    font = TTFont(src)
    opt = subset.Options()
    opt.layout_features = FEATURES
    opt.name_IDs = ["*"]
    opt.name_languages = ["*"]
    opt.notdef_outline = True
    opt.hinting = False
    opt.drop_tables += ["DSIG", "VORG", "VVAR", "vhea", "vmtx"]  # 세로쓰기는 안 쓴다
    unicodes = data_chars()
    for a, b in RANGES:
        unicodes.update(range(a, b + 1))
    missing = sorted(c for c in data_chars() - set(font.getBestCmap()) if c > 0x20)
    s = subset.Subsetter(opt)
    s.populate(unicodes=unicodes)
    s.subset(font)
    font = instancer.instantiateVariableFont(font, {"wght": (400, 400, 700)})
    path = os.path.join(OUT, name)
    font.save(path)
    print(f"{name}: 글리프 {len(font.getGlyphOrder())}개, {os.path.getsize(path) / 1e6:.2f} MB")
    print(f"  원본에 없는 글자 {len(missing)}자: {''.join(map(chr, missing))}")


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    os.makedirs(OUT, exist_ok=True)
    build(sys.argv[1], "Hahmlet.ttf")
    build(sys.argv[2], "NotoSansKR.ttf")


if __name__ == "__main__":
    main()
