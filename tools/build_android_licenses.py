#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
안드로이드 앱에 들어간 라이브러리의 라이선스 → assets/licenses/android.json

Flutter 는 Dart 패키지의 라이선스만 모은다. AndroidX, Kotlin, 구글 광고 SDK 처럼 Gradle 이 받아 오는 것은 여기서 모아
설정의 '오픈소스 라이선스'에 같이 싣는다(lib/core/licenses.dart).

쓰는 법:
  flutter build appbundle --release
  python -I -X utf8 tools/build_android_licenses.py <app-release.aab> <Gradle 폴더>

- Gradle 폴더는 GRADLE_USER_HOME 이고, 따로 정하지 않았으면 홈 폴더의 .gradle 이다.
- 무엇이 들어갔는지는 AAB 에 적힌 목록에서, 라이선스 전문은 받아 둔 라이브러리 파일 안에서 읽는다.
  구글 라이브러리에는 그 안에 쓴 오픈소스의 고지가 따로 들어 있다(third_party_licenses). 그것도 모두 모은다.
- 안드로이드 쪽 패키지나 Flutter 를 올리면 다시 돌린다. 모르는 라이브러리나 Apache 2.0 이 아닌데 전문이 없는 것이 나오면
  멈추고 알려 준다.
"""
import json
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "licenses", "android.json")
LIBRARY_LIST = "BUNDLE-METADATA/com.android.tools.build.libraries/dependencies.pb"

# 라이선스 화면에 보일 이름. 앞에서부터 처음 맞는 것을 쓴다
NAMES = (
    ("androidx.datastore:datastore-preferences-external-protobuf", "Protocol Buffers"),
    ("androidx.", "AndroidX"),
    ("com.getkeepsafe.relinker:", "ReLinker"),
    ("com.google.code.findbugs:jsr305", "JSR 305"),
    ("com.google.errorprone:", "Error Prone"),
    ("com.google.guava:", "Guava"),
    ("com.google.j2objc:", "J2ObjC"),
    ("com.squareup.okio:", "Okio"),
    ("org.checkerframework:checker-qual", "Checker Framework qualifiers"),
    ("org.jetbrains:annotations", "JetBrains annotations"),
    ("org.jetbrains.kotlin:", "Kotlin"),
    ("org.jetbrains.kotlinx:kotlinx-coroutines", "Kotlin coroutines"),
    ("org.jetbrains.kotlinx:kotlinx-serialization", "kotlinx_serialization"),
    ("org.jspecify:", "JSpecify"),
)


def fields(buf):
    """protobuf 한 덩어리에서 길이가 붙은 칸만 (번호, 값)으로 꺼낸다."""

    def number():
        nonlocal at
        value = shift = 0
        while True:
            byte = buf[at]
            at += 1
            value |= (byte & 0x7F) << shift
            shift += 7
            if byte < 0x80:
                return value

    at = 0
    while at < len(buf):
        key = number()
        if key & 7 == 2:
            size = number()
            yield key >> 3, buf[at : at + size]
            at += size
        elif key & 7 == 0:
            number()
        else:
            raise ValueError(f"모르는 칸: {key}")


def libraries(aab):
    """AAB 에 적힌 라이브러리의 (그룹, 이름, 버전). Flutter 엔진은 Flutter 가 스스로 싣는다."""
    with zipfile.ZipFile(aab) as z:
        listed = z.read(LIBRARY_LIST)
    found = set()
    for no, library in fields(listed):
        for no2, maven in fields(library) if no == 1 else ():
            if no2 == 1:
                part = {n: value.decode() for n, value in fields(maven)}
                found.add((part[1], part[2], part[5]))
    return sorted(x for x in found if x[0] != "io.flutter")


def tidy(text):
    return "\n".join(x.rstrip() for x in text.replace("\r\n", "\n").split("\n")).strip("\n")


def google_notices(z):
    """구글 라이브러리에 든 고지의 (이름, 전문). 목록에 적힌 자리가 틀린 파일이 있어서 글의 '이름:' 줄에서 자른다."""
    listed = json.loads(z.read("third_party_licenses.json"))
    body = z.read("third_party_licenses.txt").decode("utf-8")
    heads, at = [], 0
    for name in sorted(listed, key=lambda x: listed[x]["start"]):
        head = re.compile(rf"^{re.escape(name)}:\n\n", re.M).search(body, at)
        heads.append((name, head))
        at = head.end()
    ends = [head.start() for _, head in heads[1:]] + [len(body)]
    return [(name, tidy(body[head.end() : end])) for (name, head), end in zip(heads, ends)]


def notices(folder):
    """라이브러리 하나에 든 고지. 그 안에 쓴 오픈소스의 (이름, 전문)들과 그 라이브러리의 라이선스 전문."""
    inner, own = [], None
    for path in files(folder, (".aar", ".jar")):
        with zipfile.ZipFile(path) as z:
            names = z.namelist()
            if "third_party_licenses.json" in names:
                inner += google_notices(z)
            for name in names:
                if re.fullmatch(r"META-INF/(.+/)?LICENSE(\.txt)?", name):
                    own = tidy(z.read(name).decode("utf-8"))
    return inner, own


def files(folder, endings):
    return [
        os.path.join(at, name)
        for at, _, names in os.walk(folder)
        for name in names
        if name.endswith(endings) and not name.endswith(("-sources.jar", "-javadoc.jar"))
    ]


def is_apache(cache, library):
    """POM 에 적힌 라이선스가 Apache 2.0 하나인가. 적혀 있지 않으면 부모 POM 을 본다."""
    poms = files(os.path.join(cache, *library), (".pom",))
    if not poms:
        return False
    with open(poms[0], encoding="utf-8") as f:
        pom = f.read()
    licences = re.findall(r"<license>.*?<name>(.*?)</name>", pom, re.S)
    if licences:
        return len(licences) == 1 and "Apache" in licences[0] and "2.0" in licences[0]
    parent = re.search(r"<parent>(.*?)</parent>", pom, re.S)
    tags = ("groupId", "artifactId", "version")
    return bool(parent) and is_apache(cache, [re.search(f"<{x}>(.*?)</{x}>", parent[1])[1] for x in tags])


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    aab, gradle = sys.argv[1:]
    cache = os.path.join(gradle, "caches", "modules-2", "files-2.1")
    used = libraries(aab)
    apache = notices(os.path.join(cache, *next(x for x in used if x[:2] == ("androidx.core", "core"))))[1]

    texts, problems = {}, []
    for library in used:
        inner, own = notices(os.path.join(cache, *library))
        for name, text in inner:
            texts.setdefault(text, set()).add("AndroidX" if name.startswith("AndroidX ") else name)
        if library[0].startswith("com.google.android."):
            if not inner:
                problems.append(f"{':'.join(library)}: 안에 고지가 없다")
            continue  # 구글 SDK 자체는 오픈소스가 아니다
        name = next((name for start, name in NAMES if ":".join(library).startswith(start)), None)
        text = own or (apache if is_apache(cache, library) else None)
        if name and text:
            texts.setdefault(text, set()).add(name)
        else:
            problems.append(f"{':'.join(library)}: {'라이선스 전문을 찾지 못했다' if name else 'NAMES 에 이름이 없다'}")
    if problems:
        sys.exit("\n".join(problems))

    out = {
        "libraries": [":".join(x) for x in used],
        "notices": [{"names": sorted(names), "text": text} for text, names in texts.items()],
    }
    out["notices"].sort(key=lambda x: (x["names"], x["text"]))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print(f"라이브러리 {len(used)}개, 고지 {len(texts)}가지, {os.path.getsize(OUT) / 1024:.0f} KB")


if __name__ == "__main__":
    main()
