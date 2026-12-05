# Flutter release signing lab

A fresh Flutter app, built for release and broken on purpose, so you can see what each signing mistake actually prints before you meet it on a real upload.

Every run writes its full output to `output/`. The files in this repo are from my run (Flutter 3.41.2, OpenJDK 23.0.2, Apple Silicon Mac, 4 and 5 Dec 2026). Paths are shortened to `~`.

## Run it

You need a Mac with Flutter, the Android SDK (build-tools 36.0.0), a JDK and Python 3. Scenario 05 also needs NDK 28.2.13676358 installed.

```sh
bash scenarios/s01-default-release.sh   # creates ./app with flutter create
bash scenarios/s02-upload-key.sh
bash scenarios/s03-signing-breaks.sh
bash scenarios/s04-before-upload.sh
bash scenarios/s05-16kb.sh              # works in ../work16, outside this folder
```

Run them in order. If your SDK is not in `~/Library/Android/sdk`, set `ANDROID_HOME` first.

The keystore passwords in the scripts (`labstore123`, `labkey456`) are for this lab only. Never put real ones in a script.

## What each one shows

| Scenario | What happens | What it printed |
|---|---|---|
| 01 | Release build of the default template, no signing set up | Builds fine. Signed by `CN=Android Debug`. |
| 02 | Make an upload key with keytool, giving a separate key password | PKCS12 keystore. keytool warns and ignores the key password |
| 03 A | Flutter docs setup, `keyPassword` = the key password typed at keytool | `Given final block not properly padded` |
| 03 B | Same, but `keyPassword` = the store password | Builds, signed by the lab key |
| 03 C | Wrong alias | `No key with alias 'key' found in keystore` |
| 03 D | `storeFile` written relative to `android/` | Gradle looks in `android/app/`: `Keystore file not found` |
| 03 E | `key.properties` missing, docs setup | `null cannot be cast to non-null type kotlin.String` |
| 03 F | `key.properties` missing, fallback to debug key | Builds. Signed by `CN=Android Debug`. |
| 03 G | `key.properties` missing, strict setup | Fails on purpose with a clear message |
| 04 | Checks before upload: signer, versionCode, targetSdk, 16 KB alignment, .gitignore | All read with SDK tools, no extra downloads |
| 05 | One C library built with NDK 26, 27 and 28, then a 4 KB lib put into the app | Only NDK 28 gives 16 KB. `zipalign -P 16` passes the 4 KB lib anyway. |

The two worth remembering are 03 A (the docs setup fails, and the error says nothing about passwords) and 03 F (the build passes, and you only find out at upload).

## More

- The write-up: [My Flutter release build passed. Play Console said no.](https://deepboda.in/writing/flutter-release-debug-key)
- The free guide with every flowchart from this lab: [Play Store release guide](https://deepboda.in/shop/play-store-release)
