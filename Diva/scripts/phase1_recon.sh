#!/bin/bash
# ============================================================
# DIVA - Phase 1: APK Recon & Fingerprinting
# Target: DivaApplication.apk (jakhar.aseem.diva)
# ============================================================
BASE="/mnt/d/vurnerable-apk/diva"
APK="$BASE/apks/DivaApplication.apk"
OUT="$BASE/output/phase1_recon"
DECOMPILED="$BASE/decompiled/diva_full"

mkdir -p "$OUT"

echo "============================================================"
echo " PHASE 1 — APK RECON & FINGERPRINTING"
echo " Target: DivaApplication.apk"
echo "============================================================"

echo ""
echo "=== [1] APK Metadata ===" | tee "$OUT/metadata.txt"
aapt dump badging "$APK" 2>&1 | tee -a "$OUT/metadata.txt"

echo ""
echo "=== [2] Permissions ===" | tee "$OUT/permissions_all.txt"
aapt dump permissions "$APK" 2>&1 | tee -a "$OUT/permissions_all.txt"

echo ""
echo "=== [3] SDK Info ===" | tee "$OUT/sdk_info.txt"
aapt dump badging "$APK" 2>&1 | grep -E 'sdkVersion|targetSdkVersion|platformBuildVersionName' | tee -a "$OUT/sdk_info.txt"

echo ""
echo "=== [4] Decoding APK with apktool ===" 
apktool d "$APK" -o "$DECOMPILED" -f 2>&1
echo "Decode exit: $?"

echo ""
echo "=== [5] Copying AndroidManifest.xml ===" 
cp "$DECOMPILED/AndroidManifest.xml" "$OUT/AndroidManifest.xml" 2>/dev/null
echo "Saved to $OUT/AndroidManifest.xml"

echo ""
echo "=== [6] Security Flags ===" | tee "$OUT/security_flags.txt"
echo "--- debuggable / allowBackup / usesCleartextTraffic / networkSecurityConfig ---" | tee -a "$OUT/security_flags.txt"
grep -E 'android:debuggable|android:allowBackup|android:usesCleartextTraffic|android:networkSecurityConfig|android:extractNativeLibs' \
  "$DECOMPILED/AndroidManifest.xml" 2>/dev/null | tee -a "$OUT/security_flags.txt"

echo ""
echo "=== [7] Exported Components ===" | tee "$OUT/exported_components.txt"
grep -n 'exported="true"' "$DECOMPILED/AndroidManifest.xml" 2>/dev/null | tee -a "$OUT/exported_components.txt"
echo "" | tee -a "$OUT/exported_components.txt"
echo "--- All activities / services / receivers / providers ---" | tee -a "$OUT/exported_components.txt"
grep -n -E '<activity|<service|<receiver|<provider' "$DECOMPILED/AndroidManifest.xml" 2>/dev/null | tee -a "$OUT/exported_components.txt"

echo ""
echo "=== [8] Certificate Info ===" | tee "$OUT/certificate_info.txt"
apksigner verify --verbose --print-certs "$APK" 2>&1 | tee -a "$OUT/certificate_info.txt"

echo ""
echo "=== [9] JAR signing (v1) ===" | tee -a "$OUT/certificate_info.txt"
jarsigner -verify -verbose -certs "$APK" 2>&1 | head -20 | tee -a "$OUT/certificate_info.txt"

echo ""
echo "=== [10] File metadata ===" | tee -a "$OUT/metadata.txt"
echo "" | tee -a "$OUT/metadata.txt"
echo "--- file command ---" | tee -a "$OUT/metadata.txt"
file "$APK" | tee -a "$OUT/metadata.txt"
echo "--- size ---" | tee -a "$OUT/metadata.txt"
ls -lh "$APK" | tee -a "$OUT/metadata.txt"
echo "--- SHA256 ---" | tee -a "$OUT/metadata.txt"
sha256sum "$APK" | tee -a "$OUT/metadata.txt"
echo "--- MD5 ---" | tee -a "$OUT/metadata.txt"
md5sum "$APK" | tee -a "$OUT/metadata.txt"

echo ""
echo "=== [11] APK Contents ===" | tee "$OUT/assets.txt"
unzip -l "$APK" 2>/dev/null | tee "$OUT/assets.txt"

echo ""
echo "=== [12] Native Libraries ===" 
echo "--- .so files ---"
unzip -l "$APK" 2>/dev/null | grep '\.so$'

echo ""
echo "=== [13] Assets & raw files ===" 
unzip -l "$APK" 2>/dev/null | grep -E 'assets/|raw/'

echo ""
echo "============================================================"
echo " Phase 1 Complete. Files in: $OUT"
echo "============================================================"
ls -lh "$OUT/"
