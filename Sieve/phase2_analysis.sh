#!/bin/bash
JADX='/mnt/d/apk/lab/decompiled/target_jadx/sources'
OUT='/mnt/d/apk/lab/output'
APP='com/mwr/example/sieve'

echo '=============================='
echo ' PHASE 2 - TASK 3: SOURCE CODE REVIEW'
echo '=============================='

# --- Java files list ---
echo '=== App Java Files ===' > $OUT/java_files.txt
find $JADX/$APP -name '*.java' 2>/dev/null | tee -a $OUT/java_files.txt
echo "Total app files: $(find $JADX/$APP -name '*.java' 2>/dev/null | wc -l)"

echo ''
echo '===================================='
echo '3.1  HARDCODED SECRETS'
echo '===================================='
{
  echo "=== Search: passwords, api keys, secrets ==="
  grep -rni 'password\s*=\|api_key\|apikey\|secret\s*=\|token\s*=\|AIza\|AKIA\|eyJ\|private_key\|auth_key\|passphrase' \
    "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== Search: hardcoded string literals (>= 16 chars) ==="
  grep -rn '"[A-Za-z0-9_!@#$%^&*]{16,}"' "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee $OUT/hardcoded_secrets.txt
echo "-> Found $(grep -c '' $OUT/hardcoded_secrets.txt 2>/dev/null) lines"

echo ''
echo '===================================='
echo '3.2  INSECURE CRYPTOGRAPHY'
echo '===================================='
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
  echo "=== Weak DES cipher ==="
  grep -rni '"DES"\|"DESede"\|"Blowfish"' "$JADX/$APP" --include='*.java' 2>/dev/null

  echo ""
  echo "=== Insecure Random ==="
  grep -rni 'new Random()\|Math.random()' "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee $OUT/insecure_crypto.txt
echo "-> Found $(grep -c '' $OUT/insecure_crypto.txt 2>/dev/null) lines"

echo ''
echo '===================================='
echo '3.3  WEBVIEW RISKS'
echo '===================================='
{
  grep -rni 'setJavaScriptEnabled\|addJavascriptInterface\|MIXED_CONTENT\|setAllowFileAccess\|shouldOverrideUrlLoading\|onReceivedSslError\|setAllowUniversalAccess' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee $OUT/webview_risks.txt
echo "-> Found $(grep -c '' $OUT/webview_risks.txt 2>/dev/null) lines"

echo ''
echo '===================================='
echo '3.4  SSL PINNING CHECK'
echo '===================================='
{
  echo "=== Certificate pinning implementations ==="
  grep -rni 'CertificatePinner\|X509TrustManager\|checkServerTrusted\|HostnameVerifier\|ALLOW_ALL_HOSTNAME\|TrustManager\|ssl\|https\|HttpsURLConnection' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee $OUT/ssl_pinning.txt
echo "-> Found $(grep -c '' $OUT/ssl_pinning.txt 2>/dev/null) lines"

echo ''
echo '===================================='
echo '3.5  ROOT DETECTION'
echo '===================================='
{
  grep -rni 'isRooted\|/system/bin/su\|/sbin/su\|Superuser\|Magisk\|Build.TAGS\|test-keys\|RootBeer\|detectRoot\|SafetyNet\|PlayIntegrity\|supersu' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee $OUT/root_detection.txt
echo "-> Found $(grep -c '' $OUT/root_detection.txt 2>/dev/null) lines"

echo ''
echo '===================================='
echo 'BONUS: CONTENT PROVIDER SQL & DATA'
echo '===================================='
{
  echo "=== Raw queries (SQL injection risk) ==="
  grep -rni 'rawQuery\|execSQL\|query(\|ContentValues\|Cursor\|database.open\|SQLiteOpenHelper\|getWritableDatabase\|getReadableDatabase' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee $OUT/content_provider_sql.txt
echo "-> Found $(grep -c '' $OUT/content_provider_sql.txt 2>/dev/null) lines"

echo ''
echo '===================================='
echo 'BONUS: NETWORK / URL ENDPOINTS'
echo '===================================='
{
  grep -rEoni 'https?://[a-zA-Z0-9./_:?&=-]+' "$JADX/$APP" --include='*.java' 2>/dev/null | sort -u
  grep -rEoni '"[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}"' "$JADX/$APP" --include='*.java' 2>/dev/null | sort -u
} | tee $OUT/network_endpoints.txt
echo "-> Found $(grep -c '' $OUT/network_endpoints.txt 2>/dev/null) lines"

echo ''
echo '===================================='
echo 'BONUS: SHARED PREFERENCES / DATA STORAGE'
echo '===================================='
{
  grep -rni 'getSharedPreferences\|SharedPreferences\|putString\|putInt\|commit()\|getExternalStorageDirectory\|openFileOutput\|MODE_WORLD\|MODE_PRIVATE' \
    "$JADX/$APP" --include='*.java' 2>/dev/null
} | tee $OUT/data_storage.txt
echo "-> Found $(grep -c '' $OUT/data_storage.txt 2>/dev/null) lines"

echo ''
echo '=== PHASE 2 TASK 3 COMPLETE ==='
echo "Output files saved to: $OUT"
ls -lh $OUT/*.txt
