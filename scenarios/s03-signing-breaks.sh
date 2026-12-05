#!/bin/bash
# 03: wire the key into Gradle and break it five ways. One release build per case.
source "$(dirname "$0")/lib.sh"
start 03-signing-breaks
KP="$APP/android/key.properties"
build() { run "cd '$APP' && flutter build appbundle --release 2>&1 | grep -v -E '^\s*$|Kotlin compile daemon|tree-shaken|Running Gradle task' | tail -${1:-12}"; }
props() { printf 'storePassword=%s\nkeyPassword=%s\nkeyAlias=%s\nstoreFile=%s\n' "$1" "$2" "$3" "$4" > "$KP"; }

python3 "$LAB/scenarios/signing.py" docs >/dev/null
note "A. Flutter docs setup. keyPassword is the one typed at keytool (labkey456)."
props labstore123 labkey456 upload ../upload-keystore.jks
run "cat '$KP' | sed 's/Password=.*/Password=<as above>/'"
build

note "B. Same, but keyPassword = store password"
props labstore123 labstore123 upload ../upload-keystore.jks
build 4
run signer

note "C. Wrong alias (key instead of upload)"
props labstore123 labstore123 key ../upload-keystore.jks
build

note "D. storeFile written relative to android/, but Gradle reads it from android/app/"
props labstore123 labstore123 upload upload-keystore.jks
build

note "E. key.properties missing (fresh clone, CI runner), Flutter docs setup"
rm -f "$KP"
build

note "F. key.properties missing, fallback setup (release uses debug key if the file is missing)"
python3 "$LAB/scenarios/signing.py" fallback >/dev/null
rm -f "$AAB"
build 4
run signer

note "G. key.properties missing, strict setup"
python3 "$LAB/scenarios/signing.py" strict >/dev/null
rm -f "$AAB"
build
run "ls '$AAB'"

note "Back to working state"
props labstore123 labstore123 upload ../upload-keystore.jks
