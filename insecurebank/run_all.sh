#!/bin/bash
# Master runner for InsecureBankv2 analysis lab
# Usage: bash run_all.sh            (runs all phases)
#        bash run_all.sh 1 2 3      (runs specific phases)

BASE="/mnt/d/vurnerable-apk/insecurebank"

run_phase() {
    local n=$1
    case $n in
        1) bash "$BASE/scripts/phase1_recon.sh" ;;
        2) bash "$BASE/scripts/phase2_analysis.sh" ;;
        3) bash "$BASE/scripts/phase3_malware.sh" ;;
        4) bash "$BASE/scripts/phase4_scan.sh" ;;
        5) bash "$BASE/scripts/phase5_modify.sh" && bash "$BASE/scripts/phase5_sign.sh" ;;
        6) bash "$BASE/scripts/phase6_phase7.sh" ;;
        7) bash "$BASE/scripts/phase6_phase7.sh" ;;
        8) bash "$BASE/scripts/phase8_checklist.sh" ;;
        *) echo "Unknown phase: $n" ;;
    esac
}

if [ $# -eq 0 ]; then
    echo "[*] Running all phases for InsecureBankv2..."
    for i in 1 2 3 4 5 6 8; do
        run_phase $i
    done
else
    for p in "$@"; do
        run_phase "$p"
    done
fi
