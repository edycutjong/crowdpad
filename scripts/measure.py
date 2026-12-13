#!/usr/bin/env python3
"""Generate r/crowdpad/gas_table.gno from receipts, so every number on the /gas page greps to a file.

Inputs (all committed under evidence/):
  p1a/gas-vm.tsv                          gas per fuel unit by opcode class (GnoVM meter inside `gno test`)
  realm/gnodev/<run>/receipts.tsv         chain receipts of ONE scripts/measure-realm.sh run (gnodev at the Onyx commit);
                                          the constants are derived from this same run, never mixed across runs
  realm/gnodev/<run>/p1d/receipts.tsv     (optional) the P1d rehearsal of the same run: shared presses, the finishing press
The derived constants are also written to realm/gnodev/<run>/constants.txt.
Fails if defaultCycles / maxCycles in r/crowdpad/params.gno disagree with the formulas in the spec (A12) applied to the run.
  scripts/measure.py [--run <run dir>] [--check] [--also <file>]...
    --run    the receipts run (default: the gasRunDir gas_table.gno was generated from, so CI checks whatever the
             realm's table says, gnodev or Onyx)
    --check  fail if gas_table.gno is stale instead of writing it, or if README.md (and every --also file) prints a
             gas, storage or flag figure that is not in the source run: after a regeneration from new receipts, every
             figure copied by hand into prose must be updated, and this names each one
"""
import csv, re, sys, pathlib

root = pathlib.Path(__file__).resolve().parent.parent
ev = root / "evidence"
run = ev / "realm/gnodev/dev23"
_cur = (root / "r/crowdpad/gas_table.gno")
if _cur.exists():
    _m = re.search(r'^const gasRunDir = "([^"]+)"', _cur.read_text(), re.M)
    if _m:
        run = root / _m.group(1)
if "--run" in sys.argv:
    run = (root / sys.argv[sys.argv.index("--run") + 1]).resolve()

def read_tsv(p):
    with open(p, newline="") as f:
        return list(csv.DictReader(f, delimiter="\t"))

classes = read_tsv(ev / "p1a/gas-vm.tsv")
rec = read_tsv(run / "receipts.tsv")
p1d_path = run / "p1d/receipts.tsv"
if not p1d_path.exists():
    sys.exit("%s is missing: the printed -max-deposit needs the P1d rehearsal (shared and finishing presses store 1.6-2.5 KB)" % p1d_path)
p1d_all = read_tsv(p1d_path)
p1d = [r for r in p1d_all if r.get("status") == "OK"]   # a failed call never becomes a number on the page

def gas(label, func=None, args=None, nth=0, table=None):
    rows = [r for r in (table if table is not None else rec) if r["label"] == label and (func is None or r["func"] == func) and (args is None or r["args"].split() == args.split())]
    if len(rows) <= nth:
        sys.exit("no receipt %s %s %s" % (label, func, args))
    return int(rows[nth]["gas_used"]), int(rows[nth]["storage_delta_bytes"])

def one(label, func=None, args=None, nth=0, table=None):
    return gas(label, func, args, nth, table)

# Constants, derived from this run exactly as spec A12 says.
r340, _ = one("run-drawwall-340")
r700, _ = one("run-drawwall-700")
slope = round((r700 - r340) / 360)
intercept = r340 - 340 * slope
direct300, _ = one("run-drawwall-300")
ON_ONYX = "/realm/onyx/" in run.as_posix() + "/"
WHERE = "Onyx (chain id onyx-1)" if ON_ONYX else "gnodev at the Onyx commit 296f29ac3, identical gas params"
# An Onyx run measures the rehearsal package (scripts/onyx-first-deploy.sh devN), whose code is this realm's but for
# this generated table; the page says so, and the README carries the final package's own receipts after the deploy.
WHERE_PAGE = ("from the Onyx testnet itself (chain id onyx-1), on the rehearsal package r/nym-crowdpad001/%s/crowdpad/v1: "
              "the same code but this generated table" % run.name) if ON_ONYX else "from gnodev built at the commit Onyx runs, same gas parameters"
dflt = int(re.search(r"\bdefaultCycles\s*=\s*(\d+)", (root / "r/crowdpad/params.gno").read_text()).group(1))
maxc = (1_500_000_000 - intercept) // slope // 10 * 10
consts = {"max_gas_per_fuel": slope, "intercept": intercept, "default_cycles": dflt,
          "worst_press_gas": intercept + dflt * slope, "max_cycles": maxc}
constants_text = (
    "# Derived from receipts.tsv of this run (" + WHERE + ") by scripts/measure.py\n"
    "max_gas_per_fuel\t%d\t(run-drawwall-700 - run-drawwall-340) / 360: one 15-row wrapping DXYN per cycle, octo profile\n"
    "intercept\t%d\trun-drawwall-340 - 340 * max_gas_per_fuel (tx base + Box load/restore + snapshot/store)\n"
    "default_cycles\t%d\tchosen in params.gno: 300 = the floor Maze Walker needs (<= 299 cycles per step); the worst case must stay under the 53,000,000 budget (checked)\n"
    "fit_press_gas\t%d\tstraight-line fit: intercept + default_cycles * max_gas_per_fuel (the measured worst cases are in receipts.tsv: run-drawwall-300 and shared-press-drawwall-300)\n"
    "max_cycles\t%d\tfloor((1,500,000,000 - intercept) / max_gas_per_fuel) rounded down to a multiple of 10\n"
    "direct_300\t%d\trun-drawwall-300, measured directly\n" % (slope, intercept, dflt, consts["worst_press_gas"], maxc, direct300))

params = (root / "r/crowdpad/params.gno").read_text()
def param(name):
    m = re.search(r"\b%s\s*=\s*(\d+)" % name, params)
    if not m:
        sys.exit("params.gno has no %s" % name)
    return int(m.group(1))
BUDGET = 53_000_000     # design budget per Press or Run at DefaultCycles (P1d: was 50 M before the realm grew)
dflt_p, maxc_p = param("defaultCycles"), param("maxCycles")
problems = []
if maxc_p != consts["max_cycles"]:
    problems.append("params.gno maxCycles %d != %d derived from the run" % (maxc_p, consts["max_cycles"]))
if consts["intercept"] + dflt_p * consts["max_gas_per_fuel"] > BUDGET:
    problems.append("intercept + defaultCycles * maxGasPerFuel = %d exceeds the %d budget" % (consts["intercept"] + dflt_p * consts["max_gas_per_fuel"], BUDGET))
if dflt_p < 300:
    problems.append("defaultCycles %d is below the 300 cycles Maze Walker needs per step" % dflt_p)
if problems and "--no-params-check" not in sys.argv:
    sys.exit("; ".join(problems))

# Receipts the page quotes.
hide, _ = one("hide-drawwall")                          # a tx that calls the realm and writes one field, no machine
press1, _ = one("press-cycles-1")                       # Press with cycles=1: adds loading + storing a machine
ladder = [(n, one("run-drawwall-%d" % n)[0]) for n in (10, 100, 300, 340, 700)]
shared_worst, _ = one("shared-press-drawwall-300")      # the same ROM as the shared arcade, one default press by another address
shared_rows = [(lab, one(lab, table=p1d)) for lab in ("shared-press-p2-1", "shared-press-deployer")]
finish_gas, finish_bytes = one("fork-press-29", table=p1d)
fit300 = consts["intercept"] + 300 * consts["max_gas_per_fuel"]
typical = []
for label, func, args, text in (
    ("press-title-5", "Press", "2 5 300", "Press, title card, key 5, 300 cycles"),
    ("press-title-C", "Press", "2 12 300", "Press, title card, key C, 300 cycles"),
    ("run-title", "Run", "2 300", "Run, title card, 300 cycles"),
    ("press-maze-8", "Press", "1 8 300", "Press, Maze Walker, key 8, 300 cycles"),
    ("press-maze-2", "Press", "1 2 300", "Press, Maze Walker, key 2, 300 cycles"),
    ("press-maze-4", "Press", "1 4 300", "Press, Maze Walker, key 4, 300 cycles"),
    ("press-maze-6", "Press", "1 6 300", "Press, Maze Walker, key 6, 300 cycles"),
):
    g, _ = one(label, func, args)
    typical.append((text, label, g))
new_maze, new_maze_b = one("new-maze")
new_title, new_title_b = one("new-title")
new_draw, new_draw_b = one("new-drawwall")
fork, fork_b = one("fork-maze-by-p2")
reset_draw, reset_draw_b = one("reset-drawwall")

def gs(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

out = []
w = out.append
w("// Code generated by scripts/measure.py from evidence/*; DO NOT EDIT.")
w("// Every number below is read from a receipt file (see gasSources).")
w("package crowdpad")
w("")
w("type gasClass struct {")
w("\tName    string")
w("\tPerFuel int // gas per fuel unit (cycle), GnoVM meter")
w("}")
w("")
w("// gasClasses: p1a/gas-vm.tsv, costliest first.")
w("func gasClasses() []gasClass {")
w("\treturn []gasClass{")
for r in sorted(classes, key=lambda r: -float(r["gas_per_fuel"])):
    w("\t{%s, %d}," % (gs(r["class"]), round(float(r["gas_per_fuel"]))))
w("\t}")
w("}")
w("")
w("type gasRow struct {")
w("\tLabel string")
w("\tGas   int")
w("\tExtra string")
w("}")
w("")
w("func gasLadder() []gasRow { // worst-case pure-draw ROM, Run n cycles (same run)")
w("\treturn []gasRow{")
for n, g in ladder:
    w("\t{%s, %d, \"\"}," % (gs("Run %d cycles" % n), g))
w("\t}")
w("}")
w("")
w("func gasTypical() []gasRow { // the seed ROMs, DefaultCycles per tx (same run)")
w("\treturn []gasRow{")
for lab, _, g in typical:
    w("\t{%s, %d, \"\"}," % (gs(lab), g))
w("\t}")
w("}")
w("")
w("func gasTx() []gasRow { // creating and copying machines (same run)")
w("\treturn []gasRow{")
for lab, g, b in (("New (Maze Walker)", new_maze, new_maze_b), ("New (Crowdpad Title)", new_title, new_title_b),
                  ("New (pure-draw ROM, the worst boot)", new_draw, new_draw_b), ("Fork (a new address's first machine)", fork, fork_b),
                  ("Reset (pure-draw ROM, reboots it)", reset_draw, reset_draw_b)):
    w("\t{%s, %d, %s}," % (gs(lab), g, gs("%s bytes stored" % format(b, ","))))
w("\t}")
w("}")
w("")
w("func gasShared() []gasRow { // the shared arcade and the score-writing press (P1d rehearsal, same run)")
w("\treturn []gasRow{")
w("\t{%s, %d, %s}," % (gs("Press on the shared arcade, worst-case ROM, 300 cycles"), shared_worst, gs("")))
for lab, (g, b) in shared_rows:
    w("\t{%s, %d, %s}," % (gs("Press on the shared arcade, Maze Walker (" + {"shared-press-p2-1": "first run", "shared-press-deployer": "second run"}[lab] + ")"), g, gs("%s bytes stored" % format(b, ","))))
if finish_gas:
    w("\t{%s, %d, %s}," % (gs("The finishing Press (writes the score)"), finish_gas, gs("%s bytes stored" % format(finish_bytes, ","))))
w("\t}")
w("}")
w("")
def gnot_up(nbytes):
    """GNOT deposit for nbytes at 100 ugnot/byte with a 5 % margin, rounded up to 0.01."""
    return "%.2f" % (-(-(nbytes * 105) // 10000) / 100)

def ceil_to(x, q):
    return -(-int(x) // q) * q
allr = [dict(r, status="OK") for r in rec] + [r for r in p1d if r.get("status") == "OK"]
def rows(*funcs):
    return [r for r in allr if r["func"] in funcs]
new_b = max(int(r["storage_delta_bytes"]) for r in rows("New"))
fork_b2 = max(int(r["storage_delta_bytes"]) for r in rows("Fork"))
reset_b = max(int(r["storage_delta_bytes"]) for r in rows("Reset"))
if max(new_b, fork_b2, reset_b) * 100 > 1_200_000 and "--no-gates" not in sys.argv:
    sys.exit("deposit gate (A11, 1.2 GNOT) exceeded: New %d B, Fork %d B, Reset %d B" % (new_b, fork_b2, reset_b))
worst = max(direct300, shared_worst)
if direct300 > BUDGET and "--no-gates" not in sys.argv:
    sys.exit("a private Run of the costliest ROM at DefaultCycles (%d) exceeds the %d budget" % (direct300, BUDGET))
press_dep = max(int(r["storage_delta_bytes"]) for r in rows("Press", "Run"))
seed_press = [int(r["gas_used"]) for r in allr if r["func"] in ("Press", "Run") and "drawwall" not in r["label"] and "after-finish" not in r["label"] and r["args"].split()[-1] == str(dflt)]
mgas = max(int(r["gas_used"]) for r in rows("New", "Fork", "Reset"))
press_wanted = ceil_to(worst * 1.1, 10_000_000)
seed_all = [int(r["gas_used"]) for r in allr if r["func"] in ("Press", "Run") and "drawwall" not in r["label"] and "after-finish" not in r["label"] and r["args"].split()[-1] == str(dflt)]
seed_wanted = ceil_to(max(seed_all) * 1.15, 5_000_000)
new_wanted = ceil_to(mgas * 1.3, 10_000_000)
# The cooldown table (lastShared) grows with every new presser of the shared arcade; a first press writes into it.
# scripts/cooldown-gas.sh measures that press at growing table sizes (GnoVM gas inside gno test). The printed
# -gas-wanted must leave more headroom over the worst press than the growth measured up to the largest table.
cool = read_tsv(ev / "realm/cooldown/cooldown-gas.tsv")
cool_by = {int(r["addresses_in_tree"]): int(r["first_press_gas"]) for r in cool}
cool_max = max(cool_by)
cool_growth = cool_by[cool_max] - cool_by[min(cool_by)]
headroom = press_wanted - worst
if cool_growth >= headroom and "--no-gates" not in sys.argv:
    sys.exit("cooldown-table growth %d gas (1 -> %d addresses) eats the -gas-wanted headroom %d" % (cool_growth, cool_max, headroom))
def fee(wanted):
    # gas fee for a -gas-wanted: the chain's floor price (1 ugnot per 1,000 gas, evidence/day0/onyx-params.txt) plus 20 %,
    # because tm2 raises the block gas price above the floor when blocks run over 70 % of their gas target.
    return wanted * 12 // 10_000
w("// Printed on the pages (render.gno, gas.gno), all derived from the receipts with the margins below.")
w("const (")
w("\tnewDepositGNOT = %s // max New storage %d B x 100 ugnot x 1.05 (the first machine of an address and the state around it vary by ~500 B)" % (gs(gnot_up(new_b)), new_b))
w("\tforkDepositGNOT = %s // max Fork storage %d B x 100 ugnot x 1.05" % (gs(gnot_up(fork_b2)), fork_b2))
w("\tmachineMaxDeposit = \"1200000\" // the 1.2 GNOT gate (A11); the generator fails if a measured New, Fork or Reset exceeds it")
w("\tnewGasWanted = %s // max New/Fork/Reset gas %d x 1.3, up to the next 10 M" % (gs(str(new_wanted)), mgas))
w("\tnewGasFee = %s // the 1 ugnot / 1,000 gas floor x 1.2: the block gas price rises above the floor when blocks are busy" % gs(str(fee(new_wanted))))
w("\tpressGasWanted = %s // worst default press %d x 1.1, up to the next 10 M" % (gs(str(press_wanted)), worst))
w("\tpressGasFee = %s // floor x 1.2" % gs(str(fee(press_wanted))))
w("\tseedGasWanted = %s // max seed-ROM press at DefaultCycles (private, shared, finishing) %d x 1.15, up to the next 5 M" % (gs(str(seed_wanted)), max(seed_all)))
w("\tseedGasFee = %s // floor x 1.2" % gs(str(fee(seed_wanted))))
w("\tpressMaxDeposit = %s // max Press/Run storage %d B x 100 ugnot x 1.6, up to the next 100,000" % (gs(str(ceil_to(press_dep * 100 * 1.6, 100_000))), press_dep))
w("\ttypicalPressGas = %s // seed-ROM Press/Run at DefaultCycles, min-max" % gs("%.1f-%.1fM" % (min(seed_press) / 1e6, max(seed_press) / 1e6)))
w("\tworstPressGas = %s // costliest ROM at DefaultCycles: max(Run %d, shared Press %d)" % (gs("%.1fM" % (worst / 1e6)), direct300, shared_worst))
w("\tgasBudget = %d // design budget per Press or Run at DefaultCycles" % BUDGET)
w("\tpressHeadroom = %s // pressGasWanted - worst default press" % gs("%.1fM" % (headroom / 1e6)))
w("\tcooldownGrowth = %s // first shared press, %d addresses in the cooldown table minus %d (evidence/realm/cooldown/cooldown-gas.tsv)" % (gs("%.2fM" % (cool_growth / 1e6)), cool_max, min(cool_by)))
w("\tcooldownMaxAddrs = %s" % gs("{:,}".format(cool_max)))
w(")")
w("")
w("const (")
w("\tgasMaxPerFuel    = %d // constants.txt max_gas_per_fuel: slope of Run 340 -> 700 on the pure-draw ROM" % consts["max_gas_per_fuel"])
w("\tgasSharedWorst   = %d // shared-press-drawwall-300 receipt" % shared_worst)
w("\tgasIntercept     = %d // constants.txt intercept" % consts["intercept"])
w("\tgasCallOverhead  = %d // hide-drawwall receipt: a realm call with no machine in it" % hide)
w("\tgasPressOne      = %d // press-cycles-1 receipt: Press with cycles=1" % press1)
w("\tgasFit300        = %d // intercept + 300 * max_gas_per_fuel" % fit300)
w("\tgasDirect300     = %d // run-drawwall-300 receipt, measured directly" % direct300)
w("\tgasDirectOver    = %d // direct minus fit at 300 cycles" % (direct300 - fit300))
w(")")
w("")
w("const gasRunDir = %s" % gs(str(run.relative_to(root))))
w("const gasRunWhere = %s // where the chain receipts were measured; scripts/deploy.sh refuses the final Onyx deploy unless this is Onyx" % gs(WHERE_PAGE))
w("")
w("const gasSources = %s" % gs(
    "evidence/p1a/gas-vm.tsv, %s/{constants.txt,receipts.tsv,p1d/receipts.tsv} (raw tx output beside them), evidence/realm/cooldown/cooldown-gas.tsv" % run.relative_to(root)))
text = "\n".join(out) + "\n"
dst = root / "r/crowdpad/gas_table.gno"
cpath = run / "constants.txt"

# Figures copied into prose must come from the same run. Known figures: every integer in the run's receipts and
# constants, the generated table, the GnoVM class table and the cooldown table. Checked in prose: numbers of 6+
# digits (grouped "12,174,335" or raw "60000000") and the values of -gas-wanted / -gas-fee / -max-deposit.
NOT_GAS = {  # 6+ digit numbers in the prose that are not gas, storage or fee figures
    20261207: "seed of the random-program oracle",
    1073746: "instructions compared in the random-program oracle (vip)",
    1073577: "instructions compared in the random-program oracle (octo)",
    1000000000: "the -gas-wanted gnoweb prints (1_000_000_000), quoted as what not to send",
    1000000: "the -gas-fee gnoweb prints (1 GNOT), quoted as what not to send",
}
def _ints(t):
    got = {int(m.group(0).replace(",", "").replace("_", "")) for m in re.finditer(r"\d+(?:[,_]\d{3})*", t)}
    got |= {round(float(m.group(0))) for m in re.finditer(r"\d+\.\d+", t)}
    return got
known = _ints(text) | _ints(constants_text)
for src in [run / "receipts.tsv", p1d_path, ev / "p1a/gas-vm.tsv", ev / "realm/cooldown/cooldown-gas.tsv"]:
    known |= _ints(src.read_text())
# The onyx-1 deploy receipts (raw gnokey output: block heights, gas used) are evidence too; the README quotes them.
for src in sorted((ev / "deploy/onyx/final").glob("*.txt")) + sorted((ev / "deploy/onyx/dev0").glob("seed-*.txt")):
    known |= _ints(src.read_text())
# The README's Upload command (Writing a ROM). No 3,584-byte ROM has been uploaded on chain, so its flags are sized
# from a straight line through two Onyx uploads on the same path (dev0), so both points share one fixed cost: the
# upload-drawwall receipt (a 1,404-byte ROM) and the seed of the title card (roms/title.ch8, seed-title.txt),
# with the table's margins: gas x 1.3 up to the next 10 M, the fee at the
# 1 ugnot / 1,000 gas floor x 1.2, the deposit x 1.5 up to the next 1 GNOT. The README must print exactly these.
def upload_flags():
    ups = [r for r in read_tsv(ev / "realm/onyx/dev0/receipts.tsv") if r["label"] == "upload-drawwall"]
    if len(ups) != 1:
        sys.exit("evidence/realm/onyx/dev0/receipts.tsv: expected one upload-drawwall row")
    hexarg = max(ups[0]["args"].split(" "), key=len)
    big = (len(hexarg) // 2, int(ups[0]["gas_used"]), int(ups[0]["storage_delta_bytes"]))
    t = (ev / "deploy/onyx/dev0/seed-title.txt").read_text()  # same path as upload-drawwall
    small = ((root / "roms/title.ch8").stat().st_size, int(re.search(r"GAS USED:\s+(\d+)", t).group(1)),
             int(re.search(r"STORAGE DELTA:\s+(\d+)", t).group(1)))
    at = lambda i: big[i] + (big[i] - small[i]) * (3584 - big[0]) / (big[0] - small[0])
    gas, stor = at(1), at(2)
    want = -(-int(gas * 1.3) // 10_000_000) * 10_000_000
    return {"gas": round(gas), "storage": round(stor), "-gas-wanted": want, "-gas-fee": want // 1000 * 12 // 10,
            "-max-deposit": -(-int(stor * 100 * 1.5) // 1_000_000) * 1_000_000}
UPLOAD = upload_flags()
known |= {UPLOAD["-gas-wanted"], UPLOAD["-gas-fee"], UPLOAD["-max-deposit"]}
# A figure quoted from another run on purpose, with the file it is in (checked).
QUOTED = {12087791: ev / "realm/gnodev/dev18/constants.txt"}  # the intercept params.gno's comment still cites
for v, src in QUOTED.items():
    if v not in _ints(src.read_text()):
        sys.exit("measure.py QUOTED: %d is not in %s" % (v, src.relative_to(root)))
    known.add(v)

def stale_literals(path):
    bad = []
    for i, line in enumerate(path.read_text().splitlines(), 1):
        line = re.sub(r"https?://\S+", " ", line)  # ids inside links (an X status id) are not figures
        nums =[m.group(1) for m in re.finditer(r"(?<![\w.,])(\d{1,3}(?:,\d{3})+|\d{6,})(?![\w,])", line)]
        flags = [m.group(1) for m in re.finditer(r"-(?:gas-wanted|gas-fee|max-deposit) (\d+)(?![\d_])", line)]
        for f in [n for n in nums if int(n.replace(",", "")) >= 100000] + flags:
            v = int(f.replace(",", ""))
            if v not in known and v not in NOT_GAS:
                bad.append("%s:%d: %s" % (path.name, i, f))
    return bad
prose = [root / "README.md"] + [pathlib.Path(sys.argv[i + 1]).resolve() for i, a in enumerate(sys.argv) if a == "--also"]
stale = [b for p in prose for b in stale_literals(p)]

if "--check" in sys.argv:
    if not dst.exists() or dst.read_text() != text:
        sys.exit("gas_table.gno is stale: run scripts/measure.py")
    if not cpath.exists() or cpath.read_text() != constants_text:
        sys.exit("%s is stale: run scripts/measure.py" % cpath)
    # p1d.sh must use the flags the pages print (it reads them from gas_table.gno; the lines must still be there)
    ps = (root / "evidence/realm/p1d.sh").read_text()
    if "gas_table.gno" not in ps:
        sys.exit("evidence/realm/p1d.sh no longer reads its flags from gas_table.gno")
    upl = re.search(r"-func Upload .*?-gas-wanted (\d+) -gas-fee (\d+)ugnot -max-deposit (\d+)ugnot", (root / "README.md").read_text(), re.S)
    if not upl or tuple(map(int, upl.groups())) != (UPLOAD["-gas-wanted"], UPLOAD["-gas-fee"], UPLOAD["-max-deposit"]):
        sys.exit("README's Upload flags %s != %s, sized from the two Onyx uploads (%s gas, %s B at 3,584 bytes)" % (
            upl.groups() if upl else None, (UPLOAD["-gas-wanted"], UPLOAD["-gas-fee"], UPLOAD["-max-deposit"]), UPLOAD["gas"], UPLOAD["storage"]))
    if stale:
        sys.exit("figures in prose that are not in %s (update them from the run, or add a non-gas number to NOT_GAS):\n  %s"
                 % (run.relative_to(root), "\n  ".join(stale)))
    print("gas_table.gno and constants.txt are current; %d prose file(s) print only figures from %s" % (len(prose), run.relative_to(root)))
else:
    dst.write_text(text)
    cpath.write_text(constants_text)
    print("wrote", dst, "(%d classes, %d ladder rows)" % (len(classes), len(ladder)))
    if stale:
        print("now update these figures in prose (measure.py --check fails until they come from the new run):\n  " + "\n  ".join(stale))
