#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
tools/preview_template.html + 앱의 데이터, 화면 문구, 삽화 → preview/steam-atlas-preview.html

Flutter를 설치하지 않고도 화면과 데이터를 브라우저에서 확인할 수 있는 단일 HTML 파일을 만든다.
데이터나 화면 문구, 삽화를 바꾸면 이것도 다시 돌릴 것.
"""
import json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ILLUS = os.path.join(ROOT, "assets", "illustrations")
OUT = os.path.join(ROOT, "preview", "steam-atlas-preview.html")


def read(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as f:
        return f.read()


def messages():
    """lib/l10n/strings.dart 의 Msg 를 {이름: [한국어, 영어]} 로 읽는다."""
    body = re.search(r"^enum Msg \{(.*?)^\s*const Msg\(", read("lib", "l10n", "strings.dart"), re.S | re.M).group(1)
    text = r"'((?:[^'\\]|\\.)*)'"
    pairs = re.findall(rf"^  (\w+)\(\s*{text},\s*{text},?\s*\)[,;]", body, re.M)
    names = re.findall(r"^  (\w+)\(", body, re.M)
    if [p[0] for p in pairs] != names:
        raise SystemExit(f"읽지 못한 문구: {sorted(set(names) - {p[0] for p in pairs})}")
    return {name: [s.replace("\\'", "'") for s in both] for name, *both in pairs}


def illustrations():
    """목록 실루엣과 항목 화면의 그림만 담는다. 줄인 크기(.m)는 앱에서만 쓴다."""
    index = json.loads(read("assets", "illustrations", "index.json"))
    sets = {l["id"]: [{"variant": v["variant"], "phase": v["phase"], **v["caption"]} for v in l["variants"]]
            for l in index["locomotives"]}
    svg = {}
    for loco, variants in sets.items():
        for v in variants:
            for name in (f"{loco}.shaded{v['variant']}.svg", f"{loco}.silhouette{v['variant']}.s.svg"):
                svg[name] = read("assets", "illustrations", name)
    provisional = [l["id"] for l in index["locomotives"] if l.get("status") == "provisional"]
    return {"phases": index["phases"], "fallback": index["fallback"], "defaultPhase": index["defaultPhase"],
            "provisional": provisional, "sets": sets, "svg": svg}


def main():
    locos = json.loads(read("assets", "data", "locomotives.json"))
    world = json.loads(read("assets", "map", "world_110m.json"))
    data = {
        "__LOCO_DATA__": locos,
        "__COUNTRY_DATA__": json.loads(read("assets", "data", "countries.json"))["countries"],
        "__WORLD_DATA__": [ring for c in world["countries"] for ring in c["rings"]],
        "__ILLUS_DATA__": illustrations(),
        "__MSG_DATA__": messages(),
        "__VERSION__": re.search(r"^version: ([\d.]+)", read("pubspec.yaml"), re.M).group(1),
    }
    # </script> 가 글 속에 있어도 문서가 끊기지 않게 한다
    parts = {mark: json.dumps(value, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
             for mark, value in data.items()}
    # 이 파일만 따로 옮겨도 지도의 고지가 따라간다
    parts["__MAP_NOTICE__"] = read("assets", "map", "world-atlas-ISC.txt").strip()
    html = read("tools", "preview_template.html")
    for mark, value in parts.items():
        if html.count(mark) != 1:
            raise SystemExit(f"preview_template.html 에 {mark} 가 하나여야 한다")
        html = html.replace(mark, value)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(html)
    print(f"{OUT} 생성 완료 ({os.path.getsize(OUT) / 1024:.0f} KB, 기관차 {len(locos['locomotives'])}량, "
          f"삽화 {len(data['__ILLUS_DATA__']['sets'])}량, 문구 {len(data['__MSG_DATA__'])}개)")


if __name__ == "__main__":
    main()
