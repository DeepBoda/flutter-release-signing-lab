LAB="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; LOG=""
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
APP="$LAB/app"
AAB="$APP/build/app/outputs/bundle/release/app-release.aab"
AAPT2="$(ls -d $ANDROID_HOME/build-tools/*/aapt2 | tail -1)"
# Read the manifest Play reads from an .aab with aapt2 only: repack the base module's
# AndroidManifest.xml + resources.pb as a proto APK, then dump badging.
badging() { local d=$(mktemp -d); (cd "$d" && unzip -q "$AAB" 'base/manifest/*' base/resources.pb && mkdir p && cp base/manifest/AndroidManifest.xml base/resources.pb p/ && cd p && zip -q -r ../proto.apk . ); "$AAPT2" dump badging "$d/proto.apk" | grep -E "^(package|minSdkVersion|targetSdkVersion)"; rm -rf "$d"; }
start() { LOG="$LAB/output/$1.txt"; : > "$LOG"; echo "# $1 · $(date '+%d %b %Y %H:%M %Z') · $(flutter --version 2>/dev/null | head -1 | cut -d'•' -f1 | xargs) · $(java -version 2>&1 | head -1) · $(uname -m)" >> "$LOG"; }
run() { echo "\$ $*" >> "$LOG"; local t0=$(python3 -c 'import time;print(time.time())'); eval "$@" >> "$LOG" 2>&1; local rc=$?; local t1=$(python3 -c 'import time;print(time.time())'); printf '[exit %s, %.2fs]\n\n' "$rc" "$(echo "$t1 - $t0" | bc)" >> "$LOG"; return 0; }
note() { echo "# $*" >> "$LOG"; }
signer() { keytool -printcert -jarfile "$AAB" 2>&1 | grep -E '^(Signer|Owner|Issuer|Valid|\s+SHA256)' | head -5; }
