#!/bin/bash
# Phase 5 — APK Modification (Tampering)
# Sieve Password Manager
# Modification 1: PIN Authentication Bypass (ShortLoginActivity)
# Modification 2: Manifest debuggable flag removed

BASE="/mnt/d/apk/lab"
SMALI="$BASE/decompiled/target_full/smali/com/mwr/example/sieve"
MANIFEST="$BASE/decompiled/target_full/AndroidManifest.xml"
OUT="$BASE/output"

echo "========================================================="
echo "PHASE 5 — APK Tampering"
echo "========================================================="

# ---- Modification 1: PIN Bypass ----
echo ""
echo "[MOD 1] PIN Authentication Bypass — ShortLoginActivity.smali"
echo "  Target: checkPinResult(Z)V method, line 90"
echo "  Change: Remove 'if-eqz p1, :cond_0' to bypass PIN check"

TARGET_SMALI="$SMALI/ShortLoginActivity.smali"
cp "$TARGET_SMALI" "${TARGET_SMALI}.bak"
echo "  Backup: ${TARGET_SMALI}.bak"

# Show the original checkPinResult method
echo ""
echo "  --- ORIGINAL (lines 84-104) ---"
sed -n '84,104p' "$TARGET_SMALI"

# Remove the if-eqz branch so loginSuccessful() is always called
sed -i 's/    if-eqz p1, :cond_0/    # BYPASSED: if-eqz p1, :cond_0/' "$TARGET_SMALI"

echo ""
echo "  --- MODIFIED (lines 84-104) ---"
sed -n '84,104p' "$TARGET_SMALI"
echo "  [OK] Modification 1 applied"

# ---- Modification 2: Remove debuggable flag ----
echo ""
echo "[MOD 2] Remove android:debuggable=\"true\" from Manifest"
cp "$MANIFEST" "${MANIFEST}.bak"
echo "  Backup: ${MANIFEST}.bak"

grep -n 'debuggable' "$MANIFEST"
sed -i 's/android:debuggable="true"/android:debuggable="false"/' "$MANIFEST"
echo "  After change:"
grep -n 'debuggable' "$MANIFEST"
echo "  [OK] Modification 2 applied"

# ---- Save diff for documentation ----
echo ""
echo "[*] Saving diffs to output..."
mkdir -p "$OUT/phase5_tamper"
diff "${TARGET_SMALI}.bak" "$TARGET_SMALI" > "$OUT/phase5_tamper/shortlogin_bypass.diff" 2>&1
diff "${MANIFEST}.bak" "$MANIFEST" > "$OUT/phase5_tamper/manifest_changes.diff" 2>&1
echo "  Diffs saved."

echo ""
echo "========================================================="
echo "All modifications applied. Ready to rebuild."
echo "========================================================="
