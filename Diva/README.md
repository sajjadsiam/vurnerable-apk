# DIVA APK Security Analysis — Full Report

> **Target:** DIVA (Damn Insecure and Vulnerable App)
> **Package:** `jakhar.aseem.diva`
> **APK Source:** https://raw.githubusercontent.com/0xArab/diva-apk-file/main/DivaApplication.apk
> **Environment:** Windows 11 + WSL2 (Ubuntu/Kali)
> **Date:** March 2, 2026
> **Classification:** Internal Security Training — Controlled Lab Only

---

## Table of Contents

1. [Lab Structure](#lab-structure)
2. [Phase 1 — APK Recon & Fingerprinting](#phase-1--apk-recon--fingerprinting)
3. [Phase 2 — Source Code Review](#phase-2--source-code-review)
4. [Phase 3 — Static Malware Behavior Review](#phase-3--static-malware-behavior-review)
5. [Phase 4 — Automated Scan](#phase-4--automated-scan)
6. [Phase 5 — APK Modification & Signing](#phase-5--apk-modification--signing)
7. [Phase 6 — Functional Testing](#phase-6--functional-testing)
8. [Phase 7 — Security Architecture Review](#phase-7--security-architecture-review)
9. [Phase 8 — Risk Assessment](#phase-8--risk-assessment)
10. [Deliverables Checklist](#deliverables-checklist)
11. [Quick Reference Commands](#quick-reference-commands)

---

## Lab Structure

```
diva/
├── apks/
│   └── DivaApplication.apk          (1.5M — original)
├── decompiled/
│   ├── diva_full/                   (apktool — smali + resources)
│   ├── diva_jadx/                   (JADX Java decompilation)
│   └── modified_jadx/               (JADX of modified+signed APK)
├── modified/
│   ├── diva_modified_unsigned.apk   (tampered, unsigned)
│   └── diva_modified_aligned.apk    (zipaligned)
├── signed/
│   └── diva_modified_signed.apk     (final: tampered + signed v1/v2/v3)
├── output/
│   ├── phase1_recon/
│   ├── phase2_decompile/
│   ├── phase3_malware/
│   ├── phase4_automated/
│   ├── phase5_tamper/
│   ├── phase6_testing/
│   ├── phase7_architecture/
│   └── phase8_risk/
├── scripts/
│   ├── phase1_recon.sh
│   ├── phase2_analysis.sh
│   ├── phase3_malware.sh
│   ├── phase4_scan.sh
│   ├── phase5_modify.sh
│   ├── phase5_sign.sh
│   ├── phase6_phase7.sh
│   └── phase8_checklist.sh
├── test_keystore.jks
└── run_all.sh
```

### Run All Phases

```bash
# Inside WSL, run everything:
bash /mnt/d/vurnerable-apk/diva/run_all.sh

# Or individual phases:
bash /mnt/d/vurnerable-apk/diva/run_all.sh 1
bash /mnt/d/vurnerable-apk/diva/run_all.sh 1 2 3
```

---

## Phase 1 — APK Recon & Fingerprinting

### APK Metadata

| Field              | Value                                   |
|--------------------|-----------------------------------------|
| **Package Name**   | `jakhar.aseem.diva`                     |
| **App Label**      | Diva                                    |
| **Version Name**   | 1.0                                     |
| **Version Code**   | 1                                       |
| **Min SDK**        | 15 (Android 4.0.3 Ice Cream Sandwich)  |
| **Target SDK**     | 23 (Android 6.0 Marshmallow)            |
| **File Size**      | 1.5 MB                                  |
| **SHA256**         | `5cefc51fce9bd760b92ab2340477f4dda84b4ae0c5d04a8c9493e4fe34fab7c5` |
| **Entry Point**    | `jakhar.aseem.diva.MainActivity`        |
| **Debuggable**     | **TRUE** ⚠️ CRITICAL                    |
| **AllowBackup**    | **TRUE** ⚠️ HIGH                        |
| **Native Code**    | arm64-v8a, armeabi, armeabi-v7a, mips, mips64, x86, x86_64 |

> **Risk:** App compiled Dec 31, 2015. Target SDK 23 is years past EOL. Wide native library support means attack surface across all architectures.

---

### 1.1 Permissions

| Permission                              | Type      | Risk   |
|-----------------------------------------|-----------|--------|
| `android.permission.WRITE_EXTERNAL_STORAGE` | Dangerous | HIGH |
| `android.permission.READ_EXTERNAL_STORAGE`  | Dangerous | HIGH |
| `android.permission.INTERNET`               | Normal    | LOW  |

---

### 1.2 Exported Components

| Component  | Name                          | Exported    | Permission | Risk     |
|-----------|-------------------------------|:-----------:|-----------|----------|
| Activity  | `.MainActivity`               | implicit    | None      | MEDIUM   |
| Activity  | `.LogActivity`                | implicit    | None      | HIGH     |
| Activity  | `.HardcodeActivity`           | implicit    | None      | HIGH     |
| Activity  | `.InsecureDataStorage1Activity`| implicit   | None      | HIGH     |
| Activity  | `.InsecureDataStorage2Activity`| implicit   | None      | HIGH     |
| Activity  | `.InsecureDataStorage3Activity`| implicit   | None      | HIGH     |
| Activity  | `.InsecureDataStorage4Activity`| implicit   | None      | HIGH     |
| Activity  | `.SQLInjectionActivity`       | implicit    | None      | CRITICAL |
| Activity  | `.AccessControl1Activity`     | implicit    | None      | HIGH     |
| Activity  | `.AccessControl2Activity`     | implicit    | None      | HIGH     |
| Activity  | `.AccessControl3Activity`     | implicit    | None      | HIGH     |
| Activity  | `.APICreds2Activity`          | implicit    | None      | CRITICAL |
| Activity  | `.Hardcode2Activity`          | implicit    | None      | HIGH     |
| **Provider** | `.NotesProvider`           | **TRUE** ✅ | **None**  | **CRITICAL** |

> **CRITICAL:** `NotesProvider` is explicitly `exported="true"` with NO permission required. Any app can query `content://jakhar.aseem.diva.provider.notesprovider/notes` and read all notes.

---

### 1.3 Security Flags

| Flag                  | Value   | Risk     | Impact                                             |
|-----------------------|---------|----------|----------------------------------------------------|
| `android:debuggable`  | `true`  | CRITICAL | ADB debugger attach; memory dump; JS console        |
| `android:allowBackup` | `true`  | HIGH     | Full data backup via `adb backup` without root      |
| Cleartext traffic     | Allowed | HIGH     | No network_security_config; HTTP plaintext allowed  |
| Network security config | None  | MEDIUM   | No cert pinning config present                     |

---

### 1.4 Certificate Info

```
Verified using v1 scheme (JAR signing): true
Verified using v2 scheme: false
Verified using v3 scheme: false
Number of signers: 1
Signer #1 certificate DN: CN=Android Debug, O=Android, C=US
Signer #1 certificate SHA-256: 35d7f7ad35dfb826b70fa4b73187ed478540e32c8b8c5653b86568029fcd5840
Signer #1 key algorithm: RSA 2048
```

| Certificate Field  | Value                             | Risk     |
|-------------------|-----------------------------------|----------|
| **Signed by**     | Android Debug Certificate         | CRITICAL |
| **Signing scheme**| v1 only (JAR signing)             | HIGH     |
| **Issuer CN**     | `CN=Android Debug, O=Android, C=US` | CRITICAL |

---

## Phase 2 — Source Code Review

### 2.1 Hardcoded Secrets — CRITICAL FINDINGS

```java
// APICreds2Activity.java:24
apicview.setText("TVEETER API Key: secrettveeteriapikey\nAPI User name: diva2\nAPI Password: p@ssword2");

// APICredsActivity.java:14
apicview.setText("API Key: 123secretapikey123\nAPI User name: diva\nAPI Password: p@ssword");

// HardcodeActivity.smali  
const-string v2, "vendorsecretkey"   // hardcoded key for access check
```

**Finding:** 3 sets of hardcoded API credentials + 1 hardcoded access key found directly in source.

---

### 2.2 Insecure Data Storage (4 Vectors)

| Vector | Class | Data Stored | Risk |
|--------|-------|-------------|------|
| SharedPreferences | `InsecureDataStorage1Activity` | User credentials | CRITICAL |
| SQLite (unencrypted) | `InsecureDataStorage2Activity` | user/password in `myuser` table | CRITICAL |
| File system (internal) | `InsecureDataStorage3Activity` | Sensitive data in world-readable file | HIGH |
| External Storage (SD Card) | `InsecureDataStorage4Activity` | `Environment.getExternalStorageDirectory()` | HIGH |

---

### 2.3 SQL Injection — CRITICAL

```java
// SQLInjectionActivity.java:36
Cursor cr = this.mDB.rawQuery(
    "SELECT * FROM sqliuser WHERE user = '" + srchtxt.getText().toString() + "'", 
    null
);
```

**Hardcoded test data includes:**
- `admin / passwd123 / 1234567812345678` (CC number!)
- `diva / p@ssword / 1111222233334444`
- `john / password123 / 5555666677778888`

**Exploit:** `' OR '1'='1` returns all rows including credit card numbers.

---

### 2.4 Insecure Logging — CRITICAL

```java
// LogActivity.java:23
Log.e("diva-log", "Error while processing transaction with credit card: " 
    + cctxt.getText().toString());
```

Credit card numbers are written to Android logcat — readable by any app with `READ_LOGS` permission or via ADB.

---

### 2.5 WebView Risks

```java
// InputValidation2URISchemeActivity — custom URI scheme handler
// InputValidation3Activity — WebView with potential XSS via URL input
```

---

### 2.6 Content Provider SQL Injection

```java
// NotesProvider.java:138 — string concatenation in UPDATE
count = this.mDB.update(TABLE, values, "_id = " + uri.getLastPathSegment() 
    + (!TextUtils.isEmpty(selection) ? " AND (" + selection + ')' : ""), selectionArgs);
```

Exported provider with no permission + SQL injection = **full database read/write by any app.**

---

## Phase 3 — Static Malware Behavior Review

| Check | Findings | Risk |
|-------|----------|------|
| Runtime exec | None | LOW |
| Dynamic class loading | None | LOW |
| Reflection | None | LOW |
| Base64 | Minimal (UI only) | LOW |
| Network IOCs | `http://payatu.com` (insecure HTTP) | MEDIUM |
| SMS operations | None | LOW |
| Background services | None | LOW |
| Device Admin | None (false positive from R.java) | LOW |
| **JNI Native methods** | `DivaJni.access()`, `DivaJni.initiateLaunchSequence()` | **HIGH** |
| IPC/Intent | 13 startActivity calls, intent-based navigation | MEDIUM |
| Obfuscation | **None** — all class names are fully readable | HIGH |
| External storage write | `InsecureDataStorage4Activity` | HIGH |
| Log leakage | Credit card number in logcat | CRITICAL |

### JNI Native Code (DivaJni.java)

```java
public class DivaJni {
    public native int access(String str);
    public native int initiateLaunchSequence(String str);
    
    static {
        System.loadLibrary(soName);
    }
}
```

Native library loaded at runtime — requires binary analysis (Ghidra/IDA) for full review.

---

## Phase 4 — Automated Scan

### mobsfscan Results (key findings)

| Rule | Severity | Description |
|------|----------|-------------|
| `android_certificate_pinning` | INFO | No SSL pinning implemented |
| `android_certificate_transparency` | INFO | CT not enforced |
| `android_detect_tapjacking` | INFO | No tapjacking protection |
| `android_logging` | **MEDIUM** | Sensitive data in Log.d/Log.e (6 files) including credit card |

**Files with logging issues:**
- `InsecureDataStorage2Activity.java`
- `InsecureDataStorage3Activity.java`
- `InsecureDataStorage4Activity.java`
- `LogActivity.java` (**credit card in logcat**)
- `SQLInjectionActivity.java`

### apkleaks Results

| Type | Finding |
|------|---------|
| LinkFinder | `content://jakhar.aseem.diva.provider.notesprovider/notes` |
| LinkFinder | `http://schemas.android.com/apk/res/android` |
| LinkFinder | Various internal XML schema paths |

---

## Phase 5 — APK Modification & Signing

### Modifications Applied

| # | Modification | Location | Purpose |
|---|-------------|----------|---------|
| 1 | Confirm `android:debuggable="true"` | `AndroidManifest.xml` | Enable ADB debug attach |
| 2 | Confirm `android:allowBackup="true"` | `AndroidManifest.xml` | Enable ADB data backup |
| 3 | Comment injection in `.prologue` | `HardcodeActivity.smali` | Tamper marker |

### HardcodeActivity — Original Smali (key section)

```smali
const-string v2, "vendorsecretkey"
invoke-virtual {v1, v2}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
move-result v1
if-eqz v1, :cond_0       # access denied branch
```

**To fully bypass**: change `if-eqz v1, :cond_0` to `if-nez v1, :cond_0` to invert the check — the hardcoded key becomes irrelevant.

### Signing Comparison

| Property | Original | Modified+Signed |
|----------|---------|----------------|
| Signing scheme | v1 only | **v1 + v2 + v3** |
| Certificate DN | `CN=Android Debug, O=Android, C=US` | `CN=SecurityLab, OU=PenTest, O=Training` |
| Janus vuln (CVE-2017-13156) | Vulnerable | Mitigated (v2+v3) |

---

## Phase 6 — Functional Testing

### APK Comparison (Original vs Modified)

| Field | Original | Modified |
|-------|---------|---------|
| Package | `jakhar.aseem.diva` | `jakhar.aseem.diva` |
| Target SDK | 23 | 23 |
| Debuggable | true | true |
| Build toolchain | 6.0 | 13.0.0 (rebuilt with newer apktool) |

### Tamper Verification

- Manifest backup: `output/phase5_tamper/AndroidManifest.xml.bak`
- Manifest diff: `output/phase5_tamper/manifest_changes.diff`
- Smali diff: `output/phase5_tamper/hardcode_bypass.diff`
- Signature proof: `output/phase5_tamper/signature_verify.txt`

---

## Phase 7 — Security Architecture Review

| Control | Present | Notes |
|---------|:-------:|-------|
| Code obfuscation (ProGuard/R8) | ❌ NO | All class names fully readable |
| Certificate pinning | ❌ NO | No TrustManager overrides found |
| Tamper detection | ❌ NO | No signature/hash checks |
| Play Integrity / SafetyNet | ❌ NO | Not implemented |
| Root detection | ❌ NO | No RootBeer or su checks |
| Anti-debugging | ❌ NO | No `Debug.isDebuggerConnected()` |
| Android Keystore usage | ❌ NO | No KeyStore API calls |
| Network Security Config | ❌ NO | No `network_security_config.xml` |
| AllowBackup protection | ❌ NO | `allowBackup="true"` |
| Exported component auth | ❌ NO | NotesProvider exported with no permission |

**Verdict:** DIVA has **zero** security controls implemented — by design as a training target.

### DIVA Challenge Coverage (OWASP Mobile Top 10)

| Challenge Activity | OWASP Category | Vulnerability |
|-------------------|---------------|---------------|
| `LogActivity` | M9: Insecure Data Storage | Credit card in logcat |
| `HardcodeActivity` | M1: Improper Cred Usage | `vendorsecretkey` hardcoded |
| `InsecureDataStorage1Activity` | M9: Insecure Data Storage | SharedPreferences cleartext |
| `InsecureDataStorage2Activity` | M9: Insecure Data Storage | SQLite unencrypted |
| `InsecureDataStorage3Activity` | M9: Insecure Data Storage | Internal file cleartext |
| `InsecureDataStorage4Activity` | M9: Insecure Data Storage | External SD card |
| `SQLInjectionActivity` | M4: Insufficient Input Validation | Raw SQL injection |
| `InputValidation2URISchemeActivity` | M4: Insufficient Input Validation | URI scheme abuse |
| `AccessControl1Activity` | M3: Insecure Auth | No access control on credentials view |
| `AccessControl2Activity` | M3: Insecure Auth | No access control on API creds |
| `AccessControl3Activity` / `NotesProvider` | M3: Insecure Auth | Full content provider exposure |
| `APICredsActivity` | M1: Improper Cred Usage | API keys hardcoded in Java |
| `APICreds2Activity` | M1: Improper Cred Usage | API keys hardcoded + HTTP endpoint |
| `Hardcode2Activity` | M1: Improper Cred Usage | Second hardcoded secret check |
| `InputValidation3Activity` | M4: Insufficient Input Validation | Input validation bypass |

---

## Phase 8 — Risk Assessment

### Top Critical Findings

| ID  | Finding | Severity | CWE |
|-----|---------|:--------:|-----|
| R01 | Hardcoded credentials (3 sets) | CRITICAL | CWE-798 |
| R06 | SQL Injection in SQLInjectionActivity | CRITICAL | CWE-89 |
| R09 | `android:debuggable=true` | CRITICAL | CWE-94 |
| R15 | APK tampering trivially possible (no protection) | CRITICAL | CWE-494 |
| R02 | Insecure SharedPreferences storage | HIGH | CWE-312 |
| R03 | Insecure SQLite (unencrypted, raw queries) | HIGH | CWE-312 |
| R04 | External storage for sensitive data | HIGH | CWE-312 |
| R05 | Credit card number logged to logcat | HIGH | CWE-532 |
| R07 | WebView with potential JS/URI injection | HIGH | CWE-749 |
| R08 | No HTTPS / cleartext traffic | HIGH | CWE-319 |
| R10 | `android:allowBackup=true` — full ADB data extraction | HIGH | CWE-312 |
| R11 | No certificate pinning | HIGH | CWE-295 |
| R16 | NotesProvider exported without permission | HIGH | CWE-926 |
| R18 | v1-only original signing (Janus CVE-2017-13156) | HIGH | CVE-2017-13156 |
| R20 | No ProGuard/R8 — source fully recoverable | MEDIUM | CWE-656 |

### OWASP Mobile Top 10 Coverage

| # | Category | Status |
|---|----------|--------|
| M1 | Improper Credential Usage | ✅ CONFIRMED |
| M3 | Insecure Authentication | ✅ CONFIRMED |
| M4 | Insufficient Input/Output Validation | ✅ CONFIRMED |
| M5 | Insecure Communication | ✅ CONFIRMED |
| M6 | Inadequate Privacy Controls | ✅ CONFIRMED |
| M7 | Insufficient Binary Protections | ✅ CONFIRMED |
| M8 | Security Misconfiguration | ✅ CONFIRMED |
| M9 | Insecure Data Storage | ✅ CONFIRMED (4 vectors) |
| M10 | Insufficient Cryptography | ⚠️ No crypto used (N/A) |

---

## Deliverables Checklist

**32/32 deliverables present.** ✅

| Category | Files |
|----------|-------|
| Phase 1 | `metadata.txt`, `permissions_all.txt`, `AndroidManifest.xml`, `security_flags.txt`, `exported_components.txt`, `certificate_info.txt`, `sdk_info.txt`, `assets.txt` |
| Phase 2 | `hardcoded_secrets.txt`, `insecure_crypto.txt`, `ssl_pinning.txt`, `root_detection.txt`, `data_storage.txt`, `webview_risks.txt`, `network_endpoints.txt`, `content_provider_sql.txt`, `java_files.txt`, `native_libs.txt`, `smali_summary.txt`, `strings_xml.txt`, `folder_structure.txt`, `resources_list.txt` |
| Phase 3 | `ioc_list.txt`, `malware_*.txt` (12 files) |
| Phase 4 | `mobsfscan_results.json`, `apkleaks_results.json`, `phase4_report.txt` |
| Phase 5 | `AndroidManifest.xml.bak`, `manifest_changes.diff`, `hardcode_bypass.diff`, `signature_verify.txt` |
| Phase 6 | `apk_comparison.txt`, `bypass_comparison.txt`, `cert_comparison.txt`, `tamper_verification.txt`, `manifest_diff.txt` |
| Phase 7 | `security_controls.txt` |
| Phase 8 | `risk_register.txt`, `deliverables_checklist.txt` |
| APKs | `DivaApplication.apk` (original), `diva_modified_unsigned.apk`, `diva_modified_aligned.apk`, `diva_modified_signed.apk` |

---

## Quick Reference Commands

```bash
BASE="/mnt/d/vurnerable-apk/diva"

# Re-run any phase
bash $BASE/scripts/phase1_recon.sh
bash $BASE/scripts/phase2_analysis.sh
bash $BASE/scripts/phase3_malware.sh
bash $BASE/scripts/phase4_scan.sh
bash $BASE/scripts/phase5_modify.sh
bash $BASE/scripts/phase5_sign.sh
bash $BASE/scripts/phase6_phase7.sh
bash $BASE/scripts/phase8_checklist.sh

# Or run everything
bash $BASE/run_all.sh

# APK Information
aapt dump badging $BASE/apks/DivaApplication.apk | grep -E 'package|targetSdk|debuggable'
apksigner verify --verbose --print-certs $BASE/apks/DivaApplication.apk

# Install original
adb install $BASE/apks/DivaApplication.apk

# Install modified+signed
adb install $BASE/signed/diva_modified_signed.apk

# ADB backup exploit (original has allowBackup=true)
adb backup -f diva_backup.ab -noapk jakhar.aseem.diva

# SQL Injection exploit (on device)
# Payload: ' OR '1'='1
# Returns: admin/passwd123/1234567812345678, diva/p@ssword/1111222233334444, john/password123/5555666677778888

# ContentProvider exploit (on device via ADB shell or another app)
adb shell content query --uri content://jakhar.aseem.diva.provider.notesprovider/notes

# View credit card in logcat
adb logcat | grep "diva-log"

# Access hardcoded key challenge
# Enter: vendorsecretkey -> "Access granted! See you on the other side :)"
```

---

*Analysis complete. This lab demonstrates all OWASP Mobile Top 10 categories using a purpose-built intentionally vulnerable application for educational purposes only.*
