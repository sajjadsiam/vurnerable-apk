#!/bin/bash
# Phase 4 — Automated Scan: InsecureBankv2
set -e

export PATH=/opt/mobsf-env/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

BASE="/mnt/d/vurnerable-apk/insecurebank"
APK="$BASE/apks/InsecureBankv2.apk"
OUT="$BASE/output/phase4_automated"
SCAN_SRC="$BASE/decompiled/insecurebank_jadx/sources/com"

echo "======================================================"
echo " Phase 4 — Automated Scan"
echo " Target: InsecureBankv2"
echo "======================================================"

# --- mobsfscan ---
echo "[*] Running mobsfscan (scoping to com/android/insecurebankv2)..."
timeout 180 mobsfscan "$SCAN_SRC/android/insecurebankv2" \
    --json -o "$OUT/mobsfscan_results.json" 2>&1 | tail -5 || true
echo "[+] mobsfscan complete → $OUT/mobsfscan_results.json"
ls -lh "$OUT/mobsfscan_results.json" 2>/dev/null || echo "WARNING: mobsfscan output missing"

# --- apkleaks ---
echo "[*] Running apkleaks..."
apkleaks -f "$APK" -o "$OUT/apkleaks_results.json" --json 2>&1 | tail -10 || true
echo "[+] apkleaks complete → $OUT/apkleaks_results.json"
ls -lh "$OUT/apkleaks_results.json" 2>/dev/null || echo "WARNING: apkleaks output missing"

# --- phase 4 summary report ---
echo "=== PHASE 4 AUTOMATED SCAN REPORT ===" > "$OUT/phase4_report.txt"
echo "Date: $(date)" >> "$OUT/phase4_report.txt"
echo "APK: InsecureBankv2.apk" >> "$OUT/phase4_report.txt"
echo "" >> "$OUT/phase4_report.txt"

echo "--- mobsfscan summary ---" >> "$OUT/phase4_report.txt"
if [ -f "$OUT/mobsfscan_results.json" ]; then
    python3 -c "
import json, sys
with open('$OUT/mobsfscan_results.json') as f:
    d = json.load(f)
results = d.get('results', {})
for rule, findings in results.items():
    files = findings.get('files', [])
    meta = findings.get('metadata', {})
    sev = meta.get('severity', 'UNKNOWN')
    desc = meta.get('description', '')
    print(f'[{sev}] {rule}: {len(files)} finding(s) — {desc[:80]}')
" 2>/dev/null >> "$OUT/phase4_report.txt" || cat "$OUT/mobsfscan_results.json" | head -30 >> "$OUT/phase4_report.txt"
fi

echo "" >> "$OUT/phase4_report.txt"
echo "--- apkleaks summary ---" >> "$OUT/phase4_report.txt"
if [ -f "$OUT/apkleaks_results.json" ]; then
    python3 -c "
import json
with open('$OUT/apkleaks_results.json') as f:
    content = f.read().strip()
if not content:
    print('No findings')
else:
    d = json.loads(content) if content.startswith('{') else {'raw': content}
    if isinstance(d, dict):
        for k, v in d.items():
            if isinstance(v, list):
                for item in v:
                    print(f'  [{k}] {item}')
            else:
                print(f'  {k}: {v}')
    else:
        print(content[:500])
" 2>/dev/null >> "$OUT/phase4_report.txt" || cat "$OUT/apkleaks_results.json" >> "$OUT/phase4_report.txt"
fi
echo "[+] phase4_report.txt written"

echo ""
echo "======================================================"
echo " Phase 4 COMPLETE — output: $OUT"
echo "======================================================"
