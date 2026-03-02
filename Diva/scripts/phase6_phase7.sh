#!/bin/bash
# ============================================================
# DIVA - Phase 6 + Phase 7: Verification & Architecture Review
# Target: DivaApplication.apk (jakhar.aseem.diva)
# ============================================================
BASE="/mnt/d/vurnerable-apk/diva"
OUT="$BASE/output"
JADX_SRC="$BASE/decompiled/diva_jadx/sources"
APP='jakhar/aseem/diva'

mkdir -p "$OUT/phase6_testing" "$OUT/phase7_architecture"

echo "============================================================"
echo " PHASE 6 — FUNCTIONAL TESTING (Static Verification)"
echo "============================================================"

echo ""
echo "[1] Comparing APK metadata — original vs modified"
echo "--- ORIGINAL ---" | tee "$OUT/phase6_testing/apk_comparison.txt"
aapt dump badging "$BASE/apks/DivaApplication.apk" 2>&1 | \
  grep -E "package|application-|debug|versionCode|targetSdk|allowBackup" | tee -a "$OUT/phase6_testing/apk_comparison.txt"
echo "" | tee -a "$OUT/phase6_testing/apk_comparison.txt"
echo "--- MODIFIED+SIGNED ---" | tee -a "$OUT/phase6_testing/apk_comparison.txt"
aapt dump badging "$BASE/signed/diva_modified_signed.apk" 2>&1 | \
  grep -E "package|application-|debug|versionCode|targetSdk|allowBackup" | tee -a "$OUT/phase6_testing/apk_comparison.txt"

echo ""
echo "[2] Verifying modifications in final signed APK..."
echo "--- JADX decompile of modified APK ---" | tee "$OUT/phase6_testing/tamper_verification.txt"
jadx -d "$BASE/decompiled/modified_jadx" -r --no-res "$BASE/signed/diva_modified_signed.apk" 2>&1 | tail -5
echo "" | tee -a "$OUT/phase6_testing/tamper_verification.txt"
echo "Checking HardcodeActivity in modified APK:" | tee -a "$OUT/phase6_testing/tamper_verification.txt"
grep -n 'TAMPERED\|patched\|SecurityLab' \
  "$BASE/decompiled/modified_jadx/sources/jakhar/aseem/diva/HardcodeActivity.java" 2>/dev/null | \
  tee -a "$OUT/phase6_testing/tamper_verification.txt" || echo "  (not found — check smali approach)" | tee -a "$OUT/phase6_testing/tamper_verification.txt"

echo ""
echo "[3] Comparing HardCodeActivity ORIGINAL vs MODIFIED..."
echo "=== ORIGINAL ===" | tee "$OUT/phase6_testing/bypass_comparison.txt"
cat "$JADX_SRC/$APP/HardcodeActivity.java" 2>/dev/null | head -50 | tee -a "$OUT/phase6_testing/bypass_comparison.txt"
echo "" | tee -a "$OUT/phase6_testing/bypass_comparison.txt"
echo "=== MODIFIED (smali diff) ===" | tee -a "$OUT/phase6_testing/bypass_comparison.txt"
cat "$OUT/phase5_tamper/hardcode_bypass.diff" 2>/dev/null | tee -a "$OUT/phase6_testing/bypass_comparison.txt"

echo ""
echo "[4] Signature certificate comparison..."
echo "--- ORIGINAL cert ---" | tee "$OUT/phase6_testing/cert_comparison.txt"
apksigner verify --verbose --print-certs "$BASE/apks/DivaApplication.apk" 2>&1 | \
  grep -E "Verifies|v1|v2|v3|DN:|SHA-256|algorithm" | tee -a "$OUT/phase6_testing/cert_comparison.txt"
echo "" | tee -a "$OUT/phase6_testing/cert_comparison.txt"
echo "--- MODIFIED cert ---" | tee -a "$OUT/phase6_testing/cert_comparison.txt"
apksigner verify --verbose --print-certs "$BASE/signed/diva_modified_signed.apk" 2>&1 | \
  grep -E "Verifies|v1|v2|v3|DN:|SHA-256|algorithm" | tee -a "$OUT/phase6_testing/cert_comparison.txt"

echo ""
echo "[5] Manifest comparison..."
diff "$OUT/phase5_tamper/AndroidManifest.xml.bak" "$BASE/decompiled/diva_full/AndroidManifest.xml" | \
  tee "$OUT/phase6_testing/manifest_diff.txt"

echo ""
echo "[6] Security flags comparison in signed APK..."
{
  echo "=== Original APK security flags (aapt) ==="
  aapt dump badging "$BASE/apks/DivaApplication.apk" 2>&1 | grep -E 'debuggable|backup|cleartext'
  echo ""
  echo "=== Modified+Signed APK security flags (aapt) ==="
  aapt dump badging "$BASE/signed/diva_modified_signed.apk" 2>&1 | grep -E 'debuggable|backup|cleartext'
} | tee "$OUT/phase6_testing/bypass_comparison.txt"

echo ""
echo "============================================================"
echo " PHASE 7 — SECURITY ARCHITECTURE REVIEW"
echo "============================================================"

ARCH="$OUT/phase7_architecture/security_controls.txt"
echo "Security Architecture Review — jakhar.aseem.diva (DIVA)" > "$ARCH"
echo "Date: $(date)" >> "$ARCH"
echo "==========================================================" >> "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 1. CODE OBFUSCATION ===" | tee -a "$ARCH"
echo "ProGuard/R8 enabled:" | tee -a "$ARCH"
grep -i "MinifyEnabled\|proguard\|shrink\|obfuscat" "$BASE/decompiled/diva_full/apktool.yml" 2>/dev/null | tee -a "$ARCH"
echo "Class names (checking for a/b/c pattern — short = obfuscated):" | tee -a "$ARCH"
find "$JADX_SRC/$APP" -name "*.java" | sed 's|.*/||' | sort | head -30 | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 2. CERTIFICATE PINNING ===" | tee -a "$ARCH"
grep -rn "CertificatePinner\|PublicKeyPin\|sha256/\|TrustManager\|checkServerTrusted" \
  "$JADX_SRC/$APP" 2>/dev/null | tee -a "$ARCH" || echo "  (none found)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 3. TAMPER DETECTION ===" | tee -a "$ARCH"
grep -rn "getPackageInfo\|signatures\|signatureCount\|hashCode.*apk\|tamper\|checksum\|integrity" \
  "$JADX_SRC/$APP" 2>/dev/null | tee -a "$ARCH" || echo "  (none found)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 4. PLAY INTEGRITY / SAFETYNET ===" | tee -a "$ARCH"
grep -rn "IntegrityManager\|RequestIntegrityToken\|SafetyNet\|Attestation\|nonce\|GoogleApiClient" \
  "$JADX_SRC/$APP" 2>/dev/null | tee -a "$ARCH" || echo "  (none found)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 5. ROOT DETECTION ===" | tee -a "$ARCH"
grep -rn "RootBeer\|isRooted\|/system/bin/su\|/system/xbin/su\|Build.TAGS\|test-keys\|Magisk\|busybox" \
  "$JADX_SRC/$APP" 2>/dev/null | tee -a "$ARCH" || echo "  (none found)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 6. ANTI-DEBUG ===" | tee -a "$ARCH"
grep -rn "Debug.isDebuggerConnected\|android.os.Debug\|BuildConfig.DEBUG\|ptrace\|JDWP" \
  "$JADX_SRC/$APP" 2>/dev/null | tee -a "$ARCH" || echo "  (none found)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 7. SECURE KEYSTORE ===" | tee -a "$ARCH"
grep -rn "KeyStore\|KeyGenerator\|KeyPairGenerator\|AndroidKeyStore\|SecretKey\|Cipher" \
  "$JADX_SRC/$APP" 2>/dev/null | tee -a "$ARCH" || echo "  (none found)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 8. NETWORK SECURITY CONFIG ===" | tee -a "$ARCH"
find "$BASE/decompiled/diva_full/res" -name "network_security_config.xml" 2>/dev/null | tee -a "$ARCH"
grep -rn "networkSecurityConfig\|android:networkSecurityConfig" \
  "$BASE/decompiled/diva_full/AndroidManifest.xml" 2>/dev/null | tee -a "$ARCH"
echo "(No entry = no network_security_config defined)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 9. ALLOWBACKUP ===" | tee -a "$ARCH"
grep "allowBackup" "$BASE/decompiled/diva_full/AndroidManifest.xml" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 10. EXPORTED COMPONENTS ===" | tee -a "$ARCH"
grep -E 'exported="true"|<activity|<service|<receiver|<provider' \
  "$BASE/decompiled/diva_full/AndroidManifest.xml" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 11. DIVA SPECIFIC CHALLENGES (OWASP top 10 mobile) ===" | tee -a "$ARCH"
{
  echo "--- Insecure Data Storage ---"
  find "$JADX_SRC/$APP" -name "*Storage*" -o -name "*storage*" 2>/dev/null
  echo ""
  echo "--- Insecure Logging ---"
  find "$JADX_SRC/$APP" -name "*Log*" -o -name "*log*" 2>/dev/null
  echo ""
  echo "--- Hardcoded Secrets ---"
  find "$JADX_SRC/$APP" -name "*Hard*" -o -name "*hard*" 2>/dev/null
  echo ""
  echo "--- Input Validation ---"
  find "$JADX_SRC/$APP" -name "*Input*" -o -name "*SQL*" -o -name "*Inject*" 2>/dev/null
  echo ""
  echo "--- Access Control ---"
  find "$JADX_SRC/$APP" -name "*Access*" -o -name "*auth*" -o -name "*Auth*" 2>/dev/null
} | tee -a "$ARCH"

echo ""
echo "Architecture review saved to: $ARCH"
echo ""
echo "Files generated:"
ls -lh "$OUT/phase6_testing/"
ls -lh "$OUT/phase7_architecture/"
echo "DONE"
