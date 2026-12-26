#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
iOS 앱에 들어간 구글 광고 SDK 의 고지 → assets/licenses/ios.json

구글은 SDK 안에 쓴 오픈소스의 고지를 앱에 들어가는 꾸러미(Swift Package)에는 넣지 않고, 손으로 설치하는 압축 파일의
Licenses 폴더에만 넣는다. 거기서 꺼내 설정의 '오픈소스 라이선스'에 같이 싣는다(lib/core/licenses.dart).

쓰는 법:
  https://developers.google.com/admob/ios/download 에서 압축 파일(googlemobileadssdkios.zip)을 받는다
  python -I -X utf8 tools/build_ios_licenses.py <googlemobileadssdkios.zip>

- 광고 패키지(google_mobile_ads)를 올리면 다시 돌린다.
- iOS 에서 바깥 라이브러리를 받아 오는 패키지는 광고 하나뿐이다. 그런 패키지를 더하면 그 고지도 넣어야 한다.
"""
import json
import os
import plistlib
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "licenses", "ios.json")


def tidy(text):
    return "\n".join(x.rstrip() for x in text.replace("\r\n", "\n").split("\n")).strip("\n")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    libraries, texts = [], {}
    with zipfile.ZipFile(sys.argv[1]) as z:
        for path in z.namelist():
            if sdk := re.search(r"/ios-arm64/(\w+)\.framework/Info\.plist$", path):
                libraries.append(f"{sdk[1]}:{plistlib.loads(z.read(path))['CFBundleShortVersionString']}")
            elif notice := re.search(r"/Licenses/([^/]+)$", path):
                texts.setdefault(tidy(z.read(path).decode("utf-8")), []).append(notice[1].removesuffix("-LICENSE"))
    if len(libraries) != 2 or not texts:
        sys.exit(f"압축 파일의 짜임이 바뀌었다. SDK: {libraries}, 고지: {len(texts)}가지")

    notices = [{"names": sorted(names), "text": text} for text, names in texts.items()]
    notices.sort(key=lambda x: x["names"])
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"libraries": sorted(libraries), "notices": notices}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print(f"SDK {', '.join(sorted(libraries))}, 고지 {len(texts)}가지, {os.path.getsize(OUT) / 1024:.0f} KB")


if __name__ == "__main__":
    main()
