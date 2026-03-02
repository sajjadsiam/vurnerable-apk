#!/bin/bash
# Phase 5B — Sign Modified APK: InsecureBankv2
set -e

BASE="/mnt/d/vurnerable-apk/insecurebank"
OUT="$BASE/output/phase5_tamper"
UNSIGNED="$BASE/modified/insecurebank_modified_unsigned.apk"
ALIGNED="$BASE/modified/insecurebank_modified_aligned.apk"
SIGNED="$BASE/signed/insecurebank_modified_signed.apk"
KEYSTORE="$BASE/test_keystore.jks"

echo "======================================================"
echo " Phase 5B — Sign Modified APK"
echo " Target: InsecureBankv2"
echo "======================================================"

# --- Generate keystore if missing ---
if [ ! -f "$KEYSTORE" ]; then
    echo "[*] Generating test keystore..."
    keytool -genkeypair -v \
        -keystore "$KEYSTORE" \
        -alias test_key \
        -keyalg RSA \
        -keysize 2048 \
        -validity 10000 \
        -storepass testpass123 \
        -keypass testpass123 \
        -dname "CN=SecurityLab, OU=PenTest, O=Training, L=Lab, S=Lab, C=US" 2>&1
    echo "[+] Keystore generated: $KEYSTORE"
else
    echo "[+] Using existing keystore: $KEYSTORE"
fi

# --- zipalign ---
echo "[*] Running zipalign..."
zipalign -v -p 4 "$UNSIGNED" "$ALIGNED" 2>&1 | tail -3
echo "[+] zipalign complete: $ALIGNED"

# --- Sign with apksigner ---
echo "[*] Signing with apksigner (v1+v2+v3)..."
apksigner sign \
    --ks "$KEYSTORE" \
    --ks-pass pass:testpass123 \
    --key-pass pass:testpass123 \
    --ks-key-alias test_key \
    --out "$SIGNED" \
    "$ALIGNED" 2>&1
echo "[+] Signing complete: $SIGNED"

# --- Verify signature ---
echo "=== SIGNATURE VERIFICATION ===" > "$OUT/signature_verify.txt"
apksigner verify --verbose --print-certs "$SIGNED" >> "$OUT/signature_verify.txt" 2>&1
echo "" >> "$OUT/signature_verify.txt"
echo "=== ORIGINAL APK SIGNATURE ===" >> "$OUT/signature_verify.txt"
apksigner verify --verbose --print-certs "$BASE/apks/InsecureBankv2.apk" >> "$OUT/signature_verify.txt" 2>&1

echo ""
cat "$OUT/signature_verify.txt" | grep -E 'v[123] scheme|Signer|Verified'
ls -lh "$SIGNED"

echo ""
echo "======================================================"
echo " Phase 5B COMPLETE — Signed APK: $SIGNED"
echo "======================================================"
