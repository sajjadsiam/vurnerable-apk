#!/bin/bash
# Phase 2 — Source Code Review: InsecureBankv2
set -e

BASE="/mnt/d/vurnerable-apk/insecurebank"
APK="$BASE/apks/InsecureBankv2.apk"
OUT="$BASE/output/phase2_decompile"
APP="com/android/insecurebankv2"

echo "======================================================"
echo " Phase 2 — Source Code Review"
echo " Target: InsecureBankv2"
echo "======================================================"

# --- JADX decompile ---
echo "[*] Running JADX decompile..."
jadx -d "$BASE/decompiled/insecurebank_jadx" "$APK" 2>&1 | tail -5
JADX="$BASE/decompiled/insecurebank_jadx/sources"
echo "[+] JADX decompile complete: $BASE/decompiled/insecurebank_jadx"

# --- folder structure ---
find "$BASE/decompiled/insecurebank_jadx" -type f | head -80 > "$OUT/folder_structure.txt"
echo "[+] folder_structure.txt written"

# --- java files list ---
find "$JADX/$APP" -name "*.java" 2>/dev/null > "$OUT/java_files.txt" || \
    find "$JADX" -name "*.java" 2>/dev/null | grep -v 'android\|google\|androidx' > "$OUT/java_files.txt"
echo "[+] java_files.txt: $(wc -l < "$OUT/java_files.txt") files"

# --- hardcoded secrets ---
echo "=== HARDCODED SECRETS ===" > "$OUT/hardcoded_secrets.txt"
grep -rn --include="*.java" -E \
    '(password|passwd|secret|key|token|api_key|apikey|credential|auth|username|user|bank|account|pin).*=.*"[^"]{3,}"' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/hardcoded_secrets.txt" || true
echo "" >> "$OUT/hardcoded_secrets.txt"
echo "=== HARDCODED URLs ===" >> "$OUT/hardcoded_secrets.txt"
grep -rn --include="*.java" -E '"https?://[^"]{5,}"' "$JADX/$APP" 2>/dev/null >> "$OUT/hardcoded_secrets.txt" || true
echo "" >> "$OUT/hardcoded_secrets.txt"
echo "=== STATIC STRINGS (constants) ===" >> "$OUT/hardcoded_secrets.txt"
grep -rn --include="*.java" 'static.*final.*String' "$JADX/$APP" 2>/dev/null >> "$OUT/hardcoded_secrets.txt" || true
echo "[+] hardcoded_secrets.txt written"

# --- insecure crypto ---
echo "=== INSECURE CRYPTO ===" > "$OUT/insecure_crypto.txt"
grep -rn --include="*.java" -E \
    '(DES|MD5|SHA1|ECB|NoPadding|RC4|Blowfish|AES/ECB|Base64|crypto|Cipher|SecretKey|KeySpec|MessageDigest)' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/insecure_crypto.txt" || true
echo "[+] insecure_crypto.txt written"

# --- ssl pinning ---
echo "=== SSL PINNING CHECK ===" > "$OUT/ssl_pinning.txt"
grep -rn --include="*.java" -E \
    '(TrustManager|X509TrustManager|checkServerTrusted|SSLContext|HostnameVerifier|ALLOW_ALL|setHostnameVerifier|CertificatePinner|ssl|tls)' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/ssl_pinning.txt" || true
echo "[+] ssl_pinning.txt written"

# --- root detection ---
echo "=== ROOT DETECTION CHECK ===" > "$OUT/root_detection.txt"
grep -rn --include="*.java" -E \
    '(su|RootBeer|isRooted|/system/xbin|/system/bin/su|test-keys|superuser|SuperSU|RootCloak|Magisk)' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/root_detection.txt" || true
echo "[+] root_detection.txt written"

# --- data storage ---
echo "=== INSECURE DATA STORAGE ===" > "$OUT/data_storage.txt"
grep -rn --include="*.java" -E \
    '(SharedPreferences|getSharedPreferences|putString|SQLiteDatabase|openOrCreateDatabase|openFileOutput|Environment\.getExternal|FileOutputStream|getExternalStorage|MODE_WORLD_READABLE|MODE_WORLD_WRITEABLE)' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/data_storage.txt" || true
echo "[+] data_storage.txt written"

# --- webview risks ---
echo "=== WEBVIEW RISKS ===" > "$OUT/webview_risks.txt"
grep -rn --include="*.java" -E \
    '(WebView|setJavaScriptEnabled|addJavascriptInterface|loadUrl|loadData|evaluateJavascript|setSavePassword|setAllowFileAccess|setAllowUniversalAccessFromFileURLs)' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/webview_risks.txt" || true
echo "[+] webview_risks.txt written"

# --- network endpoints ---
echo "=== NETWORK ENDPOINTS ===" > "$OUT/network_endpoints.txt"
grep -rn --include="*.java" -E '"(https?|ftp)://[^"]{5,}"' "$JADX/$APP" 2>/dev/null >> "$OUT/network_endpoints.txt" || true
grep -rn --include="*.java" -E '(HOST|SERVER|URL|ENDPOINT|API_URL|BASE_URL)\s*=\s*"' "$JADX/$APP" 2>/dev/null >> "$OUT/network_endpoints.txt" || true
grep -rn --include="*.java" -E '(HttpURLConnection|OkHttp|Retrofit|HttpClient|openConnection|getInputStream)' "$JADX/$APP" 2>/dev/null >> "$OUT/network_endpoints.txt" || true
echo "[+] network_endpoints.txt written"

# --- content provider sql ---
echo "=== CONTENT PROVIDER / SQL ===" > "$OUT/content_provider_sql.txt"
grep -rn --include="*.java" -E \
    '(rawQuery|execSQL|query\(|insert\(|ContentProvider|ContentResolver|getContentResolver|UriMatcher|content://)' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/content_provider_sql.txt" || true
echo "[+] content_provider_sql.txt written"

# --- broadcast receivers (InsecureBankv2 specific) ---
echo "=== BROADCAST RECEIVERS ===" > "$OUT/broadcast_receivers.txt"
grep -rn --include="*.java" -E \
    '(BroadcastReceiver|sendBroadcast|registerReceiver|onReceive|Intent\.|putExtra|getStringExtra)' \
    "$JADX/$APP" 2>/dev/null >> "$OUT/broadcast_receivers.txt" || true
echo "[+] broadcast_receivers.txt written"

# --- native libs ---
echo "=== NATIVE LIBRARIES ===" > "$OUT/native_libs.txt"
find "$BASE/decompiled/insecurebank_full/lib" -type f 2>/dev/null >> "$OUT/native_libs.txt" || echo "No native libs" >> "$OUT/native_libs.txt"
grep -rn --include="*.java" 'System.loadLibrary' "$JADX/$APP" 2>/dev/null >> "$OUT/native_libs.txt" || true
echo "[+] native_libs.txt written"

# --- smali summary ---
echo "=== SMALI FILES ===" > "$OUT/smali_summary.txt"
find "$BASE/decompiled/insecurebank_full/smali" -name "*.smali" 2>/dev/null | \
    grep 'com/android/insecurebankv2' >> "$OUT/smali_summary.txt" || true
echo "" >> "$OUT/smali_summary.txt"
echo "Total smali (app package):" >> "$OUT/smali_summary.txt"
find "$BASE/decompiled/insecurebank_full/smali" -name "*.smali" 2>/dev/null | \
    grep 'com/android/insecurebankv2' | wc -l >> "$OUT/smali_summary.txt" || true
echo "[+] smali_summary.txt written"

# --- strings.xml ---
echo "=== STRINGS.XML ===" > "$OUT/strings_xml.txt"
cat "$BASE/decompiled/insecurebank_full/res/values/strings.xml" 2>/dev/null >> "$OUT/strings_xml.txt" || \
    echo "strings.xml not found" >> "$OUT/strings_xml.txt"
echo "[+] strings_xml.txt written"

# --- resources list ---
find "$BASE/decompiled/insecurebank_full/res" -type f 2>/dev/null > "$OUT/resources_list.txt" || true
echo "[+] resources_list.txt written"

# --- logging (InsecureBankv2 known sensitive logging) ---
echo "=== SENSITIVE LOGGING ===" > "$OUT/sensitive_logging.txt"
grep -rn --include="*.java" 'Log\.' "$JADX/$APP" 2>/dev/null >> "$OUT/sensitive_logging.txt" || true
echo "[+] sensitive_logging.txt written"

echo ""
echo "======================================================"
echo " Phase 2 COMPLETE — output: $OUT"
echo "======================================================"
