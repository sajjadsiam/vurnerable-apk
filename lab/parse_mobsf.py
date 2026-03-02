import json

with open('/mnt/d/apk/lab/output/phase4_automated/mobsfscan_results.json') as f:
    data = json.load(f)

results = data.get('results', {})
errors = data.get('errors', [])
print(f"mobsfscan v{data.get('mobsfscan_version','?')}")
print(f"Total rule hits: {len(results)}")
print(f"Errors: {len(errors)}")
print()

# Group by severity
by_sev = {}
for rule_id, info in results.items():
    sev = info.get('metadata', {}).get('severity', 'UNKNOWN')
    by_sev.setdefault(sev, []).append((rule_id, info))

for sev in ['ERROR', 'WARNING', 'INFO']:
    items = by_sev.get(sev, [])
    if not items:
        continue
    print(f"{'='*60}")
    print(f"[{sev}] — {len(items)} finding(s)")
    print(f"{'='*60}")
    for rule_id, info in items:
        meta = info.get('metadata', {})
        desc = meta.get('description', rule_id)
        cwe  = meta.get('cwe', '')
        owasp= meta.get('owasp-mobile', '')
        files = info.get('files', [])
        print(f"\nRULE: {rule_id}")
        print(f"  Description : {desc}")
        if cwe:   print(f"  CWE         : {cwe}")
        if owasp: print(f"  OWASP Mobile: {owasp}")
        print(f"  Occurrences : {len(files)}")
        for fe in files[:3]:
            fp = fe.get('file_path', '').replace('/mnt/d/apk/lab/decompiled/target_jadx/sources/', '')
            lines = fe.get('match_lines', [])
            code = fe.get('match_string', '').strip()[:80]
            print(f"    -> {fp}:{lines}  |  {code}")
