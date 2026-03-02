#!/bin/bash
export PATH=/opt/mobsf-env/bin:$PATH

SOURCES="/mnt/d/apk/lab/decompiled/target_jadx/sources/"
APK="/mnt/d/apk/lab/apks/target.apk"
OUT="/mnt/d/apk/lab/output/phase4_automated"

mkdir -p "$OUT"

echo "[*] Running mobsfscan on JADX sources..."
/opt/mobsf-env/bin/mobsfscan "$SOURCES" --json -o "$OUT/mobsfscan_results.json" 2>&1
echo "[*] mobsfscan exit: $?"

echo ""
echo "[*] Running apkleaks on APK..."
/opt/mobsf-env/bin/apkleaks -f "$APK" -o "$OUT/apkleaks_results.json" --json 2>&1
echo "[*] apkleaks exit: $?"

echo ""
echo "[*] Files in output:"
ls -lh "$OUT/"
echo "[DONE]"
