#!/bin/bash
# 02: make the upload key the way most guides show it, with two different passwords.
source "$(dirname "$0")/lib.sh"
start 02-upload-key
KS="$APP/android/upload-keystore.jks"; rm -f "$KS"
note "Lab passwords only. Never put real ones in a script."
run "keytool -genkeypair -v -keystore '$KS' -keyalg RSA -keysize 2048 -validity 10000 -alias upload -dname 'CN=Release Lab, O=Lab, C=IN' -storepass labstore123 -keypass labkey456"
run "keytool -list -v -keystore '$KS' -storepass labstore123 | grep -E 'Keystore type|Alias name|Entry type|Owner|SHA256|Signature algorithm|Valid'"
note "Does the key password you typed (labkey456) open the key?"
run "keytool -exportcert -rfc -keystore '$KS' -alias upload -storepass labstore123 -keypass labkey456 | head -1"
run "ls -la '$KS'"
