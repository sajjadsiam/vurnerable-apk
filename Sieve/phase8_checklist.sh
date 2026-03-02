#!/bin/bash
cd /mnt/d/apk/lab
OUT="output/phase8_risk"

DELIVERABLES=(
  "decompiled/target_full"
  "decompiled/target_jadx"
  "decompiled/modified_jadx"
  "output/phase1_recon/AndroidManifest.xml"
  "output/phase1_recon/metadata.txt"
  "output/phase1_recon/exported_components.txt"
  "output/phase1_recon/certificate_info.txt"
  "output/phase1_recon/security_flags.txt"
  "output/phase2_decompile/hardcoded_secrets.txt"
  "output/phase2_decompile/insecure_crypto.txt"
  "output/phase2_decompile/ssl_pinning.txt"
  "output/phase2_decompile/root_detection.txt"
  "output/phase3_malware/ioc_list.txt"
  "output/phase3_malware/malware_storage_leakage.txt"
  "output/phase4_automated/mobsfscan_results.json"
  "output/phase4_automated/apkleaks_results.json"
  "output/phase5_tamper/shortlogin_bypass.diff"
  "output/phase5_tamper/signature_verify.txt"
  "output/phase6_testing/bypass_comparison.txt"
  "output/phase6_testing/cert_comparison.txt"
  "output/phase7_architecture/security_controls.txt"
  "output/phase8_risk/risk_register.txt"
  "modified/target_modified_unsigned.apk"
  "signed/target_modified_signed.apk"
  "test_keystore.jks"
  "apks/target.apk"
)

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
