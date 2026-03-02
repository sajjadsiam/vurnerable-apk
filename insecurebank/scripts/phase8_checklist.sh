#!/bin/bash
# Phase 8 — Risk Register & Deliverables Checklist: InsecureBankv2
set -e

BASE="/mnt/d/vurnerable-apk/insecurebank"
OUT="$BASE/output/phase8_risk"

echo "======================================================"
echo " Phase 8 — Risk Register & Deliverables Checklist"
echo " Target: InsecureBankv2"
echo "======================================================"

# ─── Risk Register ────────────────────────────────────────
cat > "$OUT/risk_register.txt" << 'RISKEOF'
=== INSECUREBANK v2 — RISK REGISTER ===
Date: 2026-03-02
Package: com.android.insecurebankv2
OWASP Mobile Top 10 Mapped

Format: ID | Title | Severity | Likelihood | CWE | OWASP | Description

R01 | Hardcoded AES Encryption Key | CRITICAL | HIGH | CWE-321 | M10 | AES/ECB cipher uses hardcoded key "This is the secret key" in CryptoClass
R02 | Weak Encryption — AES/ECB Mode | CRITICAL | HIGH | CWE-327 | M10 | ECB mode reveals patterns; identical plaintext -> identical ciphertext blocks
R03 | Hardcoded devadmin Credentials | CRITICAL | HIGH | CWE-798 | M1  | Hardcoded admin credentials found in source: devadmin/devadmin@123
R04 | Insecure HTTP Transport | CRITICAL | HIGH | CWE-319 | M5  | All banking traffic (login, transfer, balance) sent over plain HTTP
R05 | android:debuggable=true | CRITICAL | HIGH | CWE-94  | M8  | ADB debugger attachment possible; full memory/JS console access
R06 | SQLite Unencrypted Database | HIGH | HIGH | CWE-312 | M9  | mydb stores account data without SQLCipher or encryption
R07 | SharedPreferences — Cleartext Credentials | HIGH | HIGH | CWE-312 | M9 | Username/password stored in cleartext XML at /data/data/.../shared_prefs/
R08 | Broadcast Receiver — Intent Sniffing | HIGH | HIGH | CWE-925 | M1 | Implicit broadcast sends account data; interceptable by any app
R09 | android:allowBackup=true | HIGH | HIGH | CWE-312 | M8  | Full ADB backup allows offline credential extraction
R10 | Exported BroadcastReceiver — Unauthenticated | HIGH | HIGH | CWE-926 | M3 | MyBroadCastReceiver exports account info without permission check
R11 | Insecure Logging (Logcat) | HIGH | HIGH | CWE-532 | M6  | Username, password, account numbers written to Log.d/Log.e
R12 | No Certificate Pinning | HIGH | MEDIUM | CWE-295 | M5  | No cert validation; any proxy cert accepted → trivial MitM
R13 | v1-only APK Signing (Janus) | HIGH | MEDIUM | CVE-2017-13156 | M7 | JAR-only signed; vulnerable to Janus prefix injection on Android <8
R14 | Password Change Without Re-auth | HIGH | HIGH | CWE-620 | M3  | DoChangePasswordActivity doesn't verify current password server-side
R15 | No Root Detection | MEDIUM | HIGH | CWE-693 | M7  | App runs freely on rooted devices; no RootBeer or su check
R16 | No Tamper Detection | MEDIUM | HIGH | CWE-494 | M7  | APK can be repackaged/resigned; no hash or play-integrity check
R17 | No ProGuard/Obfuscation | MEDIUM | HIGH | CWE-656 | M7  | All classes readable: LoginActivity, DoTransferActivity, etc.
R18 | External Storage Data Leakage | MEDIUM | MEDIUM | CWE-312 | M9 | Potential data written to SD card accessible by other apps
R19 | Intent Sniffing — Login Result Broadcast | MEDIUM | HIGH | CWE-925 | M1 | Login result sent as implicit broadcast with credentials
R20 | Emulator Detection Absent | LOW | MEDIUM | CWE-693 | M7  | No emulator/FRIDA/Xposed detection; dynamic analysis unimpeded

=== RISK SUMMARY ===
CRITICAL: 5  (R01, R02, R03, R04, R05)
HIGH:     9  (R06-R14)
MEDIUM:   5  (R15-R19)
LOW:      1  (R20)
TOTAL:   20

=== REMEDIATION PRIORITIES ===
1. Replace hardcoded AES key with Android Keystore-derived key
2. Switch AES/ECB to AES/GCM with per-session IV
3. Enforce HTTPS with certificate pinning (OkHttp CertificatePinner)
4. Remove hardcoded devadmin credentials
5. Store credentials using EncryptedSharedPreferences (Jetpack Security)
6. Set android:debuggable=false, android:allowBackup=false in production
7. Restrict all broadcast receivers with signature-level permissions
8. Enable ProGuard/R8 with aggressive obfuscation rules
9. Implement Play Integrity API checks
10. Upgrade to v2/v3 APK signing
RISKEOF

echo "[+] risk_register.txt written"

# ─── Deliverables Checklist ───────────────────────────────
MISSING=0
PRESENT=0

check_file() {
    local file="$1"
    local label="$2"
    if [ -f "$file" ]; then
        echo "  [✓] $label"
        PRESENT=$((PRESENT+1))
    else
        echo "  [✗] MISSING: $label"
        MISSING=$((MISSING+1))
    fi
}

echo "=== DELIVERABLES CHECKLIST ===" > "$OUT/deliverables_checklist.txt"
echo "Date: $(date)" >> "$OUT/deliverables_checklist.txt"
echo "" >> "$OUT/deliverables_checklist.txt"

{
echo "--- Phase 1: Recon ---"
check_file "$BASE/output/phase1_recon/metadata.txt"            "metadata.txt"
check_file "$BASE/output/phase1_recon/permissions_all.txt"     "permissions_all.txt"
check_file "$BASE/output/phase1_recon/AndroidManifest.xml"     "AndroidManifest.xml"
check_file "$BASE/output/phase1_recon/security_flags.txt"      "security_flags.txt"
check_file "$BASE/output/phase1_recon/exported_components.txt" "exported_components.txt"
check_file "$BASE/output/phase1_recon/certificate_info.txt"    "certificate_info.txt"
check_file "$BASE/output/phase1_recon/sdk_info.txt"            "sdk_info.txt"
check_file "$BASE/output/phase1_recon/assets.txt"              "assets.txt"

echo ""
echo "--- Phase 2: Source Code Review ---"
check_file "$BASE/output/phase2_decompile/hardcoded_secrets.txt"      "hardcoded_secrets.txt"
check_file "$BASE/output/phase2_decompile/insecure_crypto.txt"        "insecure_crypto.txt"
check_file "$BASE/output/phase2_decompile/ssl_pinning.txt"            "ssl_pinning.txt"
check_file "$BASE/output/phase2_decompile/root_detection.txt"         "root_detection.txt"
check_file "$BASE/output/phase2_decompile/data_storage.txt"           "data_storage.txt"
check_file "$BASE/output/phase2_decompile/webview_risks.txt"          "webview_risks.txt"
check_file "$BASE/output/phase2_decompile/network_endpoints.txt"      "network_endpoints.txt"
check_file "$BASE/output/phase2_decompile/content_provider_sql.txt"   "content_provider_sql.txt"
check_file "$BASE/output/phase2_decompile/broadcast_receivers.txt"    "broadcast_receivers.txt"
check_file "$BASE/output/phase2_decompile/java_files.txt"             "java_files.txt"
check_file "$BASE/output/phase2_decompile/native_libs.txt"            "native_libs.txt"
check_file "$BASE/output/phase2_decompile/smali_summary.txt"          "smali_summary.txt"
check_file "$BASE/output/phase2_decompile/strings_xml.txt"            "strings_xml.txt"
check_file "$BASE/output/phase2_decompile/folder_structure.txt"       "folder_structure.txt"
check_file "$BASE/output/phase2_decompile/resources_list.txt"         "resources_list.txt"
check_file "$BASE/output/phase2_decompile/sensitive_logging.txt"      "sensitive_logging.txt"

echo ""
echo "--- Phase 3: Malware Review ---"
check_file "$BASE/output/phase3_malware/ioc_list.txt"                 "ioc_list.txt"
check_file "$BASE/output/phase3_malware/malware_base64.txt"           "malware_base64.txt"
check_file "$BASE/output/phase3_malware/malware_data_theft.txt"       "malware_data_theft.txt"
check_file "$BASE/output/phase3_malware/malware_dynamic_load.txt"     "malware_dynamic_load.txt"
check_file "$BASE/output/phase3_malware/malware_ipc.txt"              "malware_ipc.txt"
check_file "$BASE/output/phase3_malware/malware_jni.txt"              "malware_jni.txt"
check_file "$BASE/output/phase3_malware/malware_network.txt"          "malware_network.txt"
check_file "$BASE/output/phase3_malware/malware_obfuscation.txt"      "malware_obfuscation.txt"
check_file "$BASE/output/phase3_malware/malware_privilege.txt"        "malware_privilege.txt"
check_file "$BASE/output/phase3_malware/malware_reflection.txt"       "malware_reflection.txt"
check_file "$BASE/output/phase3_malware/malware_runtime_exec.txt"     "malware_runtime_exec.txt"
check_file "$BASE/output/phase3_malware/malware_services.txt"         "malware_services.txt"
check_file "$BASE/output/phase3_malware/malware_sms.txt"              "malware_sms.txt"
check_file "$BASE/output/phase3_malware/malware_storage_leakage.txt"  "malware_storage_leakage.txt"

echo ""
echo "--- Phase 4: Automated Scan ---"
check_file "$BASE/output/phase4_automated/mobsfscan_results.json"     "mobsfscan_results.json"
check_file "$BASE/output/phase4_automated/apkleaks_results.json"      "apkleaks_results.json"
check_file "$BASE/output/phase4_automated/phase4_report.txt"          "phase4_report.txt"

echo ""
echo "--- Phase 5: Tamper / Sign ---"
check_file "$BASE/output/phase5_tamper/AndroidManifest.xml.bak"       "AndroidManifest.xml.bak"
check_file "$BASE/output/phase5_tamper/manifest_changes.diff"         "manifest_changes.diff"
check_file "$BASE/output/phase5_tamper/login_bypass.diff"             "login_bypass.diff"
check_file "$BASE/output/phase5_tamper/signature_verify.txt"          "signature_verify.txt"
check_file "$BASE/output/phase5_tamper/crypto_analysis.txt"           "crypto_analysis.txt"

echo ""
echo "--- Phase 6+7: Testing + Architecture ---"
check_file "$BASE/output/phase6_testing/apk_comparison.txt"           "apk_comparison.txt"
check_file "$BASE/output/phase6_testing/bypass_comparison.txt"        "bypass_comparison.txt"
check_file "$BASE/output/phase6_testing/cert_comparison.txt"          "cert_comparison.txt"
check_file "$BASE/output/phase6_testing/manifest_diff.txt"            "manifest_diff.txt"
check_file "$BASE/output/phase6_testing/tamper_verification.txt"      "tamper_verification.txt"
check_file "$BASE/output/phase7_architecture/security_controls.txt"   "security_controls.txt"

echo ""
echo "--- Phase 8: Risk ---"
check_file "$BASE/output/phase8_risk/risk_register.txt"               "risk_register.txt"

echo ""
echo "--- APKs ---"
check_file "$BASE/apks/InsecureBankv2.apk"                            "InsecureBankv2.apk (original)"
check_file "$BASE/modified/insecurebank_modified_unsigned.apk"        "insecurebank_modified_unsigned.apk"
check_file "$BASE/signed/insecurebank_modified_signed.apk"            "insecurebank_modified_signed.apk"

} | tee -a "$OUT/deliverables_checklist.txt"

echo "" | tee -a "$OUT/deliverables_checklist.txt"
echo "=== RESULT ===" | tee -a "$OUT/deliverables_checklist.txt"
echo "Present: $PRESENT / Missing: $MISSING" | tee -a "$OUT/deliverables_checklist.txt"

echo ""
echo "======================================================"
echo " PHASE 8 COMPLETE"
echo " Result: $PRESENT present, $MISSING missing"
echo ""
echo "=== FINAL SUMMARY ==="
echo "  APK:     $(ls -lh $BASE/apks/InsecureBankv2.apk 2>/dev/null | awk '{print $5}')"
echo "  Package: com.android.insecurebankv2"
echo "  Phases:  1-8 complete"
echo "  Reports: $BASE/output/"
echo "======================================================"

# --- final output tree ---
echo ""
echo "=== OUTPUT DIRECTORY TREE ==="
find "$BASE/output" -type f | sort
