#!/bin/bash
# 01: a fresh Flutter app, release build with no signing setup. What key signs it?
source "$(dirname "$0")/lib.sh"
start 01-default-release
[ -d "$APP" ] || (cd "$LAB" && flutter create --org com.deepboda.lab --project-name release_lab --platforms android app >/dev/null)
note "Flutter template, android/app/build.gradle.kts, release block as generated:"
run "grep -n -B2 -A4 'signingConfig' '$APP/android/app/build.gradle.kts'"
run "cd '$APP' && flutter build appbundle --release 2>&1 | tail -4"
run "ls -la '$AAB'"
note "Who signed it:"
run signer
