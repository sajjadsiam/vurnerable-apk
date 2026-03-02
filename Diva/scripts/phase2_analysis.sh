#!/bin/bash
# ============================================================
# DIVA - Phase 2: Source Code Review
# Target: DivaApplication.apk (jakhar.aseem.diva)
# ============================================================
BASE="/mnt/d/vurnerable-apk/diva"
APK="$BASE/apks/DivaApplication.apk"
DECOMPILED="$BASE/decompiled/diva_full"
JADX="$BASE/decompiled/diva_jadx/sources"
APP='jakhar/aseem/diva'
OUT="$BASE/output/phase2_decompile"

mkdir -p "$OUT"

echo "============================================================"
echo " PHASE 2 — SOURCE CODE REVIEW"
echo " Package: jakhar.aseem.diva"
echo "============================================================"

# --- JADX decompile ---
echo ""
echo "=== [0] JADX Decompile ==="
jadx -d "$BASE/decompiled/diva_jadx" "$APK" 2>&1 | tail -5
echo "JADX exit: $?"

# --- Java files list ---
echo ""
echo "=== App Java Files ===" | tee "$OUT/java_files.txt"
find "$JADX/$APP" -name '*.java' 2>/dev/null | tee -a "$OUT/java_files.txt"
echo "Total app files: $(find "$JADX/$APP" -name '*.java' 2>/dev/null | wc -l)"

# --- Folder structure ---
echo ""
echo "=== Folder Structure ===" | tee "$OUT/folder_structure.txt"
find "$DECOMPILED" -maxdepth 4 -type f 2>/dev/null | sort | tee "$OUT/folder_structure.txt"

# --- strings.xml ---
echo ""
echo "=== strings.xml ===" | tee "$OUT/strings_xml.txt"
find "$DECOMPILED/res" -name 'strings.xml' 2>/dev/null -exec cat {} \; | tee "$OUT/strings_xml.txt"

echo ""
echo "===================================="
echo "2.1  HARDCODED SECRETS"
echo "===================================="
{
  echo "=== Search: passwords, api keys, secrets ==="
  grep -rni 'password\s*=\|api_key\|apikey\|secret\s*=\|token\s*=\|AIza\|AKIA\|eyJ\|private_key\|auth_key\|passphrase' \
    "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== Search: hardcoded string literals (>= 16 chars) ==="
  grep -rn '"[A-Za-z0-9_!@#$%^&*]{16,}"' "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/hardcoded_secrets.txt"
echo "-> Found $(grep -c '' "$OUT/hardcoded_secrets.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.2  INSECURE CRYPTOGRAPHY"
echo "===================================="
{
  echo "=== AES/ECB and weak modes ==="
  grep -rni 'AES/ECB\|"ECB"\|Cipher.getInstance("AES")' "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== Weak hash algorithms ==="
  grep -rni '"MD5"\|"SHA-1"\|"SHA1"\|MessageDigest.getInstance' "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== Hardcoded keys / IVs ==="
  grep -rni 'SecretKeySpec\|IvParameterSpec\|PBEKeySpec\|KeyGenerator' "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== DES/Blowfish ==="
  grep -rni '"DES"\|"DESede"\|"Blowfish"' "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== Insecure Random ==="
  grep -rni 'new Random()\|Math.random()' "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/insecure_crypto.txt"
echo "-> Found $(grep -c '' "$OUT/insecure_crypto.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.3  WEBVIEW RISKS"
echo "===================================="
{
  grep -rni 'setJavaScriptEnabled\|addJavascriptInterface\|MIXED_CONTENT\|setAllowFileAccess\|shouldOverrideUrlLoading\|onReceivedSslError\|setAllowUniversalAccess\|setAllowFileAccessFromFileURLs\|setAllowUniversalAccessFromFileURLs\|evaluateJavascript\|loadUrl\|loadData' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/webview_risks.txt"
echo "-> Found $(grep -c '' "$OUT/webview_risks.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.4  SSL PINNING CHECK"
echo "===================================="
{
  echo "=== Certificate pinning implementations ==="
  grep -rni 'CertificatePinner\|X509TrustManager\|checkServerTrusted\|HostnameVerifier\|ALLOW_ALL_HOSTNAME\|TrustManager\|ssl\|https\|HttpsURLConnection' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/ssl_pinning.txt"
echo "-> Found $(grep -c '' "$OUT/ssl_pinning.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.5  ROOT DETECTION"
echo "===================================="
{
  grep -rni 'isRooted\|checkRoot\|/system/bin/su\|/system/xbin/su\|/sbin/su\|Build.TAGS\|test-keys\|RootBeer\|busybox\|SuperUser.apk\|Magisk' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/root_detection.txt"
echo "-> Found $(grep -c '' "$OUT/root_detection.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.6  DATA STORAGE"
echo "===================================="
{
  echo "=== SharedPreferences ==="
  grep -rni 'getSharedPreferences\|SharedPreferences\|putString\|putInt\|MODE_WORLD_READABLE\|MODE_PRIVATE\|MODE_WORLD_WRITEABLE' \
    "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== SQLite Database ==="
  grep -rni 'SQLiteDatabase\|openOrCreateDatabase\|execSQL\|rawQuery\|getWritableDatabase\|getReadableDatabase\|ContentValues' \
    "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== External Storage ==="
  grep -rni 'getExternalStorageDirectory\|getExternalFilesDir\|Environment.DIRECTORY\|WRITE_EXTERNAL_STORAGE\|READ_EXTERNAL_STORAGE' \
    "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== File operations ==="
  grep -rni 'FileOutputStream\|FileInputStream\|openFileOutput\|openFileInput\|getFilesDir\|getCacheDir' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/data_storage.txt"
echo "-> Found $(grep -c '' "$OUT/data_storage.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.7  NETWORK ENDPOINTS"
echo "===================================="
{
  echo "=== URLs ==="
  grep -rEoni 'https?://[a-zA-Z0-9./_:?&=%-]+' "$JADX/$APP" --include='*.java' 2>/dev/null | sort -u

  echo ""
  echo "=== IP Addresses ==="
  grep -rEoni '"[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}"' "$JADX/$APP" --include='*.java' 2>/dev/null | sort -u

  echo ""
  echo "=== Network calls ==="
  grep -rni 'HttpURLConnection\|OkHttpClient\|Retrofit\|Volley\|HttpClient\|URLConnection\|openConnection' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/network_endpoints.txt"
echo "-> Found $(grep -c '' "$OUT/network_endpoints.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.8  NATIVE LIBRARIES"
echo "===================================="
{
  echo "=== .so files ==="
  find "$DECOMPILED/lib" -name '*.so' 2>/dev/null
  echo ""
  echo "=== System.loadLibrary / System.load calls ==="
  grep -rni 'System.loadLibrary\|System.load(' "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/native_libs.txt"
echo "-> Found $(grep -c '' "$OUT/native_libs.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.9  CONTENT PROVIDERS & SQL INJECTION"
echo "===================================="
{
  echo "=== ContentProvider usage ==="
  grep -rni 'ContentProvider\|ContentResolver\|getContentResolver\|query(\|insert(\|update(\|delete(' \
    "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== Raw SQL (inject risk) ==="
  grep -rni 'rawQuery\|execSQL\| WHERE \| ORDER BY \| UNION \| SELECT ' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee "$OUT/content_provider_sql.txt"
echo "-> Found $(grep -c '' "$OUT/content_provider_sql.txt" 2>/dev/null) lines"

echo ""
echo "===================================="
echo "2.10  SMALI SUMMARY"
echo "===================================="
{
  echo "=== Smali files ==="
  find "$DECOMPILED/smali" -name '*.smali' 2>/dev/null | grep "$APP" | head -40
  echo ""
  echo "Total smali files in app package: $(find "$DECOMPILED/smali" -name '*.smali' 2>/dev/null | grep 'jakhar' | wc -l)"
} | tee "$OUT/smali_summary.txt"

echo ""
echo "===================================="
echo "2.11  RESOURCES"
echo "===================================="
find "$DECOMPILED/res" -type f 2>/dev/null | sort | tee "$OUT/resources_list.txt"
echo "Total resources: $(find "$DECOMPILED/res" -type f 2>/dev/null | wc -l)"

echo ""
echo "============================================================"
echo " Phase 2 Complete. Files in: $OUT"
echo "============================================================"
ls -lh "$OUT/"
