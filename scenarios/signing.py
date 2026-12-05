#!/usr/bin/env python3
"""Write one of three signing setups into the lab app's build.gradle.kts.
usage: signing.py docs|fallback|strict"""
import os, sys

LAB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
tpl = open(os.path.join(LAB, "scenarios", "template.build.gradle.kts")).read()
mode = sys.argv[1]

head = '''import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

'''

# Flutter's documented pattern (docs.flutter.dev/deployment/android)
docs_cfg = '''    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

'''
docs_rel = 'signingConfig = signingConfigs.getByName("release")'

# The pattern many real apps use: if the file is missing, quietly use the debug key
fb_cfg = '''    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

'''
fb_rel = '''signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }'''

# Strict: a release build without the key stops with a clear message
strict_head = head + '''val wantsRelease = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
if (wantsRelease && !keystorePropertiesFile.exists()) {
    throw GradleException("android/key.properties is missing. Refusing to build a release signed with the debug key.")
}

'''

cfg = {"docs": docs_cfg, "fallback": fb_cfg, "strict": docs_cfg}[mode]
rel = {"docs": docs_rel, "fallback": fb_rel, "strict": docs_rel}[mode]
top = strict_head if mode == "strict" else head

out = tpl.replace("android {\n", "android {\n" + cfg, 1)
out = out.replace('''            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")''', "            " + rel)
out = out.replace('}\n\nandroid {', '}\n\n' + top + 'android {', 1)
open(os.path.join(LAB, "app", "android", "app", "build.gradle.kts"), "w").write(out)
print("signing mode:", mode)
