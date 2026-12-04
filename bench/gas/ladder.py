#!/usr/bin/env python3
"""Turn `gno test -v ./bench/gas` output (stdin) into a TSV gas ladder:
gas per fuel unit = (gas(N2) - gas(N1)) / (N2 - N1) for each opcode class."""
import re, sys
runs, cur = {}, None
for line in sys.stdin:
    m = re.match(r"=== RUN\s+TestGas_(.+)_(\d+)$", line.strip())
    if m:
        cur = (m.group(1), int(m.group(2)))
        continue
    m = re.match(r"--- GAS:\s+(\d+)", line.strip())
    if m and cur:
        runs.setdefault(cur[0], {})[cur[1]] = int(m.group(1))
        cur = None
print("class\tn1\tgas_n1\tn2\tgas_n2\tgas_per_fuel")
rows = []
for cid, g in runs.items():
    (n1, g1), (n2, g2) = sorted(g.items())
    rows.append((cid, n1, g1, n2, g2, (g2 - g1) / (n2 - n1)))
for r in sorted(rows, key=lambda r: -r[5]):
    print("%s\t%d\t%d\t%d\t%d\t%.1f" % r)
if not rows:
    sys.exit("no GAS lines found")
