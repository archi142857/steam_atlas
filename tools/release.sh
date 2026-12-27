#!/usr/bin/env bash
# 스토어에 올릴 앱을 서명해서 만든다. .github/workflows/ 의 파일들이 GitHub 의 리눅스와 맥에서 부른다.
#
#   bash tools/release.sh android <폴더>      서명한 .aab 를 <폴더>에 만든다
#   bash tools/release.sh ios-files           iOS 앱을 빌드할 때 쓰는 파일과 패키지를 받아 둔다
#   bash tools/release.sh ios-check           비밀값을 확인하고, 앱 묶음을 잠글 자물쇠를 작업의 출력으로 낸다
#   bash tools/release.sh ios-archive <파일>  앱을 서명하지 않고 묶어서 <파일>로 잠근다
#   bash tools/release.sh ios-open <파일>     잠근 묶음이 열리는지 본다
#   bash tools/release.sh ios-upload <파일>   묶음에 서명해서 App Store Connect 에 올린다
#
# 서명 키, 비밀번호, 광고 ID 는 환경 변수로만 받는다. android-release 와 ios-release 는 비밀값을 넘기고,
# android-build 와 ios-build 는 만들어 쓰고 버리는 값으로 같은 길을 지나 본다.
# TEST_ADS=true 면 광고 ID 를 받지 않는다. 그러면 저장소에 적힌 구글의 시험용 ID 로 만들어진다.
set -euo pipefail

app_id=com.steamatlas.app
team=77K5Y9QD33 # 애플 개발자 팀. 앱의 서명에 적혀서 누구나 볼 수 있는 값이다
google=ca-app-pub-3940256099942544 # 구글의 시험용 광고 ID 의 앞부분
version="$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' pubspec.yaml)"
# 스토어는 올릴 때마다 더 큰 빌드 번호를 요구한다. 실행 번호는 돌릴 때마다 커져서 같은 버전도 다시 올릴 수 있다
number=$((${GITHUB_RUN_NUMBER:-0} + 100))
work="$(mktemp -d)" # 키 파일도 여기에 둔다. 나만 읽을 수 있는 폴더이고, 끝날 때 늘 지운다
told=""

# 맥에 딸려 오는 openssl 은 LibreSSL 이다. OpenSSL 3 이 있으면 그것을 쓴다
ssl=openssl
for found in /opt/homebrew/opt/openssl@3/bin/openssl /usr/local/opt/openssl@3/bin/openssl; do
  [ ! -x "$found" ] || ssl="$found"
done

# 까닭을 적고 멈춘다. Annotations 는 GitHub 에 로그인하지 않아도 보인다
stop() { # 제목, 까닭
  told=1
  echo "::error title=$1::$2"
  exit 1
}

# 명령이 하는 말을 남겨 두었다가, 실패하면 오류가 적힌 줄만 골라 Annotations 에 적는다
run() { "$@" 2>&1 | tee -a "$work/log"; }
in_one_line() { tail -n 15 | cut -c1-300 | sed 's/%/%25/g' | awk '{ s = s $0 "%0A" } END { print s }'; }
finish() {
  local code=$?
  if [ "$code" != 0 ] && [ -z "$told" ]; then
    touch "$work/log"
    echo "::error title=빌드 실패::$({ grep -iE 'error|fail' "$work/log" || cat "$work/log"; } | in_one_line)"
  fi
  rm -rf "$work"
  exit "$code"
}
trap finish EXIT

# 플러터는 파일을 받다가 연결이 멎으면 끝없이 기다린다. GitHub 의 맥에서 37분을 그대로 서 있었다(2026-12-28). 그래서 GitHub 에서는
# 정한 시간이 지나면 끄고 다시 한다. 세 번째에는 끝날 때까지 둔다. 다시 하면 받다 만 것부터 새로 받는다.
# 어디서 멈췄는지 알 수 있게 마지막에 한 말과 그때 돌던 것을 Annotations 에 적는다. MINUTE(초)는 시험할 때만 준다
patient() { # 분, 명령 ...
  local limit=$(($1 * ${MINUTE:-60})) began pid
  shift
  for _ in ${CI:+1 2}; do
    began=$SECONDS
    set -m # 딸린 것까지 한 번에 끌 수 있게 한 묶음으로 띄운다
    run "$@" &
    pid=$!
    set +m
    while kill -0 "$pid" 2> /dev/null && [ $((SECONDS - began)) -lt "$limit" ]; do sleep 1; done
    if ! kill -0 "$pid" 2> /dev/null; then
      wait "$pid"
      return
    fi
    echo "::warning title=멈춰 서서 다시 한다::$({
      echo "$*" | cut -d ' ' -f 1-3
      tail -n 3 "$work/log"
      ps -Ao pgid,etime,pcpu,comm | awk -v group="$pid" '$1 == group { sub(/.*\//, "", $4); print $2, $3 "%", $4 }'
    } | in_one_line)"
    kill -9 -- "-$pid" 2> /dev/null || true
    wait "$pid" 2> /dev/null || true
    pkill -9 -f 'SWBBuildService|GradleDaemon' || true # 따로 떨어져 돌아서 남는 것
    rm -rf build || true
  done
  run "$@"
}

# 결과를 실행 화면의 요약과 Annotations 에 적는다
report() { # 제목, 줄 ...
  local title="$1" line said=""
  shift
  printf '## %s\n\n' "$title" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
  for line in "$@"; do
    printf -- '- %s\n' "$line" >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
    said="$said${line//%/%25}%0A"
  done
  echo "::notice title=$title::$said"
}

# 비어 있는 것이 있으면 그 이름을 모두 적고 멈춘다. 붙여 넣을 때 딸려 온 줄바꿈은 뗀다. .p8 은 여러 줄이라 그대로 둔다
need() { # 이름 ...
  local name value missing="" cr=$'\r' lf=$'\n'
  for name in "$@"; do
    value="${!name:-}"
    value="${value//$cr/}"
    [ "$name" = ASC_KEY_P8 ] || value="${value//$lf/}"
    [ -n "$value" ] || missing="$missing, $name"
    printf -v "$name" '%s' "$value"
  done
  [ -z "$missing" ] || stop "비밀값이 비어 있다" "${missing#, } (넣는 곳은 RELEASE.md 에 있다)"
}

# 애드몹에서 받은 ID 셋. 서로 바뀌어 들어가면 앱이 켜지지 않거나 광고가 나오지 않으므로 꼴부터 본다
ad_names() { # ANDROID 나 IOS
  [ "${TEST_ADS:-}" = true ] || echo "ADMOB_$1_APP_ID ADMOB_$1_UNIT_ENTRY ADMOB_$1_UNIT_COMPARE"
}
read_ads() { # ANDROID 나 IOS
  local app="ADMOB_$1_APP_ID" entry="ADMOB_$1_UNIT_ENTRY" compare="ADMOB_$1_UNIT_COMPARE" name
  local of_app='^ca-app-pub-[0-9]{16}~[0-9]{10}$' of_unit='^ca-app-pub-[0-9]{16}/[0-9]{10}$'
  ad_app="" ad_units="" ad_defines=() note="구글의 시험 광고로 만들었다. 정식으로 낼 수 없다"
  [ "${TEST_ADS:-}" != true ] || return 0
  note=""
  ad_app="${!app}" ad_units="${!entry} ${!compare}"
  ad_defines=("--dart-define=AD_UNIT_ENTRY=${!entry}" "--dart-define=AD_UNIT_COMPARE=${!compare}")
  [[ "$ad_app" =~ $of_app ]] || stop "광고 ID 가 잘못됐다" "$app 에는 가운데가 물결표(~)인 앱 ID 를 넣는다"
  for name in "$entry" "$compare"; do
    [[ "${!name}" =~ $of_unit ]] || stop "광고 ID 가 잘못됐다" "$name 에는 가운데가 빗금(/)인 광고 단위 ID 를 넣는다"
    [ "${!name%/*}" = "${ad_app%~*}" ] || stop "광고 ID 가 잘못됐다" "$name 과 $app 의 애드몹 계정이 다르다"
  done
  [ "${!entry}" != "${!compare}" ] || stop "광고 ID 가 잘못됐다" "$entry 와 $compare 에 같은 ID 가 들어 있다"
  [ "${ad_app%~*}" != "$google" ] || stop "광고 ID 가 잘못됐다" "구글의 시험용 ID 다. 시험 광고로 만들려면 test_ads 를 켠다"
}
has_ads() { # 광고 앱 ID 가 적힌 파일, 다트 코드. 넣으려던 ID 가 만든 앱에 정말 들어 있는지 본다
  local id
  grep -aqF -- "${ad_app:-$google~}" "$1" || stop "광고 앱 ID 가 들어가지 않았다" "만든 앱에서 찾지 못했다"
  for id in $ad_units; do
    grep -aqF -- "$id" "$2" || stop "광고 단위 ID 가 들어가지 않았다" "만든 앱에서 찾지 못했다"
  done
}

android() { # 놓을 폴더
  local key="$work/upload.jks" aab=build/app/outputs/bundle/release/app-release.aab file made mine
  [ -z "${JAVA_HOME_21_X64:-}" ] || export JAVA_HOME="$JAVA_HOME_21_X64" PATH="$JAVA_HOME_21_X64/bin:$PATH"
  need STEAM_ATLAS_KEYSTORE_BASE64 STEAM_ATLAS_KEYSTORE_PASSWORD STEAM_ATLAS_KEY_ALIAS STEAM_ATLAS_KEY_PASSWORD \
    $(ad_names ANDROID)
  read_ads ANDROID

  # 빌드가 10분쯤 걸리므로 키가 열리는지부터 본다. 비밀번호는 명령에 적지 않고 환경 변수로 넘긴다
  local store=(-keystore "$key" -storepass:env STEAM_ATLAS_KEYSTORE_PASSWORD)
  printf '%s' "$STEAM_ATLAS_KEYSTORE_BASE64" | base64 --decode > "$key" 2> /dev/null ||
    stop "서명 키를 열지 못했다" "STEAM_ATLAS_KEYSTORE_BASE64 는 키 파일을 base64 로 바꾼 글이어야 한다"
  keytool -list "${store[@]}" > /dev/null 2>&1 ||
    stop "서명 키를 열지 못했다" "STEAM_ATLAS_KEYSTORE_PASSWORD 가 틀렸거나 STEAM_ATLAS_KEYSTORE_BASE64 가 잘렸다"
  keytool -list "${store[@]}" -alias "$STEAM_ATLAS_KEY_ALIAS" > /dev/null 2>&1 ||
    stop "서명 키를 열지 못했다" "STEAM_ATLAS_KEY_ALIAS 에 적은 이름의 키가 키 파일에 없다"
  : > "$work/probe"
  jar cf "$work/probe.jar" -C "$work" probe
  jarsigner "${store[@]}" -keypass:env STEAM_ATLAS_KEY_PASSWORD "$work/probe.jar" "$STEAM_ATLAS_KEY_ALIAS" > /dev/null 2>&1 ||
    stop "서명 키를 열지 못했다" "STEAM_ATLAS_KEY_PASSWORD 가 틀렸다"

  export STEAM_ATLAS_KEYSTORE_FILE="$key" STEAM_ATLAS_ADMOB_APP_ID="$ad_app"
  rm -f "$aab"
  patient 10 flutter pub get --enforce-lockfile
  patient 20 flutter build appbundle --release --build-number="$number" ${ad_defines[@]+"${ad_defines[@]}"}

  [[ "$(jarsigner -J-Duser.language=en -verify "$aab")" == *"jar verified."* ]] || stop "서명이 맞지 않는다" "$aab"
  made="$(awk '/SHA256:/ { print $2; exit }' <<< "$(keytool -J-Duser.language=en -printcert -jarfile "$aab")")"
  mine="$(awk '/SHA256:/ { print $2; exit }' <<< "$(
    keytool -J-Duser.language=en -list -v "${store[@]}" -alias "$STEAM_ATLAS_KEY_ALIAS"
  )")"
  [ -n "$made" ] && [ "$made" = "$mine" ] || stop "서명이 맞지 않는다" "업로드 키가 아닌 다른 키로 서명됐다"
  unzip -p "$aab" base/manifest/AndroidManifest.xml > "$work/manifest"
  unzip -p "$aab" base/lib/arm64-v8a/libapp.so > "$work/code"
  has_ads "$work/manifest" "$work/code"
  ! grep -aqF com.google.android.gms.permission.AD_ID "$work/manifest" ||
    stop "광고 ID 권한이 들어 있다" "개인정보 처리방침과 플레이의 답에는 쓰지 않는다고 적었다"

  file="$1/steam-atlas-$version-$number${note:+-test-ads}.aab"
  mkdir -p "$1"
  cp "$aab" "$file"
  echo "file=$file" >> "${GITHUB_OUTPUT:-/dev/null}"
  report "서명한 안드로이드 앱" "$(basename "$file") ($(du -h "$file" | cut -f1))" "버전 $version, 버전 코드 $number" \
    "업로드 키의 SHA-256: $made" ${note:+"$note"}
}

# .p8 의 글을 파일로 만든다
api_key() {
  printf '%s\n' "$ASC_KEY_P8" > "$work/key.p8"
  "$ssl" pkey -in "$work/key.p8" -noout > /dev/null 2>&1 ||
    stop "API 키를 열지 못했다" "ASC_KEY_P8 에는 .p8 파일의 글을 BEGIN 줄부터 END 줄까지 모두 넣는다"
}

# 자물쇠는 API 키의 공개키로 만든 인증서다. 잠글 수만 있고 열 수는 없어서 앱을 묶는 작업에 넘겨도 된다
ios_check() {
  local of_key='^[0-9A-Z]{10}$' of_issuer='^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'
  need ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 $(ad_names IOS)
  read_ads IOS
  [[ "$ASC_KEY_ID" =~ $of_key ]] || stop "API 키의 값이 잘못됐다" "ASC_KEY_ID 는 열 자리인 키 ID 다"
  [[ "$ASC_ISSUER_ID" =~ $of_issuer ]] || stop "API 키의 값이 잘못됐다" "ASC_ISSUER_ID 는 줄표로 끊긴 36자리 Issuer ID 다"
  api_key
  printf '[req]\nprompt = no\ndistinguished_name = name\n[name]\nCN = Steam Atlas archive\n' > "$work/lock.cnf"
  "$ssl" req -x509 -new -key "$work/key.p8" -sha256 -days 2 -config "$work/lock.cnf" -out "$work/lock.pem"
  echo "lock=$(base64 < "$work/lock.pem" | tr -d '\r\n')" >> "$GITHUB_OUTPUT"
}

info() { plutil -extract "$2" raw -o - "$1/Info.plist"; } # Runner.app, 이름
look_inside() { # Runner.app
  [ "$(info "$1" CFBundleIdentifier)" = "$app_id" ] || stop "앱 ID 가 다르다" "$(info "$1" CFBundleIdentifier)"
  [ "$(info "$1" CFBundleShortVersionString)+$(info "$1" CFBundleVersion)" = "$version+$number" ] ||
    stop "버전이 다르다" "$(info "$1" CFBundleShortVersionString)+$(info "$1" CFBundleVersion)"
  info "$1" GADApplicationIdentifier > "$work/ad_app"
  has_ads "$work/ad_app" "$1/Frameworks/App.framework/App"
}

ios_files() {
  patient 10 flutter precache --ios
  patient 10 flutter pub get --enforce-lockfile
}

ios_archive() { # 잠근 묶음을 놓을 파일
  local archive=build/ios/archive/Runner.xcarchive item
  local app="$archive/Products/Applications/Runner.app"
  need LOCK $(ad_names IOS)
  read_ads IOS
  rm -rf "$archive"
  [ -z "$ad_app" ] || export FLUTTER_XCODE_ADMOB_APP_ID="$ad_app"
  ios_files
  patient 20 flutter build ipa --release --no-codesign --build-number="$number" ${ad_defines[@]+"${ad_defines[@]}"}
  look_inside "$app"

  # 배포 서명은 내보낼 때 애플의 서버에서 받는다. 그때 묶음에 적힌 서명과 팀을 보는데, 서명하지 않고 묶으면 둘 다 비어 있다.
  # 그래서 인증서가 필요 없는 임시 서명(-)과 팀을 적어 둔다. 안쪽 것부터 서명해야 바깥의 서명이 깨지지 않는다
  for item in "$app"/Frameworks/*; do
    [ ! -e "$item" ] || run codesign --force --sign - --timestamp=none "$item"
  done
  run codesign --force --sign - --timestamp=none "$app"
  plutil -replace ApplicationProperties.Team -string "$team" "$archive/Info.plist"

  # 파일 그대로 넘기면 실행 권한과 링크가 빠져서 서명이 깨지므로 tar 로 묶는다
  printf '%s' "$LOCK" | base64 --decode > "$work/lock.pem"
  tar -czf "$work/app.tar.gz" -C "${archive%/*}" "${archive##*/}"
  "$ssl" cms -encrypt -binary -stream -aes256 -outform DER -in "$work/app.tar.gz" -out "$1" "$work/lock.pem"
  report "서명하지 않은 iOS 앱" "앱 ID: $app_id" "이름: $(info "$app" CFBundleDisplayName)" "버전: $version+$number" \
    "지원하는 iOS: $(info "$app" MinimumOSVersion) 이상" "빌드한 SDK: $(info "$app" DTSDKName)" \
    "앱 크기: $(du -sh "$app" | cut -f1)" ${note:+"$note"}
}

ios_open() { # 잠근 묶음
  need ASC_KEY_P8 $(ad_names IOS)
  read_ads IOS
  api_key
  "$ssl" cms -decrypt -binary -inform DER -inkey "$work/key.p8" -in "$1" -out "$work/app.tar.gz" ||
    stop "묶음을 열지 못했다" "잠글 때와 ASC_KEY_P8 이 다르다. 처음부터 새로 돌린다"
  tar -xzf "$work/app.tar.gz" -C "$work"
  look_inside "$work/Runner.xcarchive/Products/Applications/Runner.app"
}

# 배포 인증서와 프로필은 xcodebuild 가 애플의 서버에 있는 것을 쓴다(클라우드 서명). 권한이 Admin 인 API 키라야 된다
send() { # export 는 파일로 내보내고, upload 는 App Store Connect 에 올린다
  cat > "$work/options.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>destination</key>
	<string>$1</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>$team</string>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
	<key>uploadSymbols</key>
	<true/>
</dict>
</plist>
PLIST
  run xcodebuild -exportArchive -archivePath "$work/Runner.xcarchive" -exportOptionsPlist "$work/options.plist" \
    -exportPath "$work/$1" -allowProvisioningUpdates -authenticationKeyPath "$work/key.p8" \
    -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID"
}

ios_upload() { # 잠근 묶음
  local app="$work/ipa/Payload/Runner.app" rights="$work/rights.plist"
  need ASC_KEY_ID ASC_ISSUER_ID
  ios_open "$1"
  # 먼저 파일로 내보내서 우리 팀의 배포 서명이 맞는지 본다
  send export
  unzip -q "$work"/export/*.ipa -d "$work/ipa"
  look_inside "$app"
  run codesign --verify --deep --strict "$app"
  codesign -d --entitlements - --xml "$app" > "$rights" 2> /dev/null
  [ "$(plutil -extract application-identifier raw -o - "$rights")" = "$team.$app_id" ] ||
    stop "서명이 맞지 않는다" "다른 팀이나 다른 앱의 서명이다"
  [ "$(plutil -extract get-task-allow raw -o - "$rights" 2> /dev/null || true)" != true ] ||
    stop "서명이 맞지 않는다" "배포용이 아니라 개발용 서명이다"
  send upload
  report "App Store Connect 에 올렸다" "버전 $version, 빌드 번호 $number" "애플이 처리하고 나면 TestFlight 에 나온다" \
    ${note:+"$note"}
}

case "${1:-} $#" in
  'android 2') android "$2" ;;
  'ios-files 1') ios_files ;;
  'ios-check 1') ios_check ;;
  'ios-archive 2') ios_archive "$2" ;;
  'ios-open 2') ios_open "$2" ;;
  'ios-upload 2') ios_upload "$2" ;;
  *) stop "쓰는 법이 다르다" "tools/release.sh 의 머리글을 본다" ;;
esac
