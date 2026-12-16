#!/usr/bin/env python3
"""Log gate: exit code alone is NOT enough.
REJECT if: exit!=0; no RESULT/SUITE line; any FAIL line; any ERROR/WARNING/SCRIPT ERROR/Parse Error/
Compile Error/"Failed loading"/"Failed to load" line not announced by a preceding EXPECT_ERR/EXPECT_WARN
marker with a matching substring (each marker consumes exactly one line); or a marker that never fired."""
import sys, re
log, code = sys.argv[1], int(sys.argv[2])
lines = open(log, encoding="utf-8", errors="replace").read().splitlines()
pend, bad, fails, results = [], [], [], []
pat = re.compile(r"^(ERROR|WARNING|SCRIPT ERROR|USER ERROR|USER WARNING)|Parse Error|Compile Error|Failed loading|Failed to load|Cannot open file")
for i, l in enumerate(lines, 1):
    if l.startswith("EXPECT_ERR ") or l.startswith("EXPECT_WARN "):
        pend.append(l.split(" ", 1)[1]); continue
    if l.startswith("FAIL "): fails.append(f"{i}: {l}")
    if l.startswith("RESULT ") or l.startswith("SUITE "): results.append(l)
    if pat.search(l):
        m = next((p for p in pend if p in l), None)
        if m: pend.remove(m)
        else: bad.append(f"{i}: {l}")
problems = []
if code != 0: problems.append(f"exit={code}")
if not results: problems.append("no RESULT line")
if fails: problems.append(f"{len(fails)} FAIL lines")
if bad: problems.append(f"{len(bad)} unexpected error/warning lines")
if pend: problems.append(f"expected errors that never fired: {pend}")
print(f"GATE {log}: {'OK' if not problems else 'REJECT ' + '; '.join(problems)}")
for x in fails + bad: print("   ", x)
sys.exit(0 if not problems else 1)
