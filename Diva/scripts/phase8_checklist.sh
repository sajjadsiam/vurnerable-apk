#!/bin/bash
# ============================================================
# DIVA - Phase 8: Risk Assessment & Deliverables Checklist
# Target: DivaApplication.apk (jakhar.aseem.diva)
# ============================================================
cd /mnt/d/vurnerable-apk/diva
OUT="output/phase8_risk"
mkdir -p "$OUT"

# ----------------------------------------------------------------
# Risk Register
# ----------------------------------------------------------------
cat > "$OUT/risk_register.txt" << 'RISK'
================================================================================
RISK REGISTER — DIVA (Damn Insecure and Vulnerable App)
Package: jakhar.aseem.diva
Date: $(date)
================================================================================

ID   | Risk                              | Likelihood | Impact  | CWE/CVE       | Severity
-----|-----------------------------------|-----------|---------|---------------|----------
R01  | Hardcoded credentials in source   | HIGH      | CRITICAL| CWE-798       | CRITICAL
R02  | Insecure data storage (SharedPref)| HIGH      | HIGH    | CWE-312       | HIGH
R03  | Insecure data storage (SQLite)    | HIGH      | HIGH    | CWE-312       | HIGH
R04  | Insecure data storage (SD card)   | HIGH      | HIGH    | CWE-312       | HIGH
R05  | Insecure logging (Log.d/Log.e)    | HIGH      | MEDIUM  | CWE-532       | HIGH
R06  | Input validation / SQL Injection  | HIGH      | HIGH    | CWE-89        | CRITICAL
R07  | Insecure WebView (JS enabled)     | HIGH      | HIGH    | CWE-749       | HIGH
R08  | Cleartext network traffic         | HIGH      | HIGH    | CWE-319       | HIGH
R09  | android:debuggable=true           | MEDIUM    | CRITICAL| CWE-94        | CRITICAL
R10  | android:allowBackup=true          | HIGH      | HIGH    | CWE-312       | HIGH
R11  | No certificate pinning            | HIGH      | HIGH    | CWE-295       | HIGH
R12  | No root detection                 | HIGH      | HIGH    | CWE-693       | HIGH
R13  | No tamper detection               | HIGH      | HIGH    | CWE-693       | HIGH
R14  | No anti-debugging protection      | HIGH      | HIGH    | CWE-693       | HIGH
R15  | Insecure binary patching possible | HIGH      | CRITICAL| CWE-494       | CRITICAL
R16  | Exported components w/o auth      | HIGH      | HIGH    | CWE-926       | HIGH
R17  | Weak/no network security config   | HIGH      | HIGH    | CWE-319       | HIGH
R18  | v1-only signing (Janus vuln.)     | MEDIUM    | HIGH    | CVE-2017-13156| HIGH
R19  | Personally identifiable data leak | HIGH      | HIGH    | CWE-359       | HIGH
R20  | No ProGuard/R8 obfuscation        | MEDIUM    | MEDIUM  | CWE-656       | MEDIUM

REMEDIATION SUMMARY:
- R01: Move credentials to secure storage or server-side authentication
- R02-R04: Use EncryptedSharedPreferences / Android Keystore / avoid SD card for sensitive data  
- R05: Remove Log.* calls or use ProGuard to strip them in release builds
- R06: Use parameterized queries; validate all user input
- R07: Disable JavaScript unless required; restrict file access in WebView
- R08: Enforce HTTPS; add network_security_config.xml
- R09: Set android:debuggable="false" in production builds
- R10: Set android:allowBackup="false" or use BackupAgent with encryption
- R11: Implement certificate pinning (e.g., OkHttp CertificatePinner)
- R12-R14: Implement runtime security checks (RootBeer, anti-debug)
- R15: Implement code signing verification, use Play Integrity API
- R16: Remove unnecessary exported components; add proper permissions
- R17: Add network_security_config.xml; enforce cleartext traffic restrictions
- R18: Sign with v2/v3 scheme in production
- R19: Anonymize or encrypt all user data; implement data minimization
- R20: Enable ProGuard/R8 minification and obfuscation in release builds

OWASP Mobile Top 10 Coverage:
M1  - Improper Credential Usage        → R01, R03
M2  - Inadequate Supply Chain Security  → (N/A for training app)
M3  - Insecure Authentication          → R09, R14, R16
M4  - Insufficient Input/Output Val.   → R06, R07
M5  - Insecure Communication           → R08, R11, R17, R18
M6  - Inadequate Privacy Controls      → R02-R05, R19
M7  - Insufficient Binary Protections  → R09, R12-R15, R20
M8  - Security Misconfiguration        → R09, R10, R16, R17
M9  - Insecure Data Storage            → R02-R05, R10
M10 - Insufficient Cryptography        → (check phase2 insecure_crypto.txt)
RISK

# Replace date placeholder
sed -i "s/Date: \$(date)/Date: $(date)/" "$OUT/risk_register.txt"
echo "Risk register saved: $OUT/risk_register.txt"

# ----------------------------------------------------------------
# Deliverables Checklist
# ----------------------------------------------------------------
DELIVERABLES=(
  "decompiled/diva_full"
  "decompiled/diva_jadx"
  "decompiled/modified_jadx"
  "apks/DivaApplication.apk"
  "output/phase1_recon/AndroidManifest.xml"
  "output/phase1_recon/metadata.txt"
  "output/phase1_recon/exported_components.txt"
  "output/phase1_recon/certificate_info.txt"
  "output/phase1_recon/security_flags.txt"
  "output/phase1_recon/permissions_all.txt"
  "output/phase2_decompile/hardcoded_secrets.txt"
  "output/phase2_decompile/insecure_crypto.txt"
  "output/phase2_decompile/ssl_pinning.txt"
  "output/phase2_decompile/root_detection.txt"
  "output/phase2_decompile/data_storage.txt"
  "output/phase2_decompile/webview_risks.txt"
  "output/phase2_decompile/network_endpoints.txt"
  "output/phase3_malware/ioc_list.txt"
  "output/phase3_malware/malware_storage_leakage.txt"
  "output/phase3_malware/malware_network.txt"
  "output/phase4_automated/mobsfscan_results.json"
  "output/phase4_automated/apkleaks_results.json"
  "output/phase5_tamper/AndroidManifest.xml.bak"
  "output/phase5_tamper/manifest_changes.diff"
  "output/phase5_tamper/signature_verify.txt"
  "output/phase6_testing/bypass_comparison.txt"
  "output/phase6_testing/cert_comparison.txt"
  "output/phase7_architecture/security_controls.txt"
  "output/phase8_risk/risk_register.txt"
  "modified/diva_modified_unsigned.apk"
  "signed/diva_modified_signed.apk"
  "test_keystore.jks"
)

echo ""
echo "=== DELIVERABLES CHECKLIST ===" | tee "$OUT/deliverables_checklist.txt"
PASS=0; FAIL=0
for item in "${DELIVERABLES[@]}"; do
  if [ -e "$item" ]; then
    echo "[OK]      $item" | tee -a "$OUT/deliverables_checklist.txt"
    ((PASS++))
  else
    echo "[MISSING] $item" | tee -a "$OUT/deliverables_checklist.txt"
    ((FAIL++))
  fi
done
echo "" | tee -a "$OUT/deliverables_checklist.txt"
echo "Result: $PASS present, $FAIL missing" | tee -a "$OUT/deliverables_checklist.txt"

echo ""
echo "=== OUTPUT DIRECTORY TREE ==="
find output/ -type f | sort

echo ""
echo "=== FINAL SUMMARY ==="
echo "  APK:     $(ls -lh apks/DivaApplication.apk 2>/dev/null | awk '{print $5}')"
echo "  Package: jakhar.aseem.diva"
echo "  Phases:  1-8 complete"
echo "  Reports: output/"
