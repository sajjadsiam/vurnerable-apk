#!/bin/bash
# Phase 5 — APK Modification: InsecureBankv2
set -e

BASE="/mnt/d/vurnerable-apk/insecurebank"
DECOMPILED="$BASE/decompiled/insecurebank_full"
OUT="$BASE/output/phase5_tamper"

echo "======================================================"
echo " Phase 5 — APK Modification / Tamper"
echo " Target: InsecureBankv2"
echo "======================================================"

# --- backup original manifest ---
cp "$DECOMPILED/AndroidManifest.xml" "$OUT/AndroidManifest.xml.bak"
echo "[+] Manifest backup saved"

# --- MOD 1: ensure debuggable=true ---
echo "[*] MOD 1: Verifying/enforcing android:debuggable=true..."
if grep -q 'android:debuggable="true"' "$DECOMPILED/AndroidManifest.xml"; then
    echo "[+] MOD 1: debuggable=true already present"
else
    sed -i 's/android:debuggable="false"/android:debuggable="true"/g' "$DECOMPILED/AndroidManifest.xml"
    grep -q 'android:debuggable' "$DECOMPILED/AndroidManifest.xml" || \
        sed -i 's/<application /<application android:debuggable="true" /' "$DECOMPILED/AndroidManifest.xml"
    echo "[+] MOD 1: debuggable=true injected"
fi

# --- MOD 2: ensure allowBackup=true ---
echo "[*] MOD 2: Verifying/enforcing android:allowBackup=true..."
if grep -q 'android:allowBackup="true"' "$DECOMPILED/AndroidManifest.xml"; then
    echo "[+] MOD 2: allowBackup=true already present"
else
    sed -i 's/android:allowBackup="false"/android:allowBackup="true"/g' "$DECOMPILED/AndroidManifest.xml"
    echo "[+] MOD 2: allowBackup=true enforced"
fi

# --- Generate manifest diff ---
diff "$OUT/AndroidManifest.xml.bak" "$DECOMPILED/AndroidManifest.xml" > "$OUT/manifest_changes.diff" 2>&1 || true
echo "[+] manifest_changes.diff created"

# --- MOD 3: Inject comment into LoginActivity.smali ---
echo "[*] MOD 3: Injecting analysis marker into LoginActivity.smali..."
LOGIN_SMALI="$DECOMPILED/smali/com/android/insecurebankv2/LoginActivity.smali"
if [ -f "$LOGIN_SMALI" ]; then
    cp "$LOGIN_SMALI" "$OUT/LoginActivity.smali.bak"
    # Inject comment at start of .method public onCreate
    sed -i '/\.method public onCreate/a\    # SECURITY_ANALYSIS_MARKER: Authentication bypass potential via exported component or direct intent' \
        "$LOGIN_SMALI" 2>/dev/null || true
    diff "$OUT/LoginActivity.smali.bak" "$LOGIN_SMALI" > "$OUT/login_bypass.diff" 2>&1 || true
    echo "[+] MOD 3: Comment injected into LoginActivity.smali"
else
    # Try alternate paths (multi-dex)
    ALT=$(find "$DECOMPILED" -name "LoginActivity.smali" 2>/dev/null | head -1)
    if [ -n "$ALT" ]; then
        cp "$ALT" "$OUT/LoginActivity.smali.bak"
        sed -i '/\.method public onCreate/a\    # SECURITY_ANALYSIS_MARKER: Authentication bypass potential' "$ALT" 2>/dev/null || true
        diff "$OUT/LoginActivity.smali.bak" "$ALT" > "$OUT/login_bypass.diff" 2>&1 || true
        echo "[+] MOD 3: Comment injected into $ALT"
    else
        echo "[-] MOD 3: LoginActivity.smali not found — skipping smali injection"
        touch "$OUT/login_bypass.diff"
    fi
fi

# --- MOD 4: Examine DoTransfer / crypto for hardcoded key insight ---
echo "[*] MOD 4: Locate crypto key usage in smali..."
echo "=== CRYPTO KEY USAGE ===" > "$OUT/crypto_analysis.txt"
DOCHANGE=$(find "$DECOMPILED" -name "DoChangePasswordActivity.smali" 2>/dev/null | head -1)
DOTRANSFER=$(find "$DECOMPILED" -name "DoTransferActivity.smali" 2>/dev/null | head -1)
[ -n "$DOCHANGE" ] && grep -n 'const-string\|AES\|DES\|encrypt\|decrypt\|key\|Key' "$DOCHANGE" >> "$OUT/crypto_analysis.txt" 2>/dev/null || true
[ -n "$DOTRANSFER" ] && grep -n 'const-string\|AES\|DES\|encrypt\|decrypt\|key\|Key' "$DOTRANSFER" >> "$OUT/crypto_analysis.txt" 2>/dev/null || true
echo "[+] crypto_analysis.txt written"

# --- Rebuild APK ---
echo "[*] Rebuilding APK with apktool..."
apktool b "$DECOMPILED" -o "$BASE/modified/insecurebank_modified_unsigned.apk" -f 2>&1
echo "[+] Rebuild complete: $BASE/modified/insecurebank_modified_unsigned.apk"
ls -lh "$BASE/modified/insecurebank_modified_unsigned.apk"

# --- Verify APK is valid ---
unzip -t "$BASE/modified/insecurebank_modified_unsigned.apk" 2>&1 | tail -3
echo "[+] APK integrity verified"

echo ""
echo "======================================================"
echo " Phase 5 COMPLETE — output: $OUT"
echo "======================================================"
