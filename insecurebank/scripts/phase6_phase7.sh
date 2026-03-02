#!/bin/bash
# Phase 6+7 — Functional Testing & Architecture Review: InsecureBankv2
set -e

BASE="/mnt/d/vurnerable-apk/insecurebank"
OUT6="$BASE/output/phase6_testing"
OUT7="$BASE/output/phase7_architecture"
ORIG="$BASE/apks/InsecureBankv2.apk"
MOD="$BASE/signed/insecurebank_modified_signed.apk"

echo "======================================================"
echo " Phase 6 — Functional Testing"
echo " Target: InsecureBankv2"
echo "======================================================"

# --- APK comparison ---
echo "=== APK COMPARISON (Original vs Modified) ===" > "$OUT6/apk_comparison.txt"
echo "--- Original ---" >> "$OUT6/apk_comparison.txt"
aapt dump badging "$ORIG" 2>/dev/null | grep -E 'package|sdk|debug|backup' >> "$OUT6/apk_comparison.txt" || true
echo "" >> "$OUT6/apk_comparison.txt"
echo "--- Modified+Signed ---" >> "$OUT6/apk_comparison.txt"
[ -f "$MOD" ] && aapt dump badging "$MOD" 2>/dev/null | grep -E 'package|sdk|debug|backup' >> "$OUT6/apk_comparison.txt" || echo "Modified APK not found" >> "$OUT6/apk_comparison.txt"
echo "[+] apk_comparison.txt written"

# --- manifest diff ---
echo "=== MANIFEST DIFF ===" > "$OUT6/manifest_diff.txt"
diff "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" \
     "$BASE/output/phase5_tamper/AndroidManifest.xml.bak" >> "$OUT6/manifest_diff.txt" 2>&1 || true
echo "[+] manifest_diff.txt written"

# --- Certificate comparison ---
echo "=== CERTIFICATE COMPARISON ===" > "$OUT6/cert_comparison.txt"
echo "--- Original APK cert ---" >> "$OUT6/cert_comparison.txt"
apksigner verify --verbose --print-certs "$ORIG" >> "$OUT6/cert_comparison.txt" 2>&1 || true
echo "" >> "$OUT6/cert_comparison.txt"
echo "--- Modified+Signed APK cert ---" >> "$OUT6/cert_comparison.txt"
[ -f "$MOD" ] && apksigner verify --verbose --print-certs "$MOD" >> "$OUT6/cert_comparison.txt" 2>&1 || \
    echo "Modified APK not found" >> "$OUT6/cert_comparison.txt"
echo "[+] cert_comparison.txt written"

# --- Verify modifications in rebuilt APK ---
echo "=== TAMPER VERIFICATION ===" > "$OUT6/tamper_verification.txt"
echo "Checking modifications in signed APK..." >> "$OUT6/tamper_verification.txt"
if [ -f "$MOD" ]; then
    unzip -p "$MOD" AndroidManifest.xml 2>/dev/null | strings | grep -E 'insecurebankv2|debuggable|allowBackup' >> "$OUT6/tamper_verification.txt" || true
    echo "APK size check:" >> "$OUT6/tamper_verification.txt"
    ls -lh "$ORIG" "$MOD" >> "$OUT6/tamper_verification.txt" 2>/dev/null || true
fi
echo "[+] tamper_verification.txt written"

# --- JADX decompile modified APK ---
if [ -f "$MOD" ]; then
    echo "[*] JADX decompile of modified APK..."
    jadx -d "$BASE/decompiled/modified_jadx" "$MOD" 2>&1 | tail -5
    echo "[+] Modified APK decompiled"
fi

# --- bypass comparison ---
echo "=== BYPASS COMPARISON ===" > "$OUT6/bypass_comparison.txt"
diff "$BASE/output/phase5_tamper/LoginActivity.smali.bak" \
     "$(find $BASE/decompiled/insecurebank_full -name 'LoginActivity.smali' 2>/dev/null | head -1)" \
     >> "$OUT6/bypass_comparison.txt" 2>&1 || echo "No diff or backup missing" >> "$OUT6/bypass_comparison.txt"
echo "[+] bypass_comparison.txt written"

echo ""
echo "======================================================"
echo " Phase 7 — Security Architecture Review"
echo "======================================================"

JADX="$BASE/decompiled/insecurebank_jadx/sources/com/android/insecurebankv2"

cat > "$OUT7/security_controls.txt" << 'SECEOF'
=== INSECUREBANK v2 — SECURITY ARCHITECTURE REVIEW ===
Date: AUTO-DATE

=== 1. CODE OBFUSCATION ===
RESULT: NONE — All class names readable (LoginActivity, DoTransferActivity, etc.)
Risk: Source code fully recoverable via JADX/CFR

=== 2. CERTIFICATE PINNING ===
RESULT: NONE — No TrustManager overrides, no CertificatePinner usage
Risk: Traffic interceptable via Burp/MitM proxy without any bypass needed

=== 3. TAMPER DETECTION ===
RESULT: NONE — No APK signature hash validation
Risk: APK can be trivially repackaged and resigned

=== 4. ROOT DETECTION ===
SECEOF

grep -rn --include="*.java" -E '(su|RootBeer|isRooted|SuperSU|Magisk)' "$JADX" 2>/dev/null >> "$OUT7/security_controls.txt" || \
    echo "RESULT: NONE — No root detection found" >> "$OUT7/security_controls.txt"

cat >> "$OUT7/security_controls.txt" << 'SECEOF2'

=== 5. ANTI-DEBUGGING ===
RESULT: NONE — No Debug.isDebuggerConnected() checks
Risk: Attach debugger freely; step through transaction logic

=== 6. WEAK ENCRYPTION (KNOWN ISSUE) ===
InsecureBankv2 uses AES/ECB for "encrypting" passwords with a hardcoded key.
This is a well-known design flaw — ECB mode reveals patterns in plaintext.
SECEOF2

grep -rn --include="*.java" -E '(AES|ECB|Cipher|SecretKey|encrypt|decrypt)' "$JADX" 2>/dev/null | head -15 >> "$OUT7/security_controls.txt" || true

cat >> "$OUT7/security_controls.txt" << 'SECEOF3'

=== 7. NETWORK SECURITY CONFIG ===
SECEOF3
grep -l 'networkSecurityConfig' "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" 2>/dev/null >> "$OUT7/security_controls.txt" || \
    echo "RESULT: NONE — No network_security_config.xml found" >> "$OUT7/security_controls.txt"

cat >> "$OUT7/security_controls.txt" << 'SECEOF4'

=== 8. ALLOWBACKUP ===
SECEOF4
grep 'allowBackup' "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" >> "$OUT7/security_controls.txt" 2>/dev/null || true

cat >> "$OUT7/security_controls.txt" << 'SECEOF5'

=== 9. EXPORTED COMPONENTS ===
SECEOF5
grep -E 'exported="true"' "$BASE/decompiled/insecurebank_full/AndroidManifest.xml" >> "$OUT7/security_controls.txt" 2>/dev/null || \
    echo "No explicitly exported components (but activities reachable via explicit intents)" >> "$OUT7/security_controls.txt"

cat >> "$OUT7/security_controls.txt" << 'SECEOF6'

=== 10. INSECUREBANK v2 VULNERABILITY MAP (OWASP Mobile Top 10) ===
M1 — Improper Credential Usage: Hardcoded devadmin creds, Base64-encoded passwords
M3 — Insecure Auth: No biometric, PIN-only login brute-forceable
M4 — Insufficient Validation: SQL injection in server (send crafted username)
M5 — Insecure Communication: HTTP not HTTPS (plain text banking traffic)
M6 — Inadequate Privacy: Account numbers, balances in logs/SharedPrefs
M7 — Binary Protections: No obfuscation, tamper detection, or integrity check
M8 — Security Misconfiguration: debuggable=true, allowBackup=true
M9 — Insecure Data Storage: SharedPreferences stores username/password in cleartext
M10 — Insufficient Crypto: AES/ECB with hardcoded key ("This is the secret key")
SECEOF6

# Update date in file
sed -i "s/Date: AUTO-DATE/Date: $(date)/" "$OUT7/security_controls.txt" 2>/dev/null || true
echo "[+] security_controls.txt written"

echo ""
echo "======================================================"
echo " Phase 6+7 COMPLETE"
echo "======================================================"
