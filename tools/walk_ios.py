#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
아이폰이나 아이패드 시뮬레이터에서 앱을 열고 화면마다 찍는다. 맥에서만 돈다.

화면은 앱이 스스로 넘긴다(tools/walk_through.dart). 이 도구는 시뮬레이터를 켜고, 앱이 `SHOT 이름` 을 적을 때마다 찍는다.
GitHub 의 맥에서는 .github/workflows/ios-build.yml 이 돌린다.

쓰는 법:
  python3 tools/walk_ios.py                                 시뮬레이터에서 열 앱을 빌드한다. 한 번만 하면 된다
  python3 tools/walk_ios.py ipad 'iPad Pro 13-inch (M5)'    새 시뮬레이터에서 화면을 넘기며 찍는다

- 그림은 build/screens/ 에 ipad-<화면 이름>.png 로 남는다. 앱과 도구가 적은 말은 ipad.log 에 있고, 줄 앞의 숫자는 지난 초다.
- 앱이 끝까지 넘어가고 오류가 없었으면 0 으로 끝난다.
- 앱이 끊기거나 시뮬레이터가 멈춰서 끝까지 못 넘기면 까닭을 찾을 것을 남기고, 새 시뮬레이터에서 처음부터 한 번 더 한다.
"""
import contextlib
import json
import os
import platform
import re
import shutil
import signal
import struct
import subprocess
import sys
import threading
import time
import traceback
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCREENS = ROOT / "build" / "screens"
TAKEN = ROOT / "build" / "taken"  # 찍은 화면의 이름으로 빈 파일을 둔다. 앱은 그것을 보고 다음 화면으로 넘긴다
WALK = "tools/walk_through.dart"
APP = "build/ios/iphonesimulator/Runner.app"
APP_ID = "com.steamatlas.app"
REPORTS = Path.home() / "Library/Logs/DiagnosticReports"  # 앱이 죽으면 맥이 여기에 보고서를 둔다


def build():
    # 그냥 빌드하면 인텔 맥에서 쓸 것과 애플 칩 맥에서 쓸 것을 모두 만든다. 이 맥에서 쓸 것만 만든다
    env = dict(os.environ, FLUTTER_XCODE_ARCHS=platform.machine())
    return subprocess.run(["flutter", "build", "ios", "--simulator", "--debug", "-t", WALK,
                           f"--dart-define=SHOTS={TAKEN}/"], cwd=ROOT, env=env).returncode


def status_bar(png):
    """그림에서 상태 표시줄이 든 맨 윗부분. PNG 는 위에서부터 한 줄씩 눌러 담아서 앞쪽만 풀면 된다."""
    width = struct.unpack(">I", png[16:20])[0]
    rows = 46 if width > 1500 else 186  # 아이패드와 아이폰
    data, at = b"", 8
    while at < len(png):
        size, kind = struct.unpack(">I4s", png[at:at + 8])
        if kind == b"IDAT":
            data += png[at + 8:at + 8 + size]
        at += size + 12
    return zlib.decompressobj().decompress(data, rows * (width * 4 + 1))


def cause(report):
    """맥이 쓴 보고서에서 앱이 죽은 까닭과 그때 돌던 함수를 뽑는다. 첫 줄은 머리글이고 그 아래가 내용이다."""
    text = report.read_text(encoding="utf-8", errors="replace").partition("\n")[2]
    try:
        body = json.loads(text)
        frames = body["threads"][body["faultingThread"]]["frames"][:8]
        names = [f.get("symbol") or body["usedImages"][f["imageIndex"]].get("name", "?") for f in frames]
        return f"{body.get('exception')} {body.get('termination')} {' < '.join(names)}"
    except (ValueError, LookupError, TypeError):
        return " ".join(text.split())


class Simulator:
    def __init__(self, name, log):
        self.name, self.log, self.start, self.born = name, log, time.monotonic(), time.time()
        self.id = None
        self.end = ""      # 앱이 끝에 한 말. 'done, problems: 0' 이나 'failed' 이고, 말없이 끊겼으면 비어 있다
        self.seen = set()  # 받은 그림
        self.bars = {}     # 바탕색마다 상태 표시줄과, 그것을 처음 받은 화면, 똑같이 받은 횟수

    def seconds(self):
        return round(time.monotonic() - self.start)

    def say(self, text):
        line = f"{self.seconds():5} {text}"
        print(line, flush=True)
        self.log.write(line + "\n")

    def simctl(self, *args, limit=180):
        """나온 글을 준다. 실패하면 까닭을 적고 None 을 준다.

        시뮬레이터가 멈추면 명령도 끝나지 않는다. [limit]초를 넘기면 subprocess.TimeoutExpired 로 그만둔다.
        """
        done = subprocess.run(["xcrun", "simctl", *args], stdin=subprocess.DEVNULL, capture_output=True, timeout=limit,
                              encoding="utf-8", errors="replace")
        if done.returncode:
            self.say(f"simctl {args[0]}: {' '.join(done.stderr.split())}")
            return None
        return done.stdout.strip()

    def set_clock(self):
        self.simctl("status_bar", self.id, "override", "--time", "9:41", "--dataNetwork", "wifi", "--wifiBars", "3",
                    "--cellularBars", "4", "--batteryState", "discharging", "--batteryLevel", "100")

    def picture(self, scene):
        path = SCREENS / f"{self.name}-{scene}.png"
        if self.simctl("io", self.id, "screenshot", "--mask=ignored", str(path), limit=90) is None:
            return None
        return path.read_bytes()

    def shoot(self, scene, in_app=True):
        """화면이 다 바뀌고 멈췄을 때 찍는다.

        막 켜진 시뮬레이터는 바빠서 화면이 몇 초 밀리기도 한다. 1초 간격으로 찍은 두 장이 같고, 앞서 받은 어느 그림과도 다를 때
        받는다. 광고처럼 움직이는 화면은 열 번까지 찍어 마지막 것을 받는다.
        """
        before, odd, again = None, False, None
        for _ in range(10):
            now = self.picture(scene)
            still = now is not None and now == before and now not in self.seen
            before = now
            if still:
                bar = status_bar(now)
                known, first, times = self.bars.get(bar[1:5], (bar, scene, 0))
                odd = in_app and bar != known
                if odd and times == 1 and bar == again:
                    self.say(f"WALK clock {first}: 상태 표시줄이 뒤의 그림과 다르다")
                    first, times, odd = scene, 0, False
                if not odd:
                    self.bars[bar[1:5]] = bar, first, times + 1
                    break
                # 시계의 글자가 바뀌다 만 채로 멈춰 있을 때가 있다. 지웠다가 다시 맞춘다. 그래도 똑같으면 이 그림이 맞고
                # 앞의 것이 잘못 나온 것이다. 앞의 것이 한 장뿐일 때만 그렇게 본다
                again = bar
                self.simctl("status_bar", self.id, "clear")
                time.sleep(1)
                self.set_clock()
                before = None
            time.sleep(1)
        if now is None or now in self.seen:
            self.say(f"WALK shot {scene}: 새 화면을 찍지 못했다")
        elif odd:
            self.say(f"WALK clock {scene}: 상태 표시줄이 앞의 그림과 다르다")
        self.seen.add(now)
        return now

    def walk(self, device):
        self.id = self.simctl("create", self.name, device, limit=900)
        self.simctl("bootstatus", self.id, "-b", limit=900)  # 느린 맥에서는 6분쯤 걸린다
        booted = self.seconds()
        self.set_clock()

        shutil.rmtree(TAKEN, ignore_errors=True)
        TAKEN.mkdir(parents=True)
        app = subprocess.Popen(["flutter", "run", "-d", self.id, "-t", WALK, "--no-hot", f"--use-application-binary={APP}"],
                               cwd=ROOT, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               encoding="utf-8", errors="replace", start_new_session=True)

        def stop():
            with contextlib.suppress(OSError):  # 이미 끝났다
                os.killpg(app.pid, signal.SIGKILL)  # flutter 가 띄운 것까지 끈다

        alarm = threading.Timer(1500, stop)  # 느린 맥에서도 12분이면 다 넘긴다
        alarm.start()
        try:
            for line in app.stdout:
                line = line.rstrip()
                self.say(line)
                shot = re.search(r"SHOT (\S+)$", line)
                if shot and not (TAKEN / shot[1]).exists():  # 같은 줄이 두 번 나올 때가 있다
                    self.shoot(shot[1])
                    (TAKEN / shot[1]).touch()
                end = re.search(r"WALK (done.*|failed)$", line)
                if end:
                    self.end = end[1]
        finally:
            alarm.cancel()
            stop()
            app.wait()
        self.say(f"WALK time: 켜는 데 {booted}초, 넘기는 데 {self.seconds() - booted}초")
        if self.end.startswith("done"):
            self.go_home()
        elif not self.end:
            self.look_into()
        self.simctl("shutdown", self.id)
        self.simctl("delete", self.id)  # 하나가 몇 GB 를 쓴다

    def go_home(self):
        """앱이 스스로 닫혔다. 홈 화면의 앱 아이콘과, 기기를 어둡게 해 두고 다시 열 때의 시작 화면을 찍는다."""
        self.simctl("terminate", self.id, APP_ID)  # 느린 맥에서는 아직 닫히는 중일 때가 있다
        self.shoot("home-light", in_app=False)
        self.simctl("ui", self.id, "appearance", "dark")
        home = self.shoot("home-dark", in_app=False)
        self.simctl("launch", self.id, APP_ID)
        for _ in range(10):
            if self.picture("launch") not in (None, home):
                break

    def look_into(self):
        """앱이 말없이 끊긴 까닭을 찾을 것을 남긴다. 앱이 죽었거나, flutter 와 연결이 끊겼거나, 멈춰 있어서 flutter 를 껐다."""
        jobs = self.simctl("spawn", self.id, "launchctl", "list") or ""
        alive = re.search(rf"^\d+\s.*{re.escape(APP_ID)}", jobs, re.M)  # 꺼졌으면 번호 자리에 - 가 온다
        self.say(f"WALK lost: 앱은 {'살아 있다' if alive else '꺼졌다'}. 남은 디스크 {shutil.disk_usage(ROOT).free / 1e9:.1f} GB")
        ended = self.simctl("spawn", self.id, "log", "show", "--last", "3m", "--style", "compact", "--predicate",
                            f'eventMessage CONTAINS "{APP_ID}" AND eventMessage CONTAINS "exited"')
        for line in (ended or "").splitlines()[-3:]:
            self.say(f"WALK ended: {line[:400]}")
        time.sleep(20)  # 보고서는 조금 뒤에 나온다
        for report in REPORTS.glob("Runner-*.ips"):
            if report.stat().st_mtime >= self.born:
                shutil.copy(report, SCREENS / f"{self.name}-{report.name}")
                self.say(f"WALK crash: {cause(report)[:900]}")


def main():
    if len(sys.argv) == 1:
        sys.exit(build())
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    name, device = sys.argv[1:]
    SCREENS.mkdir(parents=True, exist_ok=True)
    with open(SCREENS / f"{name}.log", "w", encoding="utf-8", buffering=1) as log:
        for _ in range(2):
            simulator = Simulator(name, log)
            try:
                simulator.walk(device)
            except Exception as error:
                simulator.say(f"WALK stopped: {error}")
                simulator.say(traceback.format_exc())
                # 멈춘 시뮬레이터는 끄는 명령도 듣지 않는다. 시뮬레이터를 맡은 서비스를 끄면 모두 꺼지고, 다음 명령 때 다시 뜬다
                subprocess.run(["killall", "-9", "com.apple.CoreSimulator.CoreSimulatorService"])
            if simulator.end.startswith("done"):
                break
    sys.exit(0 if simulator.end == "done, problems: 0" else 1)


if __name__ == "__main__":
    main()
