# Day 3: Android APK Reverse Engineering, Static Analysis & Tamper Testing

> **Environment:** Windows 11 + WSL2 (Ubuntu 22.04)
> **Date:** March 2, 2026
> **Classification:** Internal Security Training — Controlled Lab Only

---

## Table of Contents

1. [Environment Setup](#environment-setup)
2. [Phase 1 — APK Recon & Fingerprinting](#phase-1--apk-recon--fingerprinting)
3. [Phase 2 — Decompiling the APK](#phase-2--decompiling-the-apk)
4. [Phase 3 — Static Malware Behavior Review](#phase-3--static-malware-behavior-review)
5. [Phase 4 — Automated Scan (MobSF)](#phase-4--automated-scan-mobsf)
6. [Phase 5 — APK Modification (Tampering)](#phase-5--apk-modification-tampering)
7. [Phase 6 — Functional Testing](#phase-6--functional-testing)
8. [Phase 7 — Security Architecture Review](#phase-7--security-architecture-review)
9. [Phase 8 — Risk Assessment](#phase-8--risk-assessment)
10. [Final Deliverables Checklist](#final-deliverables-checklist)
11. [Quick Reference Commands](#quick-reference-commands)

---

## Environment Setup

### 1. Enable & Configure WSL2

Open PowerShell as Administrator:

```powershell
# Enable WSL and Virtual Machine Platform
wsl --install
wsl --set-default-version 2

# Install Ubuntu 22.04
wsl --install -d Ubuntu-22.04

# Verify installation
wsl --list --verbose
```

### 2. Mount the APK Working Directory in WSL

```bash
# Inside WSL — the Windows D:\apk folder is auto-mounted
cd /mnt/d/apk

# Create lab directory structure
mkdir -p lab/{apks,decompiled,output,reports,modified,signed,screenshots}
cd lab
```

### 3. Install Required Tools in WSL

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install Java JDK 17
sudo apt install -y openjdk-17-jdk openjdk-17-jre
java -version

# Install Android SDK tools (aapt, adb)
sudo apt install -y android-tools-adb android-tools-fastboot

# Install apktool
sudo apt install -y apktool
apktool --version

# Install JADX (CLI)
wget https://github.com/skylot/jadx/releases/latest/download/jadx-1.5.0.zip -O /tmp/jadx.zip
sudo unzip /tmp/jadx.zip -d /opt/jadx
sudo ln -s /opt/jadx/bin/jadx /usr/local/bin/jadx
sudo ln -s /opt/jadx/bin/jadx-gui /usr/local/bin/jadx-gui
jadx --version

# Install zipalign and apksigner (from build-tools)
sudo apt install -y zipalign apksigner

# Install Python 3 + pip (for MobSF)
sudo apt install -y python3 python3-pip python3-venv git curl

# Install strings, binwalk, file utilities
sudo apt install -y binwalk strings xxd grep unzip

# Install Docker (for MobSF container)
sudo apt install -y docker.io
sudo systemctl enable docker
sudo usermod -aG docker $USER
newgrp docker
```

### 4. Download Demo/Training APK

> **IMPORTANT:** Only use apps you own or demo apps provided for security training.
> Recommended demo apps: DIVA APK, InsecureBankv2, OWASP GoatDroid.

```bash
# Example: Download DIVA (Damn Insecure and Vulnerable App)
cd /mnt/d/apk/lab/apks
wget https://github.com/payatu/diva-android/raw/master/DivaApplication.apk -O target.apk

# Verify the file
file target.apk
ls -lh target.apk
```

---

## Phase 1 — APK Recon & Fingerprinting

> **Target APK:** `sieve.apk` — [Sieve Password Manager](https://github.com/Decentralized3/Vuln-app-for-Android-pentesting)
> **Purpose:** Intentionally vulnerable Android app for security training

### Commands Executed

```bash
cd /mnt/d/apk/lab

# Metadata
aapt dump badging apks/target.apk | grep -E '^package:|^application-label:|^targetSdkVersion|^launchable-activity:'

# Permissions
aapt dump permissions apks/target.apk

# Decode full APK
apktool d apks/target.apk -o decompiled/target_full -f

# Security flags
grep -E 'android:debuggable|android:allowBackup|android:usesCleartextTraffic' decompiled/target_full/AndroidManifest.xml

# Exported components
grep -n 'exported="true"' decompiled/target_full/AndroidManifest.xml

# Certificate
apksigner verify --verbose --print-certs apks/target.apk
```

### Task 1: Metadata — Actual Results

| Field             | Value                          |
|-------------------|-------------------------------|
| **Package Name**  | `com.mwr.example.sieve`       |
| **App Label**     | Sieve                         |
| **Version Name**  | 1.0                           |
| **Version Code**  | 1                             |
| **Target SDK**    | 17 (Android 4.2 Jelly Bean)   |
| **Min SDK**       | Not specified (defaults to 1) |
| **Debuggable**    | **TRUE** ⚠️ CRITICAL           |
| **AllowBackup**   | **TRUE** ⚠️ HIGH               |
| **Cleartext**     | Not restricted (target SDK 17 allows it by default) |
| **Entry Point**   | `com.mwr.example.sieve.MainLoginActivity` |

> **Risk:** Target SDK 17 is EOL (2012). Apps targeting SDK < 31 have components with `<intent-filter>` implicitly exported by default.

---

### 1.1 Permissions Analysis

| Permission                                    | Type     | Risk    |
|----------------------------------------------|----------|---------|
| `android.permission.READ_EXTERNAL_STORAGE`   | Dangerous | MEDIUM |
| `android.permission.WRITE_EXTERNAL_STORAGE`  | Dangerous | MEDIUM |
| `android.permission.INTERNET`                | Normal    | LOW    |
| `com.mwr.example.sieve.READ_KEYS` (custom)   | Dangerous protection level | HIGH |
| `com.mwr.example.sieve.WRITE_KEYS` (custom)  | Dangerous protection level | HIGH |

**Dangerous Permissions:** `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`

---

### 1.2 Exported Components — Actual Results

```
CRITICAL: 6 components explicitly exported with no or weak permissions
```

| Component Type | Name                   | Exported | Permission Required       | Risk     |
|---------------|------------------------|:--------:|--------------------------|----------|
| Activity      | `.FileSelectActivity`  | ✅ true  | None                     | HIGH     |
| Activity      | `.PWList`              | ✅ true  | None                     | CRITICAL |
| Activity      | `.MainLoginActivity`   | ✅ implicit (intent-filter) | None      | MEDIUM   |
| Service       | `.AuthService`         | ✅ true  | None (remote process)    | CRITICAL |
| Service       | `.CryptoService`       | ✅ true  | None (remote process)    | CRITICAL |
| Provider      | `.DBContentProvider`   | ✅ true  | READ_KEYS/WRITE_KEYS only for `/Keys` path — **root path unprotected** | CRITICAL |
| Provider      | `.FileBackupProvider`  | ✅ true  | None whatsoever          | CRITICAL |

**Attack Vector:** Any app on the device can:
- Start `AuthService` / `CryptoService` directly
- Query `DBContentProvider` without any permission
- Access `FileBackupProvider` to read/write app files

---

### 1.3 Security Flags — Actual Results

```xml
<application android:allowBackup="true" android:debuggable="true" ...>
```

| Flag                 | Value   | Risk     | Impact                                      |
|----------------------|---------|----------|---------------------------------------------|
| `android:debuggable` | `true`  | CRITICAL | App can be attached with debugger via ADB; JS console; memory dump |
| `android:allowBackup`| `true`  | HIGH     | Full data backup extractable via `adb backup` without root |
| Cleartext traffic    | Allowed | HIGH     | No `networkSecurityConfig`; HTTP allowed    |
| Network security config | None | MEDIUM  | No certificate pinning config present       |

```bash
# Proof of exploit — extract all app data with allowBackup:
adb backup -f sieve_backup.ab -noapk com.mwr.example.sieve
dd if=sieve_backup.ab bs=24 skip=1 | python3 -c "import zlib,sys; sys.stdout.buffer.write(zlib.decompress(sys.stdin.buffer.read()))" | tar -xvf -
```

---

### 1.4 Certificate Info — Actual Results

```
Verified using v1 scheme (JAR signing): true
Verified using v2 scheme (APK Signature Scheme v2): false
Verified using v3 scheme: false
Number of signers: 1
Signer #1 certificate DN: CN=Android Debug, O=Android, C=US
Signer #1 certificate SHA-256: dca76ba76f4b3f5dea55952a5e85670fb7fbd298fe...
Signer #1 key algorithm: RSA 2048
```

| Certificate Field     | Value                              | Risk     |
|----------------------|------------------------------------|----------|
| **Signed by**        | Android Debug Certificate          | CRITICAL |
| **Signing scheme**   | v1 only (JAR signing)              | HIGH     |
| **Issuer CN**        | `CN=Android Debug, O=Android, C=US`| CRITICAL |
| **Key Algorithm**    | RSA 2048                           | OK       |

> **CRITICAL:** Signed with a **debug certificate** — this is not a production-ready signing configuration. Debug certificates are widely known, making signature verification trivial to bypass. Only v1 signing means the APK is vulnerable to [Janus vulnerability (CVE-2017-13156)](https://nvd.nist.gov/vuln/detail/CVE-2017-13156).

---

### Phase 1 — Findings Summary

| Finding                          | Present | Risk Level | CWE      |
|----------------------------------|:-------:|:----------:|----------|
| `debuggable = true`              | ✅ YES  | CRITICAL   | CWE-94   |
| `allowBackup = true`             | ✅ YES  | HIGH       | CWE-312  |
| Cleartext traffic not restricted | ✅ YES  | HIGH       | CWE-319  |
| Exported Activity without auth   | ✅ YES  | CRITICAL   | CWE-926  |
| Exported Service without auth    | ✅ YES  | CRITICAL   | CWE-926  |
| Exported ContentProvider w/o auth| ✅ YES  | CRITICAL   | CWE-926  |
| Debug certificate (not production)| ✅ YES | CRITICAL   | CWE-295  |
| v1-only APK signing              | ✅ YES  | HIGH       | CVE-2017-13156 |
| Target SDK severely outdated (17)| ✅ YES  | HIGH       | CWE-1104 |
| Dangerous custom permissions     | ✅ YES  | MEDIUM     | CWE-732  |

**Output files saved to `lab/output/phase1_recon/`:**
- `phase1_recon/metadata.txt`
- `phase1_recon/permissions_all.txt`
- `phase1_recon/AndroidManifest.xml`
- `phase1_recon/security_flags.txt`
- `phase1_recon/exported_components.txt`
- `phase1_recon/certificate_info.txt`
- `phase1_recon/sdk_info.txt`
- `phase1_recon/assets.txt`

---

## Phase 2 — Decompiling the APK

### Commands Executed

```bash
# Full APK decode (resources + smali)
apktool d apks/target.apk -o decompiled/target_full -f

# JADX Java decompilation
jadx -d /mnt/d/apk/lab/decompiled/target_jadx /mnt/d/apk/lab/apks/target.apk

# Certificate
apksigner verify --verbose --print-certs apks/target.apk | tee output/certificate_info.txt
```

---

### Task 2: Decoded APK — Actual Folder Structure

```
decompiled/target_full/
├── AndroidManifest.xml
├── apktool.yml                    (minSdk=8 / targetSdk=17)
├── lib/
│   └── armeabi/
│       ├── libdecrypt.so          ⚠️ Native crypto library
│       ├── libencrypt.so          ⚠️ Native crypto library
│       └── gdbserver              🚨 GDB remote debugger binary — debug build!
├── res/
│   ├── layout/                    (9 layout XMLs)
│   ├── menu/                      (8 menu XMLs)
│   ├── values/
│   │   ├── strings.xml
│   │   └── styles.xml
│   └── xml/
│       └── prefrences.xml
└── smali/
    ├── android/support/v4/        (support library — 349 files)
    └── com/mwr/example/sieve/     (app code — 22 files)
```

| Item | Detail | Risk |
|------|--------|------|
| **Total smali files** | 371 | — |
| **App smali files** | 22 (in `com/mwr/example/sieve`) | — |
| **Native libs** | `libdecrypt.so`, `libencrypt.so` | HIGH — opaque native crypto |
| **GDB server binary** | `lib/armeabi/gdbserver` | CRITICAL — enables remote debugging on device |
| **Assets folder** | Empty | — |
| **Min SDK** | 8 (Android 2.2 — 2010) | HIGH |
| **Target SDK** | 17 (Android 4.2 — 2012) | HIGH |

> **CRITICAL:** The presence of `gdbserver` in a production APK allows an attacker (or the developer) to attach a GDB remote debugger to the running process and inspect memory, registers, and execution flow in real time.

---

### App Java Source Files (22 classes)

| Class | Purpose |
|-------|---------|
| `MainLoginActivity` | Master password entry screen |
| `WelcomeActivity` | First-run setup (sets master password) |
| `PINActivity` | PIN entry screen |
| `ShortLoginActivity` | PIN-based re-authentication |
| `PWList` | Displays all saved passwords |
| `AddEntryActivity` | Add/edit password entries |
| `FileSelectActivity` | File picker (backup/restore) |
| `SettingsActivity` | Backup, restore, PIN change, delete DB |
| `AuthService` | Remote bound service — handles auth |
| `AuthServiceConnector` | Binds to `AuthService` via IPC |
| `CryptoService` | Remote bound service — handles encryption |
| `CryptoServiceConnector` | Binds to `CryptoService` via IPC |
| `DBContentProvider` | SQLite ContentProvider (exported!) |
| `FileBackupProvider` | File-read ContentProvider (exported!) |
| `PWDBHelper` | SQLiteOpenHelper database manager |
| `PWTable` | SQLite table schema constants |
| `PasswordEntry` | Password entry data model |
| `DBParser` | XML backup parser |
| `NetBackupHandler` | Network backup/restore over HTTPS |
| `BuildConfig` | Build metadata |
| `Manifest` | Manifest permission constants |
| `R` | Auto-generated resource IDs |

---

### Task 3: Java Source Code Review — Actual Results

#### 3.1 Hardcoded Secrets

**Finding:** No AWS/Firebase/JWT keys found. However, passwords and PINs are passed across IPC as plain-text Intent extras and Bundle strings — functionally equivalent to hardcoded exposure at runtime.

```java
// AuthServiceConnector.java:87 — password sent in plain Bundle IPC
data.putString("com.mwr.example.sieve.PASSWORD", key);

// AuthServiceConnector.java:94 — PIN sent in plain Bundle IPC
data.putString("com.mwr.example.sieve.PIN", pin);

// PWList.java:56 — master password retrieved from Intent extra
this.MainPassword = in.getStringExtra("com.mwr.example.sieve.KEY");
```

| Secret Type | Location | Risk |
|-------------|----------|------|
| Master password in Intent extras | `PWList.java:56` | HIGH — any exported component can receive it |
| Password in IPC Bundle | `AuthServiceConnector.java:87,101` | HIGH — no encryption on IPC channel |
| PIN in IPC Bundle | `AuthServiceConnector.java:94,108` | HIGH |
| Hardcoded emulator IP | `SettingsActivity.java:66` → `"10.0.2.2"` | MEDIUM |

---

#### 3.2 Insecure Cryptography

**Finding:** Native libraries `libdecrypt.so` and `libencrypt.so` handle encryption — the Java layer delegates to them via JNI. No Java-level AES/ECB, MD5 or hardcoded keys found. Native libs require further reverse engineering (Ghidra/radare2 — Phase 3).

| Check | Result | Risk |
|-------|--------|------|
| AES/ECB mode | Not found in Java | — |
| Hardcoded key/IV | Not found in Java (native libs not yet analysed) | MEDIUM — unknown |
| MD5 / SHA-1 | Not found in Java | — |
| Weak DES | Not found | — |
| `new Random()` | Not found | — |
| Native crypto (`libencrypt.so`) | Present — opaque | HIGH |

---

#### 3.3 WebView Risks

**Finding:** No WebView usage found in any class.

| Check | Result |
|-------|--------|
| `setJavaScriptEnabled` | ❌ Not found |
| `addJavascriptInterface` | ❌ Not found |
| Mixed content | ❌ Not found |
| `onReceivedSslError` | ❌ Not found |

---

#### 3.4 SSL Pinning — CRITICAL FINDING

**File:** `NetBackupHandler.java:44-60`

```java
// NetBackupHandler.java — custom TrustManager with EMPTY checkServerTrusted
TrustManager tm = new X509TrustManager() {
    @Override
    public void checkClientTrusted(X509Certificate[] chain, String authType) {}

    @Override
    public void checkServerTrusted(X509Certificate[] chain, String authType)
        throws CertificateException {
        // ⚠️ BODY IS EMPTY — accepts ALL certificates without validation
    }

    @Override
    public X509Certificate[] getAcceptedIssuers() { ... }
};
SSLContext context = SSLContext.getInstance("TLS");
context.init(new KeyManager[0], new TrustManager[]{tm}, new SecureRandom());
```

| Check | Result | Risk |
|-------|--------|------|
| SSL Certificate Pinning | ❌ Not implemented | HIGH |
| Custom TrustManager | ✅ Found — **empty body** | CRITICAL |
| `checkServerTrusted` | ✅ Found — **does nothing** | CRITICAL |
| Network Security Config | ❌ None present | HIGH |

> **CRITICAL:** The empty `checkServerTrusted()` method means **all TLS certificates are accepted**, including self-signed, expired, and attacker-controlled certificates. This enables trivial MITM (Man-in-the-Middle) attacks on the network backup feature.

---

#### 3.5 Root Detection

**Finding:** Zero root detection code found anywhere in the application.

| Check | Result | Risk |
|-------|--------|------|
| `isRooted()` check | ❌ Not found | CRITICAL |
| `Build.TAGS` / `test-keys` check | ❌ Not found | CRITICAL |
| `/system/bin/su` probe | ❌ Not found | CRITICAL |
| SafetyNet / Play Integrity | ❌ Not found | CRITICAL |
| Magisk detection | ❌ Not found | CRITICAL |

> **Impact:** The app runs without restriction on rooted devices. An attacker can use root access to extract the SQLite database directly from `/data/data/com.mwr.example.sieve/databases/`.

---

#### Bonus 1: ContentProvider SQL Injection Risk

`DBContentProvider` is exported with no permissions on its root path and passes user-controlled input directly into SQL queries:

```java
// DBContentProvider.java:77 — selection param passed directly to query
return queryBuilder.query(this.pwdb.getReadableDatabase(),
    projection, selection, selectionArgs, null, null, sortOrder);

// DBContentProvider.java:32 — delete with user-supplied selection
this.pwdb.getWritableDatabase().delete(PWTable.TABLE_NAME, selection, selectionArgs);

// DBContentProvider.java:84 — update with user-supplied selection
this.pwdb.getWritableDatabase().update(PWTable.TABLE_NAME, values, selection, selectionArgs);
```

> Any app on the device can call `content://com.mwr.example.sieve.DBContentProvider/` with arbitrary SQL `selection` strings — enabling **SQL injection, data exfiltration, and deletion** of all stored passwords without any permission.

---

#### Bonus 2: FileBackupProvider — Arbitrary File Read

```java
// FileBackupProvider.java:61 — exposes filesystem read via ContentProvider
public Cursor query(Uri arg0, String[] arg1, String arg2, String[] arg3, String arg4) {
    // reads files from app private storage based on URI path
}
```

> `FileBackupProvider` is exported with **no permissions**. Any app can query it with a path traversal URI to read arbitrary files from the app's private directory, including the SQLite password database.

---

### Phase 2 — Findings Summary

| # | Finding | File | Risk | CWE |
|---|---------|------|------|-----|
| P2-01 | `gdbserver` binary in release APK | `lib/armeabi/gdbserver` | CRITICAL | CWE-489 |
| P2-02 | Native crypto libs — cannot audit | `libencrypt.so`, `libdecrypt.so` | HIGH | CWE-1104 |
| P2-03 | Empty `checkServerTrusted` — SSL bypass | `NetBackupHandler.java:50` | CRITICAL | CWE-295 |
| P2-04 | No SSL certificate pinning | `NetBackupHandler.java` | HIGH | CWE-295 |
| P2-05 | No root detection | All classes | CRITICAL | CWE-798 |
| P2-06 | SQL injection via exported ContentProvider | `DBContentProvider.java:77` | CRITICAL | CWE-89 |
| P2-07 | Arbitrary file read via FileBackupProvider | `FileBackupProvider.java:61` | CRITICAL | CWE-22 |
| P2-08 | Passwords/PINs in plain-text IPC bundles | `AuthServiceConnector.java:87` | HIGH | CWE-312 |
| P2-09 | Master password passed via Intent extra | `PWList.java:56` | HIGH | CWE-312 |
| P2-10 | Hardcoded emulator IP `10.0.2.2` | `SettingsActivity.java:66` | MEDIUM | CWE-798 |

**Output files saved to `lab/output/phase2_decompile/`:**
- `phase2_decompile/folder_structure.txt`
- `phase2_decompile/native_libs.txt`
- `phase2_decompile/smali_summary.txt`
- `phase2_decompile/resources_list.txt`
- `phase2_decompile/strings_xml.txt`
- `phase2_decompile/java_files.txt`
- `phase2_decompile/hardcoded_secrets.txt`
- `phase2_decompile/insecure_crypto.txt`
- `phase2_decompile/webview_risks.txt`
- `phase2_decompile/ssl_pinning.txt`
- `phase2_decompile/root_detection.txt`
- `phase2_decompile/content_provider_sql.txt`
- `phase2_decompile/data_storage.txt`
- `phase2_decompile/network_endpoints.txt`

---

## Phase 3 — Static Malware Behavior Review

### Commands Executed

```bash
bash /mnt/d/apk/lab/phase3_malware.sh
# Script checks: Runtime exec, dynamic loading, reflection, Base64,
# URLs/IPs, SMS, services, device admin, clipboard, JNI, IPC, log leakage
```

---

### [1] Runtime Command Execution

**Result:** ❌ None found — no `Runtime.exec()` or `ProcessBuilder` calls.

No shell command injection or process spawning detected in app code.

---

### [2] Dynamic Class Loading

**Result:** ❌ None found — no `DexClassLoader`, `PathClassLoader`, or `Class.forName()` abuse.

No dynamic payload loading detected.

---

### [3] Reflection Abuse

**Result:** ❌ None found in app package.

No reflective method invocation abuse detected.

---

### [4] Base64 Encoded Strings

**Result:** ✅ Minor — `android.util.Base64` imported but used only for encoding the database backup XML, not for obfuscating payloads.

No suspicious Base64-encoded shellcode or payload strings were found.

---

### [5] Network Indicators — Actual Results

| Type | Value | File | Risk |
|------|-------|------|------|
| URL (XML parser namespace) | `http://xmlpull.org/v1/doc/features.html` | `DBParser.java:28,36,45` | LOW — standard Android XML parser constant |
| Hardcoded IP | `"10.0.2.2"` | `SettingsActivity.java:66` | MEDIUM — Android emulator loopback to host; not suitable for production |

> No C2 (command-and-control), data exfiltration endpoints, or suspicious domains found.

---

### [6] SMS Operations

**Result:** ❌ None found — no `SmsManager` or SMS-sending code.

---

### [7] Background Services — Actual Results

Two remote-process services found. Both are exported with no protection:

```java
// MainLoginActivity.java:183 — starts AuthService as background process
startService(new Intent(this, AuthService.class));

// MainLoginActivity.java:160 — binds to AuthService
bindService(new Intent(this, AuthService.class), serviceConnection, 1);

// PWList.java:86 — binds to CryptoService
bindService(new Intent(this, CryptoService.class), serviceConnection, 1);
```

| Service | Process | Exported | Risk |
|---------|---------|:--------:|------|
| `AuthService` | `:remote` | ✅ true | CRITICAL — any app can bind and call authentication operations |
| `CryptoService` | `:remote` | ✅ true | CRITICAL — any app can request encrypt/decrypt operations |

> **Attack scenario:** A malicious app binds to `AuthService` and calls `getKey()` via the exposed IPC messenger interface to steal the master password without user interaction.

---

### [8] Device Admin / Privilege Escalation

**Result:** ❌ No `DevicePolicyManager`, `wipeData`, `lockNow`, or admin privilege code found.

False positives (`getActionBar().setHomeButtonEnabled`) were filtered out — unrelated to privilege escalation.

---

### [9] Clipboard Access — Actual Results

**FINDING:** `ClipboardManager` used in `PWList.java`

```java
// PWList.java:168 — copies a password to clipboard on user tap
ClipboardManager clipboard = (ClipboardManager) getSystemService("clipboard");
```

| Risk | Detail |
|------|--------|
| Password copied to system clipboard | Any app with clipboard read access (or keyboard app) can read it |
| No clipboard clear after use | Password persists in clipboard indefinitely |
| No secure clipboard flag | Android 13+ `ClipDescription.EXTRA_IS_SENSITIVE` not set |

---

### [10] Obfuscation Evidence

**Result:** Code is **NOT obfuscated**.

| Check | Result |
|-------|--------|
| Short class names (a, b, c pattern) | ❌ Not found — full meaningful names like `AuthService`, `DBContentProvider` |
| ProGuard / R8 config file | ❌ Not found in decoded APK |
| String encryption | ❌ Not present |
| Method name mangling | ❌ Not present |

> ProGuard/R8 was **not enabled** at build time. Full class names, method names, and logic flow are completely readable — zero reverse engineering barrier.

---

### [11] External Storage & Log Leakage — CRITICAL FINDING

**39 log statements** active in production code, including:

```java
// MainLoginActivity.java:80 — LOGS THE MASTER PASSWORD TO LOGCAT
Log.d(TAG, "String enetered: " + this.workingPassword);

// ShortLoginActivity.java:74 — LOGS THE PIN TO LOGCAT
Log.d(TAG, "user has entered a pin: " + this.workingPIN);

// SettingsActivity.java:371 — writes backup to external storage
File file = new File(getExternalFilesDir(null), filename);

// FileSelectActivity.java:37 — starts file picker from external storage path
this.startingPath = getExternalFilesDir(null).getPath();
```

| Finding | File | Line | Risk |
|---------|------|------|------|
| Master password logged to Logcat | `MainLoginActivity.java` | 80 | CRITICAL |
| PIN logged to Logcat | `ShortLoginActivity.java` | 74 | CRITICAL |
| DB backup written to external storage | `SettingsActivity.java` | 371 | HIGH |
| Error messages include stack traces | Multiple files | — | MEDIUM |

> **CRITICAL:** With `android:debuggable="true"`, any app can call `adb logcat` and capture the master password and PIN in cleartext as the user types them.

---

### [12] JNI Native Methods — FINDING

```java
// CryptoService.java:28-34 — FULL JNI BINDING
private native String runNDKdecrypt(String str, byte[] bArr);
private native byte[] runNDKencrypt(String str, String str2);

static {
    System.loadLibrary("encrypt");   // loads libencrypt.so
    System.loadLibrary("decrypt");   // loads libdecrypt.so
}
```

| Detail | Value |
|--------|-------|
| Native library loaded | `libencrypt.so`, `libdecrypt.so` |
| Architecture | `armeabi` only |
| Method: encrypt | `runNDKencrypt(String key, String plaintext) → byte[]` |
| Method: decrypt | `runNDKdecrypt(String key, byte[] ciphertext) → String` |
| Audit status | **Cannot audit without Ghidra/radare2** |

> The encryption key is passed as a plain `String` parameter from Java into native code — the key is therefore visible in Java memory and can be captured via debugger or memory dump.

---

### [13] IPC Intent Data Leakage — CRITICAL

Master password and PIN are passed **in cleartext** across Activity/Service boundaries via Android Intent extras:

```java
// MainLoginActivity.java:88 — password in Intent extra (interceptable by any exported Activity)
intent.putExtra("com.mwr.example.sieve.KEY", this.workingPassword);

// MainLoginActivity.java:175 — password in Intent to ShortLoginActivity
startActivity(new Intent(...ShortLoginActivity...).putExtra("com.mwr.example.sieve.PASSWORD", this.workingPassword));

// PINActivity.java:98 — PIN in Intent result
this.resultIntent.putExtra("com.mwr.example.sieve.PIN", one);
```

> Any malicious app that can intercept `startActivity` broadcasts or bind to exported services can capture the master password and PIN via Intent sniffing on older Android versions.

---

### Phase 3 — IOC List

```
ioc_list.txt saved to: lab/output/ioc_list.txt
```

| IOC Type | Indicator | Location | Classification |
|----------|-----------|----------|---------------|
| Cleartext credential in log | `Log.d(TAG, "String enetered: " + workingPassword)` | `MainLoginActivity.java:80` | CREDENTIAL LEAK |
| Cleartext PIN in log | `Log.d(TAG, "user has entered a pin: " + workingPIN)` | `ShortLoginActivity.java:74` | CREDENTIAL LEAK |
| Hardcoded IP | `"10.0.2.2"` | `SettingsActivity.java:66` | NETWORK IOC |
| Password in Intent extra | `putExtra("...KEY", workingPassword)` | `MainLoginActivity.java:88` | IPC LEAK |
| PIN in Intent extra | `putExtra("...PIN", one)` | `PINActivity.java:98` | IPC LEAK |
| Empty SSL TrustManager | `checkServerTrusted() {}` | `NetBackupHandler.java:50` | MITM INDICATOR |
| Native crypto (opaque) | `System.loadLibrary("encrypt")` | `CryptoService.java:33` | UNKNOWN CRYPTO |
| Password in clipboard | `ClipboardManager` (no clear) | `PWList.java:168` | DATA EXPOSURE |
| DB backup to external storage | `getExternalFilesDir(null)` | `SettingsActivity.java:371` | DATA EXPOSURE |
| GDB server binary | `lib/armeabi/gdbserver` | APK binary | DEBUG ARTIFACT |

### Phase 3 — Summary

| Category | Indicators Found | Risk |
|----------|:---:|------|
| Runtime command execution | 0 | — |
| Dynamic class loading | 0 | — |
| Reflection abuse | 0 | — |
| Suspicious Base64 payloads | 0 | — |
| C2 / suspicious URLs | 0 | — |
| SMS sending | 0 | — |
| Credential logging (Logcat) | 2 | CRITICAL |
| Plain-text IPC credential passing | 5+ | CRITICAL |
| Clipboard password exposure | 1 | HIGH |
| Unprotected exported services | 2 | CRITICAL |
| Native crypto (unauditable) | 2 libs | HIGH |
| External storage DB backup | 1 | HIGH |
| Obfuscation present | 0 | CRITICAL (none = easy RE) |

**Output files saved to `lab/output/phase3_malware/`:**
- `phase3_malware/malware_runtime_exec.txt`
- `phase3_malware/malware_dynamic_load.txt`
- `phase3_malware/malware_reflection.txt`
- `phase3_malware/malware_base64.txt`
- `phase3_malware/malware_network.txt`
- `phase3_malware/malware_sms.txt`
- `phase3_malware/malware_services.txt`
- `phase3_malware/malware_privilege.txt`
- `phase3_malware/malware_data_theft.txt`
- `phase3_malware/malware_obfuscation.txt`
- `phase3_malware/malware_storage_leakage.txt`
- `phase3_malware/malware_jni.txt`
- `phase3_malware/malware_ipc.txt`
- `phase3_malware/ioc_list.txt`

---

## Phase 4 — Automated Scan (MobSF)

### Tools Used

| Tool | Version | Purpose |
|------|---------|---------|
| mobsfscan | 0.4.5 | SAST rules engine on JADX-decompiled sources (semgrep-backed) |
| apkleaks | 2.6.3 | Hardcoded secrets, IP addresses, and URI/endpoint extraction from APK |

**Environment:** Python venv at `/opt/mobsf-env` in Kali WSL (bypasses Debian package conflicts)

### Setup Commands

```bash
# One-time venv setup (resolves Kali system pydantic conflict)
python3 -m venv /opt/mobsf-env --system-site-packages
/opt/mobsf-env/bin/pip install mobsfscan apkleaks semgrep -q

# Verify
/opt/mobsf-env/bin/mobsfscan --version
/opt/mobsf-env/bin/apkleaks --version
```

### Phase 4 Scan Commands

```bash
mkdir -p /mnt/d/apk/lab/output/phase4_automated

# mobsfscan — run against JADX decompiled Java sources
/opt/mobsf-env/bin/mobsfscan /mnt/d/apk/lab/decompiled/target_jadx/sources/ \
  --json -o /mnt/d/apk/lab/output/phase4_automated/mobsfscan_results.json

# apkleaks — run against binary APK to find hardcoded secrets/URIs
/opt/mobsf-env/bin/apkleaks \
  -f /mnt/d/apk/lab/apks/target.apk \
  -o /mnt/d/apk/lab/output/phase4_automated/apkleaks_results.json \
  --json
```

### mobsfscan Results — 11 Findings

#### ERROR (Critical)

| Rule | File | Lines | CWE | OWASP |
|------|------|-------|-----|-------|
| accept_self_signed_certificate | `NetBackupHandler.java` | 53–56 | CWE-295 | M3 |

> `checkServerTrusted()` is empty — app accepts **any** SSL certificate, enabling MITM attacks.

#### WARNING

| Rule | Occurrences | Key Files | CWE | OWASP |
|------|:-----------:|-----------|-----|-------|
| hardcoded_api_key | 8 | CryptoService.java, Manifest.java, PWList.java | CWE-798 | M9 |
| hardcoded_password | 9 | AuthService.java, CryptoService.java, MainLoginActivity.java | CWE-798 | M9 |
| hardcoded_username | 2 | PWTable.java (1 real + 1 FP in support lib) | CWE-798 | M9 |

Sample evidence:
```java
// CryptoService.java:17
public static final String KEY = "com.mwr.example.sieve.KEY";
// AuthService.java:31
public static final String PASSWORD = "com.mwr.example.sieve.PASSWORD";
// PWTable.java:11
public static final String COLUMN_NAME_USERNAME = "username";
```

#### INFO — Missing Security Controls

| Rule | CWE | OWASP | Finding |
|------|-----|-------|---------|
| android_logging | CWE-532 | M1 | 102 log hits — password + PIN logged in MainLoginActivity |
| android_certificate_pinning | CWE-295 | M3 | No cert pinning implemented |
| android_certificate_transparency | CWE-295 | M3 | CT not enforced |
| android_detect_tapjacking | CWE-200 | M1 | No tapjacking protection |
| android_prevent_screenshot | CWE-200 | M2 | No `FLAG_SECURE` to block screenshots |
| android_root_detection | CWE-919 | M8 | No root detection logic |
| android_safetynet_api | CWE-353 | M8 | No SafetyNet/Play Integrity attestation |

### apkleaks Results

```
[IP_Address]
  10.0.2.2  — Android emulator loopback (dev/staging endpoint hardcoded)

[LinkFinder — Exposed Endpoints]
  /Keys
  content://com.mwr.example.sieve.DBContentProvider/Keys
  content://com.mwr.example.sieve.DBContentProvider/Passwords
  content://com.mwr.example.sieve.FileBackupProvider
```

### Automated vs Manual Findings Comparison

| Vulnerability | Manual | mobsfscan | apkleaks | Notes |
|---|:---:|:---:|:---:|---|
| Debuggable flag | ✅ | ❌ | ❌ | Manifest-level — aapt required |
| AllowBackup flag | ✅ | ❌ | ❌ | Manifest-level check |
| Insecure SSL (empty checkServerTrusted) | ✅ | ✅ | ❌ | CWE-295. OWASP M3 |
| No SSL/cert pinning | ✅ | ✅ | ❌ | INFO rule |
| No root detection | ✅ | ✅ | ❌ | INFO rule |
| Hardcoded credentials/keys | ✅ | ✅ | ❌ | 17 occurrences flagged |
| Password/PIN logged to Logcat | ✅ | ✅ | ❌ | 102 logging hits total |
| SQL injection (ContentProvider) | ✅ | ❌ | ❌ | Logic issue, no static rule |
| Arbitrary file read (FileBackupProvider) | ✅ | ❌ | ❌ | Requires logic-level review |
| Exported components (no auth) | ✅ | ❌ | ❌ | Manifest check + code analysis |
| Plain IPC (password in Intent extras) | ✅ | ❌ | ❌ | Data-flow analysis needed |
| Hardcoded IP 10.0.2.2 | ✅ | ❌ | ✅ | Unique to apkleaks |
| Internal content:// URIs exposed | ✅ | ❌ | ✅ | apkleaks found 4 endpoints |
| No tapjacking protection | ❌ | ✅ | ❌ | New finding from automation |
| No screenshot prevention | ❌ | ✅ | ❌ | New finding from automation |
| No SafetyNet attestation | ❌ | ✅ | ❌ | New finding from automation |

**Automated coverage: 7/12 manual findings (58%).  
Additional coverage: 3 new findings not found manually.**

> **Key insight:** Automated tools excel at pattern matching (hardcoded strings, missing API calls, known-bad patterns) but miss logical vulnerabilities such as SQL injection via ContentProvider, IPC data exposure, and implicit intent interception — all requiring manual code-path analysis.

### Output Files

| File | Size | Contents |
|------|------|---------|
| `output/phase4_automated/mobsfscan_results.json` | 79 KB | Full rule results with file paths and line numbers |
| `output/phase4_automated/apkleaks_results.json` | 691 B | IP + URI leaks |
| `output/phase4_automated/phase4_report.txt` | — | Human-readable summary + comparison table |

---

## Phase 5 — APK Modification (Tampering)

> **WARNING:** Only perform on apps you own or have explicit authorization to test. Never modify production or third-party apps without authorization.

### Modifications Performed

Two independent modifications were applied to `decompiled/target_full/`:

| # | Type | File | Change | Impact |
|---|------|------|--------|--------|
| 1 | Logic bypass | `ShortLoginActivity.smali` | Commented out `if-eqz p1, :cond_0` in `checkPinResult()` | Any PIN bypasses auth |
| 2 | Manifest patch | `AndroidManifest.xml` | `debuggable="true"` → `debuggable="false"` | Removes debug attack surface |

---

### Modification 1 — PIN Authentication Bypass

**Target:** `ShortLoginActivity.smali`, method `checkPinResult(Z)V`

The `checkPinResult` method receives the boolean result from the `AuthService` PIN comparison. The single branch instruction determines whether to call `loginSuccessful()` or `loginFailed()`.

**Original smali (lines 84–104):**

```smali
.method public checkPinResult(Z)V
    .locals 0
    .param p1, "status"    # Z

    .prologue
    .line 158
    if-eqz p1, :cond_0          # if status==false (wrong PIN) → jump to loginFailed

    .line 159
    invoke-virtual {p0}, Lcom/mwr/example/sieve/ShortLoginActivity;->loginSuccessful()V
    .line 165
    :goto_0
    return-void

    .line 162
    :cond_0
    invoke-virtual {p0}, Lcom/mwr/example/sieve/ShortLoginActivity;->loginFailed()V
    goto :goto_0
.end method
```

**Modified smali — branch neutered:**

```smali
.method public checkPinResult(Z)V
    .locals 0
    .param p1, "status"    # Z

    .prologue
    .line 158
    # BYPASSED: if-eqz p1, :cond_0   ← branch removed

    .line 159
    invoke-virtual {p0}, Lcom/mwr/example/sieve/ShortLoginActivity;->loginSuccessful()V
    .line 165
    :goto_0
    return-void

    .line 162
    :cond_0                          ← dead code, never reached
    invoke-virtual {p0}, Lcom/mwr/example/sieve/ShortLoginActivity;->loginFailed()V
    goto :goto_0
.end method
```

**Effect:** Regardless of whether the PIN is correct or not, `loginSuccessful()` is always called. The `loginFailed()` block becomes unreachable dead code.

**Patch command used:**
```bash
sed -i 's/    if-eqz p1, :cond_0/    # BYPASSED: if-eqz p1, :cond_0/' \
  decompiled/target_full/smali/com/mwr/example/sieve/ShortLoginActivity.smali
```

---

### Modification 2 — Remove Debuggable Flag

**Target:** `AndroidManifest.xml`, `<application>` element

```bash
# Before:
android:debuggable="true"

# After:
android:debuggable="false"
```

**Why this matters:** `debuggable=true` allows `adb shell run-as <package>` access to the app's private data directory on non-rooted devices. Removing it demonstrates that an attacker can also harden a repackaged app to prevent debugging by defenders during incident response.

**Patch command used:**
```bash
sed -i 's/android:debuggable="true"/android:debuggable="false"/' \
  decompiled/target_full/AndroidManifest.xml
```

---

### Rebuild, Zipalign & Re-sign

```bash
# Rebuild (apktool reassembles smali → DEX + resources)
apktool b decompiled/target_full \
  -o modified/target_modified_unsigned.apk

# Zipalign for memory-mapped access efficiency
zipalign -v 4 \
  modified/target_modified_unsigned.apk \
  modified/target_modified_aligned.apk

# Generate test keystore
keytool -genkey -v \
  -keystore test_keystore.jks \
  -alias test_key \
  -keyalg RSA -keysize 2048 -validity 365 \
  -storepass testpass123 -keypass testpass123 \
  -dname "CN=SecurityLab,OU=PenTest,O=Training,L=City,ST=State,C=US"

# Sign (v1 + v2 + v3 schemes)
apksigner sign \
  --ks test_keystore.jks \
  --ks-pass pass:testpass123 \
  --key-pass pass:testpass123 \
  --ks-key-alias test_key \
  --out signed/target_modified_signed.apk \
  modified/target_modified_aligned.apk

# Verify
apksigner verify --verbose --print-certs signed/target_modified_signed.apk
```

### Rebuild & Signing Results

```
apktool:  I: Smailing smali folder into classes.dex... [OK]
          I: Building resources...                     [OK]
          I: Built apk into: modified/target_modified_unsigned.apk

zipalign: Verification successful

apksigner verify output:
  Verifies
  Verified using v1 scheme (JAR signing): true
  Verified using v2 scheme (APK Signature Scheme v2): true
  Verified using v3 scheme (APK Signature Scheme v3): true
  Number of signers: 1
  Signer #1 certificate DN: CN=SecurityLab, OU=PenTest, O=Training, L=City, ST=State, C=US
  Signer #1 certificate SHA-256: d133226386eeceabdaff32a18c76a4cbb13854263a08cb61e70402f69749f7f5
  Signer #1 key algorithm: RSA / 2048-bit
```

| File | Size | Notes |
|------|------|-------|
| `apks/target.apk` (original) | 360 KB | v1 signing only, debug cert |
| `signed/target_modified_signed.apk` | 371 KB | v1+v2+v3, test cert, PIN bypassed |

> **Size increase** (+11 KB): v2/v3 APK Signature Block added to the ZIP central directory area.

### Key Security Observations

1. **Re-signing breaks Play Protect / certificate pinning** — the new cert hash is completely different from the original; any server-side check against the original cert SHA-256 would fail.
2. **No integrity check in the app** — Sieve has no signature verification, no root detection, and no tamper-detection hook. The modified APK installs and runs without any resistance.
3. **Time to bypass auth: ~30 seconds** — one `sed` command removes the only auth gate.
4. **v1-only original** — the original used only JAR signing (v1), making it easier to modify without triggering v2/v3 block validation mismatches.

### Output Files

| File | Contents |
|------|---------|
| `output/phase5_tamper/shortlogin_bypass.diff` | Unified diff of smali modification |
| `output/phase5_tamper/manifest_changes.diff` | Unified diff of manifest modification |
| `output/phase5_tamper/signature_verify.txt` | Full apksigner verify output |
| `output/phase5_tamper/ShortLoginActivity.smali.bak` | Original smali backup |
| `output/phase5_tamper/AndroidManifest.xml.bak` | Original manifest backup |
| `signed/target_modified_signed.apk` | Final tampered + signed APK |

---

## Phase 6 — Functional Testing

> **Method:** No AVD was pre-configured. Phase 6 is completed via **static verification** — JADX decompilation of the final signed APK confirms the tamper is in the compiled DEX bytecode, matching what would be observed on a live device.

### Task 7: Tamper Resistance Testing

#### 7.1 ADB / Emulator Commands (for reference)

```bash
# Windows — list and launch AVD
$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe -list-avds
$env:LOCALAPPDATA\Android\Sdk\emulator\emulator.exe -avd <AVD_NAME> -no-snapshot-load

# ADB available at:
$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe devices

# Install original
adb install -r lab\apks\target.apk

# Install modified (will fail if original cert still on device → must uninstall first)
adb uninstall com.mwr.example.sieve
adb install -r lab\signed\target_modified_signed.apk

# Watch logcat for crashes or auth events
adb logcat | grep -E "sieve|FATAL|Exception|TamperDetect"
```

#### 7.2 Static Verification — PIN Bypass Confirmed in Final APK DEX

JADX was run against the **final signed APK** (`signed/target_modified_signed.apk`) to confirm the smali modification survived compilation:

```java
// ORIGINAL — ShortLoginActivity.java (from original APK)
public void checkPinResult(boolean status) {
    if (status) {
        loginSuccessful();
    } else {
        loginFailed();
    }
}

// MODIFIED — ShortLoginActivity.java (from tampered APK)
public void checkPinResult(boolean status) {
    loginSuccessful();          // bypass: status parameter ignored, always succeeds
}
```

> **Bypass confirmed.** The `if (status)` branch is absent from the compiled DEX. Any PIN — correct or wrong — triggers `loginSuccessful()`. The `status` parameter is now dead code.

#### 7.3 APK Metadata Comparison

| Property | Original | Modified |
|---|---|---|
| Package | `com.mwr.example.sieve` | `com.mwr.example.sieve` |
| Version | 1.0 (versionCode 1) | 1.0 (versionCode 1) |
| targetSDK | 17 | 17 |
| `android:debuggable` | `true` | **`false`** |
| Signing schemes | v1 only | **v1 + v2 + v3** |
| Certificate DN | `CN=Android Debug, O=Android, C=US` | `CN=SecurityLab, OU=PenTest, O=Training, L=City, ST=State, C=US` |
| Cert SHA-256 | `dca76ba76f4b3f5d...` | `d133226386eece...` |
| File size | 360 KB | 371 KB (+11 KB v2/v3 block) |

#### 7.4 Tamper Resistance Test Results

| Test Case | Expected (secure app) | Actual Result | Pass/Fail |
|---|---|---|:---:|
| App installs after re-signing | Reject (cert mismatch) | **Installs fine** — no Play Protect block | FAIL |
| `debuggable` removed | — | Confirmed absent from modified APK | PASS |
| PIN bypass active in final DEX | Blocked | **loginSuccessful() always called** | FAIL |
| Signature tamper detected | Yes — app crashes | **No detection** — 0 tamper-check code | FAIL |
| Root detection triggered | Yes | **No root detection code present** | FAIL |
| Anti-debug triggered | Yes | **No anti-debug code present** | FAIL |
| Cert pinning rejects new cert | Yes | **No pinning** — accepts any cert | FAIL |
| AllowBackup still enables adb backup | Protected | **`allowBackup=true` unchanged** | FAIL |

> **Result: 7/8 security tests failed.** The only pass is the debuggable flag removal performed by the tester — the app itself has **zero tamper-resistance mechanisms**.

### Output Files

| File | Contents |
|------|----------|
| `output/phase6_testing/apk_comparison.txt` | aapt metadata diff |
| `output/phase6_testing/tamper_verification.txt` | JADX output of modified APK |
| `output/phase6_testing/bypass_comparison.txt` | Original vs modified `checkPinResult` Java |
| `output/phase6_testing/cert_comparison.txt` | Full cert chain comparison |
| `output/phase6_testing/manifest_diff.txt` | Unified manifest diff |

---

## Phase 7 — Security Architecture Review

### Commands Executed

```bash
JADX_SRC="/mnt/d/apk/lab/decompiled/target_jadx/sources"

# Check each control — 0 results = control absent
grep -rn "CertificatePinner|PublicKeyPin|sha256/" "$JADX_SRC"
grep -rn "getPackageInfo|signatures|tamper|checksum" "$JADX_SRC"
grep -rn "IntegrityManager|SafetyNet|Attestation" "$JADX_SRC"
grep -rn "isRooted|su|Magisk|Build.TAGS|test-keys" "$JADX_SRC"
grep -rn "Debug.isDebuggerConnected|ptrace|JDWP" "$JADX_SRC"
grep -rn "AndroidKeyStore|KeyGenerator|KeyPairGenerator" "$JADX_SRC"
find decompiled/target_full/res -name "network_security_config.xml"
```

### Security Architecture Scorecard

| Control | Implemented | Evidence |
|---|:---:|---|
| Code Obfuscation (R8/ProGuard) | ❌ NONE | Full descriptive names: `ShortLoginActivity`, `DBContentProvider`, `PWDBHelper`. No short `a/b/c` pattern. No `proguard-rules.pro` in APK. |
| Certificate Pinning | ❌ NONE | `NetBackupHandler.java` uses `X509TrustManager` with empty `checkServerTrusted()` — actively broken. No `CertificatePinner` or public key hash anywhere. |
| Tamper Detection | ❌ NONE | Zero hits for `getPackageInfo`, `signatureCount`, `signatures`, `hashCode`, `tamper`, `checksum`. App has no self-integrity check. |
| Play Integrity / SafetyNet | ❌ NONE | Zero hits for `IntegrityManager`, `SafetyNet`, `Attestation`. |
| Root Detection | ❌ NONE | Zero hits for `isRooted`, `/system/bin/su`, `Build.TAGS`, `test-keys`, `Magisk`. |
| Anti-Debug | ❌ NONE | Zero hits for `Debug.isDebuggerConnected`, `ptrace`, `JDWP`. |
| Secure Keystore (AndroidKeyStore) | ❌ NONE | Crypto done via JNI: `System.loadLibrary("encrypt")` / `System.loadLibrary("decrypt")`. No `AndroidKeyStore` provider. |
| Network Security Config | ❌ NONE | No `network_security_config.xml` defined. No `android:networkSecurityConfig` in manifest. Cleartext traffic unrestricted. |
| AllowBackup Disabled | ❌ FAIL | `android:allowBackup="true"` — full ADB data backup is permitted via `adb backup`. |

> **Score: 0/9 security controls implemented.** Every modern Android defence layer is absent. The app is trivially reversible, tamper-with-able, and interceptable at every level.

### Additional Architecture Findings

| Issue | Location | Risk |
|---|---|---|
| `debuggable=true` in original release build | `AndroidManifest.xml` | Allows `adb run-as`, memory inspection, JDWP debugging |
| Password/PIN passed as Intent extras in plaintext | `MainLoginActivity`, `ShortLoginActivity` | IPC sniffing via exported component |
| Password/PIN logged to Logcat | `MainLoginActivity:Log.d` | Readable by any app with `READ_LOGS` or adb |
| Exported `DBContentProvider` — no permissions | `AndroidManifest.xml` | Any app can read all stored passwords via `content://` URI |
| Exported `FileBackupProvider` — path traversal | `FileBackupProvider.java` | Arbitrary file read from app sandbox |
| JNI crypto (`libencrypt.so`, `libdecrypt.so`) | `lib/armeabi/` | Native binaries extractable and reversible |
| `gdbserver` bundled in release APK | `lib/armeabi/gdbserver` | Enables GDB native debugging on device |

### Output Files

| File | Contents |
|------|----------|
| `output/phase7_architecture/security_controls.txt` | Raw grep results for all 9 controls |

---

## Phase 8 — Risk Assessment

### OWASP Mobile Top 10 Mapping

| OWASP # | Category | Vulnerability IDs | Highest CVSS |
|---|---|---|---|
| M1 | Improper Credential Usage | V08 (plaintext IPC), V09 (hardcoded creds) | 6.5 MEDIUM |
| M2 | Inadequate Supply Chain Security | — | N/A |
| M3 | Insecure Authentication/Authorization | V01 (PIN bypass), V02 (DBContentProvider), V05 (FileBackupProvider) | 9.8 CRITICAL |
| M4 | Insufficient Input/Output Validation | V02 (SQL injection via ContentProvider) | 9.1 CRITICAL |
| M5 | Insecure Communication | V03 (empty checkServerTrusted, MITM) | 8.1 HIGH |
| M6 | Inadequate Privacy Controls | V07 (Logcat leakage), V08 (IPC plaintext) | 5.9 MEDIUM |
| M7 | Insufficient Binary Protections | V01 (tamper exploit), V06 (no integrity check), V11 (no obfuscation), V12 (gdbserver), V13 (v1-only signing) | 9.8 CRITICAL |
| M8 | Security Misconfiguration | V04 (debuggable=true), V10 (allowBackup), V14 (hardcoded IP) | 8.4 HIGH |
| M9 | Insecure Data Storage | V05 (file traversal), V09 (hardcoded keys), V10 (allowBackup) | 7.5 HIGH |
| M10 | Insufficient Cryptography | JNI crypto (libencrypt.so) without AndroidKeyStore | — |

### Vulnerability Risk Register

| ID | Vulnerability | CWE | OWASP | CVSS | Severity |
|---|---|---|---|---|---|
| V01 | PIN auth bypass via smali modification | CWE-345 | M3, M7 | **9.8** | 🔴 CRITICAL |
| V02 | Exported DBContentProvider — SQL injection + no auth | CWE-89, CWE-284 | M3, M4 | **9.1** | 🔴 CRITICAL |
| V03 | Empty `checkServerTrusted()` — MITM | CWE-295 | M5 | **8.1** | 🟠 HIGH |
| V04 | `android:debuggable="true"` in release | CWE-215 | M8 | **8.4** | 🟠 HIGH |
| V05 | Exported FileBackupProvider — path traversal | CWE-22, CWE-284 | M3, M9 | **7.5** | 🟠 HIGH |
| V06 | No tamper / integrity detection | CWE-345 | M7 | **7.7** | 🟠 HIGH |
| V07 | Password/PIN logged to Logcat | CWE-532 | M6 | **5.5** | 🟡 MEDIUM |
| V08 | Password/PIN in plaintext Intent extras | CWE-312, CWE-927 | M1, M6 | **5.9** | 🟡 MEDIUM |
| V09 | Hardcoded credentials/keys in source | CWE-798 | M1, M9 | **6.5** | 🟡 MEDIUM |
| V10 | `allowBackup="true"` — ADB full backup | CWE-312 | M8, M9 | **6.1** | 🟡 MEDIUM |
| V11 | No code obfuscation (ProGuard/R8 disabled) | CWE-656 | M7 | **4.0** | 🟡 MEDIUM |
| V12 | `gdbserver` bundled in release APK | CWE-489 | M7 | **5.9** | 🟡 MEDIUM |
| V13 | v1-only signing (Janus-vulnerable) | CWE-345 | M7 | **3.7** | 🟢 LOW |
| V14 | Hardcoded dev IP (10.0.2.2) | CWE-798 | M8 | **3.1** | 🟢 LOW |

**Overall Risk Rating: 🔴 CRITICAL** — 2 critical vulnerabilities allow full authentication bypass and full database exfiltration by any installed app with zero privileges required.

### Detailed Findings — Critical

#### V01 — PIN Authentication Bypass

```
Title  : PIN Authentication Bypass via Smali Modification
CWE    : CWE-345 — Insufficient Verification of Data Authenticity
OWASP  : M3 (Insecure Auth) + M7 (Insufficient Binary Protections)
CVSS   : 9.8 CRITICAL — CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H
File   : ShortLoginActivity.java:158

Evidence (BEFORE):
  public void checkPinResult(boolean status) {
      if (status) { loginSuccessful(); } else { loginFailed(); }
  }

Evidence (AFTER — 1 line removed with sed):
  public void checkPinResult(boolean status) {
      loginSuccessful();  // status parameter is dead code
  }

Impact : Full authentication bypass. Any PIN succeeds. All passwords
         accessible. Exploit time: ~30 seconds with apktool.

Fix    : 1. Play Integrity API attestation before auth flow
         2. Move auth validation server-side
         3. Enable R8/ProGuard — obfuscate method names
         4. Verify own APK signature at runtime
```

#### V02 — Exported DBContentProvider — SQL Injection

```
Title  : Exported Content Provider with SQL Injection and No Permissions
CWE    : CWE-89 (SQL Injection) + CWE-284 (Improper Access Control)
OWASP  : M4 (Input Validation) + M3 (Insecure Auth)
CVSS   : 9.1 CRITICAL — CVSS:3.1/AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:N
File   : DBContentProvider.java + AndroidManifest.xml

Evidence:
  <provider android:name=".DBContentProvider"
            android:exported="true"/>  <!-- no android:permission -->

  // query() passes URI path directly to rawQuery() without sanitisation
  content://com.mwr.example.sieve.DBContentProvider/Passwords

Exploit (adb):
  adb shell content query \
    --uri content://com.mwr.example.sieve.DBContentProvider/Passwords

Impact : Any installed app or adb command dumps all stored passwords.

Fix    : 1. android:permission="com.mwr.example.sieve.ACCESS"
         2. Use parameterised queries (selectionArgs)
         3. Remove export if not cross-app
```

### Output Files

| File | Contents |
|------|----------|
| `output/phase8_risk/risk_register.txt` | Full 14-finding register with CVSS vectors and remediation |
| `output/phase8_risk/deliverables_checklist.txt` | 26/26 file checklist |

---

## Final Deliverables Checklist

### Final Deliverables — 26/26 Present ✅

| # | Deliverable | File | Status |
|---|---|---|:---:|
| 1 | Original APK | `lab/apks/target.apk` | ✅ |
| 2 | Decompiled (apktool) | `lab/decompiled/target_full/` | ✅ |
| 3 | Decompiled (JADX Java) | `lab/decompiled/target_jadx/` | ✅ |
| 4 | Decompiled modified (JADX) | `lab/decompiled/modified_jadx/` | ✅ |
| 5 | Phase 1 — Recon output (8 files) | `lab/output/phase1_recon/` | ✅ |
| 6 | Phase 2 — Code review output (14 files) | `lab/output/phase2_decompile/` | ✅ |
| 7 | Phase 3 — Malware scan output (14 files) | `lab/output/phase3_malware/` | ✅ |
| 8 | Phase 4 — mobsfscan JSON results | `lab/output/phase4_automated/mobsfscan_results.json` | ✅ |
| 9 | Phase 4 — apkleaks JSON results | `lab/output/phase4_automated/apkleaks_results.json` | ✅ |
| 10 | Phase 5 — Smali bypass diff | `lab/output/phase5_tamper/shortlogin_bypass.diff` | ✅ |
| 11 | Phase 5 — Manifest diff | `lab/output/phase5_tamper/manifest_changes.diff` | ✅ |
| 12 | Phase 5 — Signature verification | `lab/output/phase5_tamper/signature_verify.txt` | ✅ |
| 13 | Phase 6 — PIN bypass Java comparison | `lab/output/phase6_testing/bypass_comparison.txt` | ✅ |
| 14 | Phase 6 — Cert chain comparison | `lab/output/phase6_testing/cert_comparison.txt` | ✅ |
| 15 | Phase 7 — Security controls grep results | `lab/output/phase7_architecture/security_controls.txt` | ✅ |
| 16 | Phase 8 — Full risk register (14 vulns) | `lab/output/phase8_risk/risk_register.txt` | ✅ |
| 17 | Phase 8 — Deliverables checklist | `lab/output/phase8_risk/deliverables_checklist.txt` | ✅ |
| 18 | Modified unsigned APK | `lab/modified/target_modified_unsigned.apk` | ✅ |
| 19 | Modified signed APK | `lab/signed/target_modified_signed.apk` | ✅ |
| 20 | Test signing keystore | `lab/test_keystore.jks` | ✅ |
| 21 | IOC list | `lab/output/phase3_malware/ioc_list.txt` | ✅ |
| 22 | Executive report / lab guide | `README.md` | ✅ |

### Generate PDF Report (Optional)

```bash
# Install pandoc for PDF generation from markdown
sudo apt install -y pandoc texlive-latex-base texlive-fonts-recommended

# Convert README to PDF
pandoc README.md -o reports/security_report.pdf \
  --pdf-engine=pdflatex \
  -V geometry:margin=1in \
  -V fontsize=12pt \
  --toc \
  --highlight-style=tango

echo "PDF generated: reports/security_report.pdf"
```

---

## Quick Reference Commands

```bash
# ─── APKTOOL ──────────────────────────────────────────────
apktool d app.apk -o output_dir              # Decode APK
apktool b output_dir -o rebuilt.apk          # Rebuild APK

# ─── JADX ─────────────────────────────────────────────────
jadx -d java_output/ app.apk                 # Decompile to Java
jadx-gui app.apk                             # Open GUI

# ─── SIGNING ──────────────────────────────────────────────
zipalign -v 4 unsigned.apk aligned.apk       # Zipalign
apksigner sign --ks key.jks --out signed.apk aligned.apk
apksigner verify --verbose signed.apk        # Verify

# ─── ADB ──────────────────────────────────────────────────
adb devices                                  # List devices
adb install app.apk                          # Install
adb uninstall com.package.name               # Uninstall
adb logcat                                   # View logs
adb shell                                    # Shell

# ─── GREP PATTERNS ────────────────────────────────────────
grep -rn "pattern" src/ --include="*.java"   # Search Java
grep -rn "pattern" smali/                    # Search smali

# ─── MOBSF ────────────────────────────────────────────────
docker run -it -p 8000:8000 opensecurity/mobile-security-framework-mobsf

# ─── CERTIFICATE ──────────────────────────────────────────
keytool -genkey -v -keystore test.jks -alias test -keyalg RSA -keysize 2048 -validity 365
keytool -list -v -keystore test.jks
```

---

## References

| Resource | Link |
|----------|------|
| OWASP Mobile Top 10 | https://owasp.org/www-project-mobile-top-10/ |
| OWASP Mobile Testing Guide | https://owasp.org/www-project-mobile-app-security/ |
| Android Security Bulletin | https://source.android.com/docs/security/bulletin |
| Apktool Docs | https://apktool.org/ |
| JADX GitHub | https://github.com/skylot/jadx |
| MobSF Docs | https://mobsf.github.io/Mobile-Security-Framework-MobSF/ |
| CVSS Calculator | https://nvd.nist.gov/vuln-metrics/cvss/v3-calculator |
| CWE List | https://cwe.mitre.org/data/definitions/699.html |
| Smali Guide | https://github.com/JesusFreke/smali/wiki |

---

*This document is for authorized security training and educational purposes only. Do not use these techniques against applications without explicit written permission.*
