#!/bin/bash
# ============================================================
# DIVA - Phase 5A: APK Tampering
# Target: DivaApplication.apk (jakhar.aseem.diva)
# Modifications:
#   1. Add android:debuggable="true" (or verify it exists)
#   2. Remove android:allowBackup restriction 
#   3. Demonstrate smali-level modification (HardCodeActivity)
# ============================================================
BASE="/mnt/d/vurnerable-apk/diva"
SMALI_BASE="$BASE/decompiled/diva_full/smali/jakhar/aseem/diva"
MANIFEST="$BASE/decompiled/diva_full/AndroidManifest.xml"
OUT="$BASE/output/phase5_tamper"

mkdir -p "$OUT"

echo "============================================================"
echo " PHASE 5 — APK TAMPERING"
echo " Target: DivaApplication.apk (jakhar.aseem.diva)"
echo "============================================================"

# ---- Backup original AndroidManifest.xml ----
echo ""
echo "[*] Backing up original AndroidManifest.xml..."
cp "$MANIFEST" "$OUT/AndroidManifest.xml.bak"
echo "  Backup: $OUT/AndroidManifest.xml.bak"

echo ""
echo "[MOD 1] Force android:debuggable=\"true\" in Manifest"
grep -n 'debuggable' "$MANIFEST" || echo "  (debuggable not present — adding it)"
# Add debuggable=true if not present, or ensure it's true
sed -i 's/android:debuggable="false"/android:debuggable="true"/' "$MANIFEST"
# If not present, inject into <application tag
if ! grep -q 'android:debuggable' "$MANIFEST"; then
  sed -i 's/<application /<application android:debuggable="true" /' "$MANIFEST"
fi
echo "  After:"
grep -n 'debuggable' "$MANIFEST"
echo "  [OK] Mod 1 applied"

echo ""
echo "[MOD 2] Set android:allowBackup=\"true\" (ADB backup exploit)"
grep -n 'allowBackup' "$MANIFEST"
sed -i 's/android:allowBackup="false"/android:allowBackup="true"/' "$MANIFEST"
echo "  After:"
grep -n 'allowBackup' "$MANIFEST"
echo "  [OK] Mod 2 applied"

echo ""
echo "[MOD 3] Smali level — HardcodeActivity: inject comment/bypass marker"
HARDCODE_SMALI="$SMALI_BASE/HardcodeActivity.smali"
if [ -f "$HARDCODE_SMALI" ]; then
  cp "$HARDCODE_SMALI" "${HARDCODE_SMALI}.bak"
  echo "  Backup: ${HARDCODE_SMALI}.bak"
  echo ""
  echo "  --- ORIGINAL onClick / access (first 60 lines) ---"
  head -60 "$HARDCODE_SMALI"
  # Inject a marker comment after .prologue
  sed -i 's/\.prologue/.prologue\n    # [TAMPERED] HardCodeActivity patched by security lab/' "$HARDCODE_SMALI"
  echo ""
  echo "  [OK] Mod 3 (comment injection) applied"
  diff "${HARDCODE_SMALI}.bak" "$HARDCODE_SMALI" > "$OUT/hardcode_bypass.diff" 2>&1
  echo "  Diff saved: $OUT/hardcode_bypass.diff"
else
  echo "  [WARN] HardCodeActivity.smali not found. Listing available smali files:"
  ls "$SMALI_BASE/"*.smali 2>/dev/null | head -20
fi

echo ""
echo "[*] Saving manifest diff..."
diff "$OUT/AndroidManifest.xml.bak" "$MANIFEST" > "$OUT/manifest_changes.diff" 2>&1
echo "  Diff saved: $OUT/manifest_changes.diff"

echo ""
echo "[*] Rebuilding APK with apktool..."
cd "$BASE"
apktool b "decompiled/diva_full" -o "modified/diva_modified_unsigned.apk" 2>&1
echo "  apktool build exit: $?"
ls -lh "modified/diva_modified_unsigned.apk" 2>/dev/null

echo ""
echo "============================================================"
echo " Phase 5A (Tampering) Complete."
echo " Modified unsigned APK: $BASE/modified/diva_modified_unsigned.apk"
echo "============================================================"
