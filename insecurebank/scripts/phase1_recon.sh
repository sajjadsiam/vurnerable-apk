#!/bin/bash
# Phase 1 — APK Recon & Fingerprinting: InsecureBankv2
set -e

BASE="/mnt/d/vurnerable-apk/insecurebank"
APK="$BASE/apks/InsecureBankv2.apk"
OUT="$BASE/output/phase1_recon"

echo "======================================================"
echo " Phase 1 — APK Recon & Fingerprinting"
echo " Target: InsecureBankv2.apk"
echo "======================================================"

# --- metadata ---
echo "=== METADATA ===" > "$OUT/metadata.txt"
aapt dump badging "$APK" >> "$OUT/metadata.txt" 2>&1
echo "" >> "$OUT/metadata.txt"
echo "=== FILE INFO ===" >> "$OUT/metadata.txt"
ls -lh "$APK" >> "$OUT/metadata.txt"
sha256sum "$APK" >> "$OUT/metadata.txt"
echo "[+] metadata.txt written"

# --- permissions ---
echo "=== ALL PERMISSIONS ===" > "$OUT/permissions_all.txt"
aapt dump permissions "$APK" >> "$OUT/permissions_all.txt" 2>&1
echo "[+] permissions_all.txt written"

# --- sdk info ---
echo "=== SDK INFO ===" > "$OUT/sdk_info.txt"
aapt dump badging "$APK" 2>/dev/null | grep -E 'sdkVersion|targetSdkVersion|platformBuildVersion' >> "$OUT/sdk_info.txt"
echo "[+] sdk_info.txt written"

# --- apktool decode ---
echo "[*] Running apktool decode..."
apktool d -f "$APK" -o "$BASE/decompiled/insecurebank_full" 2>&1
echo "[+] apktool decode complete"

# --- manifest ---
cp "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" "$OUT/AndroidManifest.xml"
echo "[+] AndroidManifest.xml copied"

# --- security flags ---
echo "=== SECURITY FLAGS ===" > "$OUT/security_flags.txt"
grep -E 'debuggable|allowBackup|networkSecurityConfig|usesCleartextTraffic|allowCleartext' \
    "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" >> "$OUT/security_flags.txt" 2>&1 || true
echo "[+] security_flags.txt written"

# --- exported components ---
echo "=== EXPORTED COMPONENTS ===" > "$OUT/exported_components.txt"
grep -E 'activity|service|receiver|provider' "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" \
    | grep -v '^$' >> "$OUT/exported_components.txt" 2>&1 || true
echo "" >> "$OUT/exported_components.txt"
echo "=== EXPLICITLY EXPORTED ===" >> "$OUT/exported_components.txt"
grep -E 'exported="true"' "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" >> "$OUT/exported_components.txt" 2>&1 || true
echo "[+] exported_components.txt written"

# --- certificate info ---
echo "=== CERTIFICATE INFO ===" > "$OUT/certificate_info.txt"
apksigner verify --verbose --print-certs "$APK" >> "$OUT/certificate_info.txt" 2>&1 || \
    keytool -printcert -jarfile "$APK" >> "$OUT/certificate_info.txt" 2>&1 || true
echo "[+] certificate_info.txt written"

# --- assets ---
echo "=== APK CONTENTS ===" > "$OUT/assets.txt"
unzip -l "$APK" >> "$OUT/assets.txt" 2>&1
echo "[+] assets.txt written"

echo ""
echo "======================================================"
echo " Phase 1 COMPLETE — output: $OUT"
echo "======================================================"
