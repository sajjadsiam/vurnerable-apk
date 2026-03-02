#!/bin/bash
# ============================================================
# DIVA Master Script — Run All Phases
# Target: DivaApplication.apk (jakhar.aseem.diva)
# Usage:  bash run_all.sh [phase]
#         bash run_all.sh         (runs phases 1-8)
#         bash run_all.sh 1       (runs only phase 1)
#         bash run_all.sh 1 2 3   (runs phases 1,2,3)
# ============================================================
BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS="$BASE/scripts"
LOG="$BASE/output/run_all.log"

mkdir -p "$BASE/output"

run_phase() {
  local num="$1" script="$2" label="$3"
  echo ""
  echo "========================================================"
  echo "  PHASE $num — $label"
  echo "  Script: $script"
  echo "  Start:  $(date)"
  echo "========================================================"
  bash "$script" 2>&1 | tee -a "$LOG"
  local rc=${PIPESTATUS[0]}
  echo ""
  echo "[Phase $num exit code: $rc]"
  echo "========================================================"
  return $rc
}

echo "====================================================" | tee "$LOG"
echo " DIVA APK Security Analysis — Full Pipeline" | tee -a "$LOG"
echo " Date: $(date)" | tee -a "$LOG"
echo " Base: $BASE" | tee -a "$LOG"
echo "====================================================" | tee -a "$LOG"

PHASES=("$@")
if [ ${#PHASES[@]} -eq 0 ]; then
  PHASES=(1 2 3 4 5 6 7 8)
fi

for p in "${PHASES[@]}"; do
  case $p in
    1) run_phase 1 "$SCRIPTS/phase1_recon.sh"    "APK Recon & Fingerprinting" ;;
    2) run_phase 2 "$SCRIPTS/phase2_analysis.sh"  "Source Code Review" ;;
    3) run_phase 3 "$SCRIPTS/phase3_malware.sh"   "Malware Behavior Analysis" ;;
    4) run_phase 4 "$SCRIPTS/phase4_scan.sh"      "Automated Scan (mobsfscan/apkleaks)" ;;
    5) run_phase 5 "$SCRIPTS/phase5_modify.sh"    "APK Tampering"
       run_phase 5 "$SCRIPTS/phase5_sign.sh"      "APK Signing" ;;
    6) run_phase 6 "$SCRIPTS/phase6_phase7.sh"    "Testing & Architecture Review" ;;
    7) run_phase 7 "$SCRIPTS/phase6_phase7.sh"    "Architecture Review (same script)" ;;
    8) run_phase 8 "$SCRIPTS/phase8_checklist.sh" "Risk Assessment & Deliverables" ;;
    *) echo "[WARN] Unknown phase: $p" ;;
  esac
done

echo ""
echo "====================================================="
echo " All phases complete. Log: $LOG"
echo "====================================================="
echo ""
echo "Output files:"
find "$BASE/output" -type f | sort
