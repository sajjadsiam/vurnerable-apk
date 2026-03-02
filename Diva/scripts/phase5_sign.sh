#!/bin/bash
# ============================================================
# DIVA - Phase 5B: Sign Modified APK
# Target: diva_modified_unsigned.apk
# ============================================================
BASE="/mnt/d/vurnerable-apk/diva"
OUT="$BASE/output/phase5_tamper"
mkdir -p "$OUT"

echo "============================================================"
echo " PHASE 5B — SIGN MODIFIED APK"
echo "============================================================"

cd "$BASE"

# Step 1: generate test keystore
echo ""
echo "[1] Generating test keystore..."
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
  modified/diva_modified_unsigned.apk \
  modified/diva_modified_aligned.apk 2>&1 | tail -5
ls -lh modified/diva_modified_aligned.apk 2>/dev/null
echo "  [OK] Zipaligned"

# Step 3: sign with apksigner
echo ""
echo "[3] Signing with apksigner (v1+v2 schemes)..."
apksigner sign \
  --ks test_keystore.jks \
  --ks-pass pass:testpass123 \
  --key-pass pass:testpass123 \
  --ks-key-alias test_key \
  --out signed/diva_modified_signed.apk \
  modified/diva_modified_aligned.apk 2>&1
echo "  [OK] Signed"
ls -lh signed/diva_modified_signed.apk 2>/dev/null

# Step 4: verify signature
echo ""
echo "[4] Verifying signature..."
apksigner verify --verbose --print-certs signed/diva_modified_signed.apk 2>&1 | tee "$OUT/signature_verify.txt"

# Step 5: compare original vs modified
echo ""
echo "[5] File size comparison:"
echo -n "  Original:        "
ls -lh apks/DivaApplication.apk | awk '{print $5, $9}'
echo -n "  Modified+Signed: "
ls -lh signed/diva_modified_signed.apk 2>/dev/null | awk '{print $5, $9}'

# Step 6: confirm debuggable in rebuilt APK
echo ""
echo "[6] Confirming modifications in final APK..."
echo "  Checking debuggable flag via aapt:"
aapt dump badging signed/diva_modified_signed.apk 2>&1 | grep -E "debuggable|application-debuggable" \
  || echo "  (no debuggable line — check manifest)"

echo ""
echo "[7] Checking allowBackup in final APK via aapt:"
aapt dump badging signed/diva_modified_signed.apk 2>&1 | grep -E "allowBackup" \
  || echo "  (not in aapt output — check manifest)"

echo ""
echo "============================================================"
echo " Phase 5B (Signing) Complete."
echo " Final APK: $BASE/signed/diva_modified_signed.apk"
echo "============================================================"
