#!/bin/bash
# 16 KB page size: which native libs pass, and what each check catches.
source "$(dirname "$0")/lib.sh"
start 05-16kb
NDKS="$ANDROID_HOME/ndk"
BT="$ANDROID_HOME/build-tools/36.0.0"
OBJDUMP="$NDKS/28.2.13676358/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-objdump"
W="$LAB/../work16"; rm -rf "$W"; mkdir -p "$W/so"
align() { "$OBJDUMP" -p "$1" | grep LOAD | awk '{print $NF}' | sort -u | tr '\n' ' '; }
echo 'int lab_add(int a, int b) { return a + b; }' > "$W/so/demo.c"

note "1. Same C file, compiled with each installed NDK, default flags"
for v in 26.1.10909125 27.0.12077973 27.1.12297006 28.2.13676358; do
  CC="$NDKS/$v/toolchains/llvm/prebuilt/darwin-x86_64/bin/aarch64-linux-android24-clang"
  run "'$CC' -shared -fPIC -o '$W/so/libdemo-ndk${v%%.*}-${v#*.}.so' '$W/so/demo.c'"
done
run "for so in '$W'/so/libdemo-ndk*.so; do echo \$(basename \$so): \$(align \$so); done"

note "2. NDK 28 with the old 4 KB flag, like a prebuilt .so from an old SDK"
CC28="$NDKS/28.2.13676358/toolchains/llvm/prebuilt/darwin-x86_64/bin/aarch64-linux-android24-clang"
run "'$CC28' -shared -fPIC -Wl,-z,max-page-size=4096 -o '$W/so/libold4k.so' '$W/so/demo.c'"
run "echo libold4k.so: \$(align '$W/so/libold4k.so')"

note "3. Put the 4 KB lib into a copy of the lab app and build it"
run "rsync -a --exclude build --exclude .dart_tool '$APP/' '$W/app/'"
mkdir -p "$W/app/android/app/src/main/jniLibs/arm64-v8a"; cp "$W/so/libold4k.so" "$W/app/android/app/src/main/jniLibs/arm64-v8a/"
run "cd '$W/app' && flutter build apk --release --split-per-abi --build-number=5 2>&1 | grep -v -E '^\s*$' | grep -i -E 'Built|16 ?KB|page|align|warn|FAIL|rror' | tail -8"
APK="$W/app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
run "unzip -l '$APK' | grep 'lib/arm64'"

note "4. Check A: zip alignment of the APK (zipalign -P 16)"
run "'$BT/zipalign' -c -P 16 -v 4 '$APK' | grep -E 'lib/|Verification' | tail -5"

note "5. Check B: ELF LOAD alignment of every lib inside the APK"
run "rm -rf /tmp/w16x && mkdir /tmp/w16x && cd /tmp/w16x && unzip -q '$APK' 'lib/*' && for so in lib/arm64-v8a/*.so; do echo \$(basename \$so): \$(align \$so); done"

note "6. The bundle Play gets: same lib in the .aab"
run "cd '$W/app' && flutter build appbundle --release --build-number=5 2>&1 | grep -i -E 'Built|16 ?KB|page|align|warn|FAIL|rror' | tail -8"
run "rm -rf /tmp/w16a && mkdir /tmp/w16a && cd /tmp/w16a && unzip -q '$W/app/build/app/outputs/bundle/release/app-release.aab' 'base/lib/*' && for so in base/lib/arm64-v8a/*.so; do echo \$(basename \$so): \$(align \$so); done"

note "7. Clean build, full log, to be sure nothing warned"
run "cd '$W/app' && flutter clean >/dev/null 2>&1 && flutter build appbundle --release --build-number=8 2>&1 | grep -v -E '^ +[a-z_]+ [0-9.]+ \(' ; echo 'lines mentioning 16 KB / page size:' \$(flutter build appbundle --release --build-number=8 2>&1 | grep -c -i -E '16 ?kb|page.size')"
