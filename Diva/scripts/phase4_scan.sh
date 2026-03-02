#!/bin/bash
# ============================================================
# DIVA - Phase 4: Automated Scan (mobsfscan + apkleaks)
# Target: DivaApplication.apk (jakhar.aseem.diva)
# ============================================================
export PATH=/opt/mobsf-env/bin:$PATH

BASE="/mnt/d/vurnerable-apk/diva"
SOURCES="$BASE/decompiled/diva_jadx/sources/"
APK="$BASE/apks/DivaApplication.apk"
OUT="$BASE/output/phase4_automated"

mkdir -p "$OUT"

echo "============================================================"
echo " PHASE 4 — AUTOMATED SCAN"
echo " Target: DivaApplication.apk"
echo "============================================================"

echo ""
echo "[*] Running mobsfscan on JADX sources..."
/opt/mobsf-env/bin/mobsfscan "$SOURCES" --json -o "$OUT/mobsfscan_results.json" 2>&1
echo "[*] mobsfscan exit: $?"

echo ""
echo "[*] Running apkleaks on APK..."
/opt/mobsf-env/bin/apkleaks -f "$APK" -o "$OUT/apkleaks_results.json" --json 2>&1
echo "[*] apkleaks exit: $?"

echo ""
echo "[*] Generating phase4 summary report..."
{
  echo "PHASE 4 AUTOMATED SCAN REPORT"
  echo "Target: DivaApplication.apk (jakhar.aseem.diva)"
  echo "Date: $(date)"
  echo "========================================"
  echo ""
  echo "--- mobsfscan findings count ---"
  if [ -f "$OUT/mobsfscan_results.json" ]; then
    python3 -c "
import json, sys
try:
    d = json.load(open('$OUT/mobsfscan_results.json'))
    r = d.get('results', {})
    total = sum(len(v) for v in r.values()) if isinstance(r, dict) else 0
    print(f'Total findings: {total}')
    for sev in ['CRITICAL','HIGH','MEDIUM','LOW','INFO']:
        cnt = sum(1 for issues in r.values() for i in issues if i.get('metadata',{}).get('severity','').upper() == sev) if isinstance(r, dict) else 0
        if cnt: print(f'  {sev}: {cnt}')
except Exception as e:
    print(f'Parse error: {e}')
" 2>/dev/null || echo "(could not parse JSON)"
  else
    echo "(mobsfscan_results.json not found)"
  fi

  echo ""
  echo "--- apkleaks findings ---"
  if [ -f "$OUT/apkleaks_results.json" ]; then
    python3 -c "
import json, sys
try:
    d = json.load(open('$OUT/apkleaks_results.json'))
    if isinstance(d, dict):
        for k, v in d.items():
            if v: print(f'  [{k}]: {len(v)} matches')
    elif isinstance(d, list):
        print(f'  Total matches: {len(d)}')
except Exception as e:
    print(f'Parse error: {e}')
" 2>/dev/null || echo "(could not parse JSON)"
  else
    echo "(apkleaks_results.json not found)"
  fi
} | tee "$OUT/phase4_report.txt"

echo ""
echo "[*] Files in output:"
ls -lh "$OUT/"
echo "[DONE]"
