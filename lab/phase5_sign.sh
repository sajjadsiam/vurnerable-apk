#!/bin/bash
# Phase 5 — Sign modified APK
BASE="/mnt/d/apk/lab"
OUT="$BASE/output/phase5_tamper"
mkdir -p "$OUT"

echo "====================================================="
echo "PHASE 5 — Sign Modified APK"
echo "====================================================="

# Step 1: generate test keystore
echo ""
echo "[1] Generating test keystore..."
cd "$BASE"

if [ -f test_keystore.jks ]; then
    echo "  Keystore already exists, skipping generation."
else
    keytool -genkey -v \
      -keystore test_keystore.jks \
      -alias test_key \
      -keyalg RSA \
      -keysize 2048 \
      -validity 365 \
      -storepass testpass123 \
      -keypass testpass123 \
      -dname "CN=SecurityLab,OU=PenTest,O=Training,L=City,ST=State,C=US" 2>&1
fi
ls -lh test_keystore.jks

# Step 2: zipalign
echo ""
echo "[2] Zipaligning..."
zipalign -v 4 \
  modified/target_modified_unsigned.apk \
  modified/target_modified_aligned.apk 2>&1 | tail -3
ls -lh modified/target_modified_aligned.apk
echo "  [OK] Zipaligned"

# Step 3: sign with apksigner
echo ""
echo "[3] Signing with apksigner (v1+v2 schemes)..."
apksigner sign \
  --ks test_keystore.jks \
  --ks-pass pass:testpass123 \
  --key-pass pass:testpass123 \
  --ks-key-alias test_key \
  --out signed/target_modified_signed.apk \
  modified/target_modified_aligned.apk 2>&1
echo "  [OK] Signed"
ls -lh signed/target_modified_signed.apk

# Step 4: verify signature
echo ""
echo "[4] Verifying signature..."
apksigner verify --verbose --print-certs signed/target_modified_signed.apk 2>&1 | tee "$OUT/signature_verify.txt"

# Step 5: compare original vs modified
echo ""
echo "[5] File size comparison:"
echo -n "  Original:       "
ls -lh apks/target.apk | awk '{print $5, $9}'
echo -n "  Modified+Signed: "
ls -lh signed/target_modified_signed.apk | awk '{print $5, $9}'

# Step 6: confirm debuggable=false in rebuilt manifest
echo ""
echo "[6] Confirming modifications in final APK..."
echo "  Checking debuggable flag via aapt:"
aapt dump badging signed/target_modified_signed.apk 2>&1 | grep -E "debuggable|application-debuggable" || echo "  (no debuggable line in aapt output — flag is false/removed)"

# Step 7: quick smali check via unzip
echo ""
echo "  Extracting classes.dex to verify PIN bypass..."
TMP=$(mktemp -d)
unzip -q signed/target_modified_signed.apk classes.dex -d "$TMP"
dexdump "$TMP/classes.dex" 2>/dev/null | grep -A5 "checkPinResult" | head -20 || echo "  (dexdump not available - verify manually)"
rm -rf "$TMP"

echo ""
echo "====================================================="
echo "Phase 5 Complete!"
echo "  Modified APK: signed/target_modified_signed.apk"
echo "====================================================="
