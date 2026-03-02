#!/bin/bash
# Phase 6 + Phase 7 — Verification, Tamper Evidence & Security Architecture Review
BASE="/mnt/d/apk/lab"
OUT="$BASE/output"
JADX_SRC="$BASE/decompiled/target_jadx/sources"
SMALI="$BASE/decompiled/target_full/smali/com/mwr/example/sieve"

mkdir -p "$OUT/phase6_testing" "$OUT/phase7_architecture"

echo "========================================================================="
echo "PHASE 6 — Functional Testing (Static Verification of Modified APK)"
echo "========================================================================="

echo ""
echo "[1] Comparing APK metadata — original vs modified"
echo "--- ORIGINAL ---" | tee "$OUT/phase6_testing/apk_comparison.txt"
aapt dump badging "$BASE/apks/target.apk" 2>&1 | grep -E "package|application-|debug|versionCode|targetSdk" | tee -a "$OUT/phase6_testing/apk_comparison.txt"
echo "" | tee -a "$OUT/phase6_testing/apk_comparison.txt"
echo "--- MODIFIED+SIGNED ---" | tee -a "$OUT/phase6_testing/apk_comparison.txt"
aapt dump badging "$BASE/signed/target_modified_signed.apk" 2>&1 | grep -E "package|application-|debug|versionCode|targetSdk" | tee -a "$OUT/phase6_testing/apk_comparison.txt"

echo ""
echo "[2] Verifying PIN bypass is present in final signed APK DEX..."
echo "--- JADX decompile of modified APK ---" | tee "$OUT/phase6_testing/tamper_verification.txt"
jadx -d "$BASE/decompiled/modified_jadx" -r --no-res "$BASE/signed/target_modified_signed.apk" 2>&1 | tail -3
echo "" | tee -a "$OUT/phase6_testing/tamper_verification.txt"
echo "checkPinResult in modified APK:" | tee -a "$OUT/phase6_testing/tamper_verification.txt"
grep -A 12 "checkPinResult" "$BASE/decompiled/modified_jadx/sources/com/mwr/example/sieve/ShortLoginActivity.java" 2>/dev/null | tee -a "$OUT/phase6_testing/tamper_verification.txt"

echo ""
echo "[3] Comparing checkPinResult ORIGINAL vs MODIFIED (Java)..."
echo "=== ORIGINAL ===" | tee "$OUT/phase6_testing/bypass_comparison.txt"
grep -A 12 "checkPinResult" "$JADX_SRC/com/mwr/example/sieve/ShortLoginActivity.java" 2>/dev/null | tee -a "$OUT/phase6_testing/bypass_comparison.txt"
echo "" | tee -a "$OUT/phase6_testing/bypass_comparison.txt"
echo "=== MODIFIED ===" | tee -a "$OUT/phase6_testing/bypass_comparison.txt"
grep -A 12 "checkPinResult" "$BASE/decompiled/modified_jadx/sources/com/mwr/example/sieve/ShortLoginActivity.java" 2>/dev/null | tee -a "$OUT/phase6_testing/bypass_comparison.txt"

echo ""
echo "[4] Signature certificate comparison..."
echo "--- ORIGINAL cert ---" | tee "$OUT/phase6_testing/cert_comparison.txt"
apksigner verify --verbose --print-certs "$BASE/apks/target.apk" 2>&1 | grep -E "Verifies|v1|v2|v3|DN:|SHA-256|algorithm" | tee -a "$OUT/phase6_testing/cert_comparison.txt"
echo "" | tee -a "$OUT/phase6_testing/cert_comparison.txt"
echo "--- MODIFIED cert ---" | tee -a "$OUT/phase6_testing/cert_comparison.txt"
apksigner verify --verbose --print-certs "$BASE/signed/target_modified_signed.apk" 2>&1 | grep -E "Verifies|v1|v2|v3|DN:|SHA-256|algorithm" | tee -a "$OUT/phase6_testing/cert_comparison.txt"

echo ""
echo "[5] Manifest comparison..."
echo "ORIGINAL debuggable:"
grep -o 'android:debuggable="[^"]*"' "$OUT/phase5_tamper/AndroidManifest.xml.bak"
echo "MODIFIED debuggable:"
grep -o 'android:debuggable="[^"]*"' "$BASE/decompiled/target_full/AndroidManifest.xml"
diff "$OUT/phase5_tamper/AndroidManifest.xml.bak" "$BASE/decompiled/target_full/AndroidManifest.xml" | tee "$OUT/phase6_testing/manifest_diff.txt"

echo ""
echo "========================================================================="
echo "PHASE 7 — Security Architecture Review"
echo "========================================================================="

ARCH="$OUT/phase7_architecture/security_controls.txt"
echo "Security Architecture Review — com.mwr.example.sieve" > "$ARCH"
echo "Date: $(date)" >> "$ARCH"
echo "==========================================================" >> "$ARCH"

echo ""
echo "[1] Obfuscation / ProGuard / R8..."
echo "" | tee -a "$ARCH"
echo "=== 1. CODE OBFUSCATION ===" | tee -a "$ARCH"
echo "ProGuard/R8 enabled:" | tee -a "$ARCH"
grep -i "MinifyEnabled\|proguard\|shrink\|obfuscat" "$BASE/decompiled/target_full/apktool.yml" 2>/dev/null | tee -a "$ARCH"
echo "Class names (checking for a/b/c pattern — short = obfuscated):" | tee -a "$ARCH"
find "$JADX_SRC" -name "*.java" | sed 's|.*/||' | sort | head -20 | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 2. CERTIFICATE PINNING ===" | tee -a "$ARCH"
grep -rn "CertificatePinner\|PublicKeyPin\|sha256/\|TrustManager\|checkServerTrusted" \
  "$JADX_SRC" 2>/dev/null | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 3. TAMPER DETECTION ===" | tee -a "$ARCH"
grep -rn "getPackageInfo\|signatures\|signatureCount\|hashCode.*apk\|tamper\|checksum\|integrity" \
  "$JADX_SRC" 2>/dev/null | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 4. PLAY INTEGRITY / SAFETYNET ===" | tee -a "$ARCH"
grep -rn "IntegrityManager\|RequestIntegrityToken\|SafetyNet\|Attestation\|nonce\|GoogleApiClient" \
  "$JADX_SRC" 2>/dev/null | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 5. ROOT DETECTION ===" | tee -a "$ARCH"
grep -rn "RootBeer\|isRooted\|/system/bin/su\|/system/xbin/su\|Build.TAGS\|test-keys\|Magisk\|busybox" \
  "$JADX_SRC" 2>/dev/null | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 6. ANTI-DEBUG ===" | tee -a "$ARCH"
grep -rn "Debug.isDebuggerConnected\|android.os.Debug\|BuildConfig.DEBUG\|ptrace\|JDWP" \
  "$JADX_SRC" 2>/dev/null | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 7. SECURE KEYSTORE ===" | tee -a "$ARCH"
grep -rn "KeyStore\|KeyGenerator\|KeyPairGenerator\|AndroidKeyStore\|SecretKey\|Cipher" \
  "$JADX_SRC/com/mwr/example/sieve" 2>/dev/null | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 8. NETWORK SECURITY CONFIG ===" | tee -a "$ARCH"
find "$BASE/decompiled/target_full/res" -name "network_security_config.xml" 2>/dev/null
grep -rn "networkSecurityConfig\|android:networkSecurityConfig" \
  "$BASE/decompiled/target_full/AndroidManifest.xml" 2>/dev/null | tee -a "$ARCH"
echo "(No entry = no network_security_config defined)" | tee -a "$ARCH"

echo "" | tee -a "$ARCH"
echo "=== 9. ALLOWBACKUP ===" | tee -a "$ARCH"
grep "allowBackup" "$BASE/decompiled/target_full/AndroidManifest.xml" | tee -a "$ARCH"

echo ""
echo "Architecture review saved to: $ARCH"
echo ""
echo "Files generated:"
ls -lh "$OUT/phase6_testing/"
ls -lh "$OUT/phase7_architecture/"
echo "DONE"
