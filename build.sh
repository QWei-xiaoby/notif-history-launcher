#!/usr/bin/env bash
# 纯命令行构建，无 Gradle。依赖 Android SDK + JDK 17。
# 用法：ANDROID_SDK_ROOT=/path/to/sdk bash build.sh
set -euo pipefail

SDK="${ANDROID_SDK_ROOT:?需要设置 ANDROID_SDK_ROOT}"
BT="$SDK/build-tools/37.0.0"
JAR="$SDK/platforms/android-37.0/android.jar"
ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/app/build"

rm -rf "$OUT" && mkdir -p "$OUT/res/drawable" "$OUT/gen" "$OUT/classes" "$OUT/dex"

# 1. 生成 PNG launcher icon（Java 生成，不提交二进制）
javac -encoding UTF-8 -d "$OUT" "$ROOT/tools/GenIcon.java"
java -cp "$OUT" GenIcon "$OUT/res/drawable/ic_launcher.png"

# 2. 资源编译
"$BT/aapt2.exe" compile --dir "$OUT/res" -o "$OUT/compiled.flata"
"$BT/aapt2.exe" link -o "$OUT/base.apk" \
  -I "$JAR" \
  --manifest "$ROOT/AndroidManifest.xml" \
  --java "$OUT/gen" \
  -R "$OUT/compiled.flata" \
  --min-sdk-version 31 --target-sdk-version 37 \
  --version-code 5 --version-name 2.1

# 3. Java 编译 + DEX
javac -source 17 -target 17 -encoding UTF-8 -cp "$JAR" -d "$OUT/classes" \
  "$OUT/gen/com/local/notifhistorytile/R.java" \
  "$ROOT/app/src/main/java/com/local/notifhistorytile/MainActivity.java"
java -cp "$BT/lib/d8.jar" com.android.tools.r8.D8 \
  --lib "$JAR" --output "$OUT/dex" \
  "$OUT/classes/com/local/notifhistorytile/MainActivity.class"

# 4. 打包 + 对齐 + 签名
(cd "$OUT/dex" && jar uf "$OUT/base.apk" classes.dex)
"$BT/zipalign.exe" -p -f 4 "$OUT/base.apk" "$OUT/aligned.apk"

keytool -genkeypair -keystore "$OUT/debug.jks" \
  -storepass android -keypass android -alias debug \
  -dname "CN=Debug" -validity 10000 -keyalg RSA 2>/dev/null
java -jar "$BT/lib/apksigner.jar" sign \
  --ks "$OUT/debug.jks" --ks-pass pass:android --key-pass pass:android \
  "$OUT/aligned.apk"

cp "$OUT/aligned.apk" "$ROOT/app/release/notif-history-launcher-v2.1.apk"
echo "构建完成：$ROOT/app/release/notif-history-launcher-v2.1.apk"
