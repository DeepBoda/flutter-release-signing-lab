#!/bin/bash
# 04: the checks I run on a signed AAB before it goes anywhere near Play Console.
source "$(dirname "$0")/lib.sh"
start 04-before-upload
OBJDUMP=$(ls -d $ANDROID_HOME/ndk/*/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-objdump | tail -1)
ZIPALIGN=$(ls -d $ANDROID_HOME/build-tools/*/zipalign | tail -1)
build() { run "cd '$APP' && flutter build appbundle --release $* 2>&1 | grep -E 'Built|FAIL|rror' | tail -3"; }
note "Tools: aapt2 and zipalign from the Android SDK build-tools, llvm-objdump from the NDK. No extra downloads."

note "1. Signed with my key, not the debug key"
build
run signer

note "2. What Play reads from the bundle: package, versionCode, versionName, SDK levels"
run badging

note "3. Upload the same build twice and Play refuses it: versionCode is what must go up"
run "grep '^version:' '$APP/pubspec.yaml'"
build --build-number=2
run badging

note "4. An old project with targetSdk pinned to 34"
run "sed -i '' 's/targetSdk = flutter.targetSdkVersion/targetSdk = 34/' '$APP/android/app/build.gradle.kts'"
build --build-number=3
run badging
run "sed -i '' 's/targetSdk = 34/targetSdk = flutter.targetSdkVersion/' '$APP/android/app/build.gradle.kts'"
build --build-number=4

note "5. 16 KB page size: native libraries in the bundle and their LOAD segment alignment"
rm -rf /tmp/rl-aab && mkdir -p /tmp/rl-aab && (cd /tmp/rl-aab && unzip -q -o "$AAB" 'base/lib/*')
run "ls -la /tmp/rl-aab/base/lib/*/"
run "for so in /tmp/rl-aab/base/lib/arm64-v8a/*.so; do echo \$(basename \$so): \$('$OBJDUMP' -p \$so | grep LOAD | awk '{print \$NF}' | sort -u | tr '\n' ' '); done"
note "Needs 2**14 (16 KB) or more. 2**16 is 64 KB, so it passes. 2**12 (4 KB) would fail."

note "6. Roughly what one phone downloads: the per-ABI APK, and its zip alignment for 16 KB"
run "cd '$APP' && flutter build apk --release --split-per-abi --build-number=4 2>&1 | grep -E 'Built' | tail -3"
run "ls -la '$APP/build/app/outputs/flutter-apk/' | grep -E 'release.apk'"
run "'$ZIPALIGN' -c -P 16 -v 4 '$APP/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk' | grep -E 'lib/|Verification' | tail -4"

note "7. The key and its passwords stay out of git (template android/.gitignore)"
run "grep -n -E 'key.properties|jks|keystore' '$APP/android/.gitignore'"
