#!/usr/bin/env python3
"""Read-only liveness check of Crowdpad on the Gno.land Onyx testnet (chain id onyx-1).

Sends no transaction and uses no key. It checks four things:
  0. this checkout's p/chip8 and r/crowdpad sources are the 15 files staged for the deploy (no network; --repo-only
     runs just this, which CI does on every push), so "v1.0.0 is the deployed source" cannot drift silently;
  1. the pages a judge opens on gnoweb answer 200, show the expected frames, and the home page's Fork button rendered
     as a link (gnoweb turned the realm's <gno-button> into a control, not inert text);
  2. the node computes the free key-6 preview through vm/qrender (abci_query on the public RPC);
  3. the deployed package files, read back through vm/qfile, hash to the SHA-256 recorded at deploy time
     (evidence/deploy/onyx/final/staged-sha256.txt), so the code on onyx-1 is the code in this repo.

Exit codes: 0 live · 1 definitely broken (404, wrong content, different bytes, or every page 400 while another realm's
page on the same gnoweb answers 200) · 2 inconclusive (gnoweb or the RPC
timed out or answered 5xx on every try). Onyx's public RPC is often slow, so 2 happens; it says nothing about Crowdpad.
--json also writes pages_live: true when every gnoweb page answered with its expected frames (gnoweb renders through
its own connection to an onyx-1 node, so the pages can be up while the public RPC is not).

  python3 scripts/onyx-liveness.py [--repo-only] [--quick] [--tries N] [--budget S] [--summary FILE] [--json FILE]

--quick skips the 15 vm/qfile reads. --budget caps the whole run (seconds): once spent, the remaining checks are
recorded inconclusive instead of retried, so a slow Onyx day ends in a warning, not a cancelled (red) job.
--summary appends a Markdown table (GitHub's $GITHUB_STEP_SUMMARY).
Standard library only.
"""
import argparse
import base64
import hashlib
import json
import os
import re
import socket
import ssl
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

WEB = "https://onyx.testnets.gno.land"
RPC = "https://rpc.onyx.testnets.gno.land:443"
CHAIN = "onyx-1"
P = "gno.land/p/nym-crowdpad001/chip8/v0"
R = "gno.land/r/nym-crowdpad001/crowdpad/v1"
# Another realm on the same gnoweb (200 on 2026-12-13). Fetched only when every Crowdpad page answered 400, to tell
# "gnoweb or its node is failing" (control fails too: inconclusive) from "only this realm's pages fail" (a FAIL).
CONTROL = "/r/sys/users"
EXHIBIT = "6279342f9adbd3b1"   # machine 2 after the 20 presses of scripts/exhibit-path.tsv
PREVIEW6 = "d7b95c8941a067d3"  # the same position after key 6 (z_preview filetest, evidence/site/dev20/maze.tsv step 21)
HERE = os.path.dirname(os.path.abspath(__file__))
STAGED = os.path.join(HERE, "..", "evidence", "deploy", "onyx", "final", "staged-sha256.txt")

# The Fork button of the home page as gnoweb serves it: <a ... href="...$help&func=Fork&id=2&into=" class="gno-button">
# (either attribute order, & raw or escaped). Seen on onyx-1 on 2026-12-13.
FORK_BUTTON = re.compile(r'href="[^"]*\$help(?:&amp;|&)func=Fork(?:&amp;|&)id=2(?:&amp;|&)into="[^>]*class="gno-button"'
                         r'|class="gno-button"[^>]*href="[^"]*\$help(?:&amp;|&)func=Fork(?:&amp;|&)id=2(?:&amp;|&)into="')

# (name, gnoweb path, identity marker, markers that must all be present: strings, or compiled patterns)
PAGES = [
    ("realm home: the exhibit monitor", "/r/nym-crowdpad001/crowdpad/v1", "Crowdpad",
     ["Validators computed this.", EXHIBIT[:12], FORK_BUTTON]),
    ("exhibit, machine 2", "/r/nym-crowdpad001/crowdpad/v1:m/2", "Crowdpad", [EXHIBIT]),
    ("free key-6 preview", "/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6", "Crowdpad", [PREVIEW6, EXHIBIT]),
    ("Fork this position (gnoweb call page)", "/r/nym-crowdpad001/crowdpad/v1$help&func=Fork&id=2&into=", "Fork",
     ["func Fork(cur realm, id, into string) string"]),
    ("gas page, generated from receipts", "/r/nym-crowdpad001/crowdpad/v1:gas", "Crowdpad", ["134,113", "12,218,348"]),
    ("p/chip8 source", "/p/nym-crowdpad001/chip8/v0", "chip8", ["chip8.gno", "svg.gno", "quirks.gno"]),
]

LIVE, FAIL, INFRA = "live", "FAIL", "inconclusive"
DEADLINE = [float("inf")]  # time.time() after which no new try starts (--budget)


def found(marker, text):
    return marker.search(text) is not None if hasattr(marker, "search") else marker in text


def label(marker):
    return "the rendered Fork button" if hasattr(marker, "search") else marker


class Infra(Exception):
    """No definite answer: timeout, connection error, 5xx, 429, or a 4xx other than 404/410 (gnoweb 400)."""


class Definite(Exception):
    """A definite answer that is wrong: 404/410, an error from the VM, a different frame or different bytes."""


def get(url, timeout):
    req = urllib.request.Request(url, headers={"User-Agent": "crowdpad-liveness/1 (+https://github.com/edycutjong/crowdpad)"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, r.read()
    except urllib.error.HTTPError as e:
        if e.code in (404, 410):
            raise Definite("HTTP %d" % e.code)
        # gnoweb answers 400 "Invalid path" both for a page that does not exist and when its own node query fails
        # (seen on r/gnoland/home and on this realm while the Onyx RPC stalled, 2026-12-13): not a definite answer.
        raise Infra("HTTP %d%s" % (e.code, ' "Invalid path" (gnoweb: missing page or node query failed)' if e.code == 400 else ""))
    except (urllib.error.URLError, socket.timeout, TimeoutError, ConnectionError, ssl.SSLError, OSError) as e:
        raise Infra(type(e).__name__ + (": " + str(getattr(e, "reason", "")) if getattr(e, "reason", "") else ""))


def retry(fn, tries, base):
    """Call fn until it returns or raises Definite; back off 1x, 2x, 4x base seconds between tries."""
    last = None
    for i in range(tries):
        if time.time() > DEADLINE[0]:
            raise Infra("skipped: the run's time budget (--budget) is spent" + ("; last try: %s" % last if last else ""))
        try:
            return fn(), i + 1
        except Infra as e:
            last = e
            if i < tries - 1:
                time.sleep(base * (2 ** i))
    raise Infra("%s (after %d tries)" % (last, tries))


def abci(path, data, timeout):
    url = "%s/abci_query?path=%s&data=0x%s" % (RPC, urllib.parse.quote('"%s"' % path), data.encode().hex())
    status, body = get(url, timeout)
    try:
        j = json.loads(body)
    except ValueError:
        raise Infra("RPC answered non-JSON")
    if isinstance(j, dict) and j.get("error"):
        raise Infra("RPC error: %s" % str(j["error"])[:120])
    try:  # a reply of another shape (a proxy page, an API change) is no answer, not a crash
        rb = j["result"]["response"]["ResponseBase"]
        assert isinstance(rb, dict)
    except (KeyError, TypeError, AssertionError):
        raise Infra("RPC answered JSON without result.response.ResponseBase")
    if rb.get("Error"):
        msg = json.dumps(rb["Error"])[:160]
        if re.search(r"deadline|timeout|context canceled", msg, re.I):
            raise Infra("VM: " + msg)
        raise Definite("VM error: " + msg)
    try:
        return base64.b64decode(rb.get("Data") or "", validate=True)
    except (ValueError, TypeError):
        raise Infra("RPC answered Data that is not base64")


def repo_matches_staged():
    """Problems (list of str) between this checkout's sources and the deploy record. Empty = the p/chip8 and r/crowdpad
    files here (tests excluded) are exactly the 15 files whose SHA-256 the deploy recorded under '# source (repo) hashes'."""
    want, on = {}, False
    for line in open(STAGED, encoding="utf-8"):
        if line.startswith("# source"):
            on = True
            continue
        if line.startswith("# staged"):
            break
        m = re.match(r"^([0-9a-f]{64})  ([pr]/[a-z0-9_]+/[a-z0-9_]+\.gno)$", line.strip())
        if on and m:
            want[m.group(2)] = m.group(1)
    root = os.path.join(HERE, "..")
    have = {}
    for d in ("p/chip8", "r/crowdpad"):
        for f in sorted(os.listdir(os.path.join(root, d))):
            if f.endswith(".gno") and not f.endswith("_test.gno"):
                with open(os.path.join(root, d, f), "rb") as fh:
                    have[d + "/" + f] = hashlib.sha256(fh.read()).hexdigest()
    bad = ["%s: not in this checkout" % k for k in sorted(set(want) - set(have))]
    bad += ["%s: in this checkout but not deployed" % k for k in sorted(set(have) - set(want))]
    bad += ["%s: sha256 %s here, %s deployed" % (k, have[k][:16], want[k][:16]) for k in sorted(set(want) & set(have)) if have[k] != want[k]]
    if len(want) != 15:
        bad.append("staged-sha256.txt: expected 15 source hashes, found %d" % len(want))
    return bad


def staged_hashes():
    """{chain path of each deployed file: sha256} from the deploy's staged section."""
    out, on = {}, False
    for line in open(STAGED, encoding="utf-8"):
        if line.startswith("# staged"):
            on = True
            continue
        if on and re.match(r"^[0-9a-f]{64}  [pr]/\S+\.gno$", line.strip()):
            h, rel = line.split()
            pkg = P if rel.startswith("p/") else R
            out[pkg + "/" + rel.split("/", 1)[1]] = h
    assert len(out) == 15, "staged-sha256.txt: expected 15 deployed files, found %d" % len(out)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--quick", action="store_true", help="skip the vm/qfile byte check")
    ap.add_argument("--repo-only", action="store_true", help="only check this checkout's sources against the deploy record (no network)")
    ap.add_argument("--budget", type=float, default=0, help="seconds for the whole run; 0 = no limit")
    ap.add_argument("--tries", type=int, default=4)
    ap.add_argument("--timeout", type=float, default=20)
    ap.add_argument("--backoff", type=float, default=3)
    ap.add_argument("--summary")
    ap.add_argument("--json")
    ap.add_argument("--second-pass", action="store_true", help="re-probe pages that did not answer, after the RPC checks")
    a = ap.parse_args()
    if a.budget > 0:
        DEADLINE[0] = time.time() + a.budget
    rows = []
    rpc_down = [False]

    def add(name, url, verdict, detail, ms=None, tries=None):
        rows.append({"check": name, "url": url, "verdict": verdict, "detail": detail, "ms": ms, "tries": tries})
        print("%-13s %-44s %s%s" % (verdict, name[:44], detail, "" if ms is None else "  (%d ms, try %d)" % (ms, tries)), flush=True)

    # 0. this checkout = the deployed sources (no network)
    bad = repo_matches_staged()
    add("repo sources = deployed bytes", "p/chip8 + r/crowdpad", FAIL if bad else LIVE,
        "; ".join(bad) if bad else "15 files here hash to the deploy record (evidence/deploy/onyx/final/staged-sha256.txt)")
    if a.repo_only:
        print("repo sources: %s" % ("FAIL" if bad else "same as deployed"))
        return 1 if bad else 0

    # 1. gnoweb pages
    def page(name, path, ident, need):
        url = WEB + path
        t0 = time.time()
        try:
            (status, body), n = retry(lambda: get(url, a.timeout), a.tries, a.backoff)
            text = body.decode("utf-8", "replace")
            ms = int((time.time() - t0) * 1000)
            missing = [label(m) for m in need if not found(m, text)]
            if not missing:
                add(name, url, LIVE, "HTTP %d, %s found" % (status, ", ".join(label(m) for m in need)), ms, n)
            elif ident in text:
                add(name, url, FAIL, "HTTP %d but missing %s" % (status, ", ".join(missing)), ms, n)
            else:
                add(name, url, INFRA, "HTTP %d, not a Crowdpad page (gateway or error page?)" % status, ms, n)
        except Definite as e:
            add(name, url, FAIL, str(e))
        except Infra as e:
            add(name, url, INFRA, str(e))

    for spec in PAGES:
        page(*spec)

    def rpc_check(name, url, fn):
        if rpc_down[0]:
            add(name, url, INFRA, "skipped: the RPC did not answer earlier in this run")
            return
        t0 = time.time()
        try:
            detail, n = retry(fn, a.tries, a.backoff)
            add(name, url, LIVE, detail, int((time.time() - t0) * 1000), n)
        except Definite as e:
            add(name, url, FAIL, str(e))
        except AssertionError as e:
            add(name, url, FAIL, str(e))
        except Infra as e:
            rpc_down[0] = True
            add(name, url, INFRA, str(e))

    # 2. RPC: chain id, then the VM computes the preview
    def status():
        s, body = get(RPC + "/status", a.timeout)
        try:
            j = json.loads(body)["result"]
            net, h = j["node_info"]["network"], j["sync_info"]["latest_block_height"]
        except (ValueError, KeyError, TypeError):
            raise Infra("RPC /status answered without result.node_info.network and result.sync_info")
        if net != CHAIN:
            raise Definite("chain id %s, expected %s" % (net, CHAIN))
        return "chain id %s, latest block %s" % (net, h)
    rpc_check("RPC /status", RPC + "/status", status)

    q = R + ":m/2?preview=6"

    def qrender():
        out = abci("vm/qrender", q, a.timeout).decode("utf-8", "replace")
        m = re.search(r"Frame `([0-9a-f]{16})` after the press, `([0-9a-f]{16})` now", out)
        if not m:
            raise Definite("vm/qrender answered, but no preview line in %d bytes" % len(out))
        if (m.group(1), m.group(2)) != (PREVIEW6, EXHIBIT):
            raise Definite("preview %s from %s, expected %s from %s" % (m.group(1), m.group(2), PREVIEW6, EXHIBIT))
        return "vm/qrender %s: the node computed %s from %s" % (q.split("v1")[1], PREVIEW6, EXHIBIT)
    rpc_check("vm/qrender free preview", q, qrender)

    # 3. RPC: the deployed bytes are the ones this repo staged
    if not a.quick:
        want = staged_hashes()
        for path in sorted(want):
            def qfile(path=path):
                body = abci("vm/qfile", path, a.timeout)
                got = hashlib.sha256(body).hexdigest()
                if got != want[path]:
                    raise Definite("sha256 %s, staged %s" % (got[:16], want[path][:16]))
                return "sha256 %s = staged (%d bytes)" % (got[:16], len(body))
            rpc_check("vm/qfile " + path.split("/")[-1] + (" (p/chip8)" if path.startswith(P) else " (realm)"), path, qfile)

    # 4. a second pass over the pages that timed out: gnoweb under load often answers a few minutes later.
    # A page counts once: the second answer replaces the first in the table.
    P0 = 1  # rows[0] is the repo check; the pages follow
    again = [i for i in range(len(PAGES)) if rows[P0 + i]["verdict"] == INFRA]
    if again and a.second_pass:
        print("-- second pass over %d page(s) that did not answer" % len(again), flush=True)
        for i in again:
            n0 = len(rows)
            page(*PAGES[i])
            r = rows.pop(n0)
            r["detail"] += " (second pass)"
            rows[P0 + i] = r
    prow = rows[P0:P0 + len(PAGES)]
    if all(r["verdict"] == INFRA and r["detail"].startswith("HTTP 400") for r in prow):
        try:
            (cs, cb), _ = retry(lambda: get(WEB + CONTROL, a.timeout), 2, a.backoff)
            control_ok = cs == 200 and len(cb) > 512
        except (Definite, Infra) as e:
            control_ok = False
            print("control page %s: %s" % (CONTROL, e), flush=True)
        if control_ok:
            print("-- every page answered 400 and the control page %s answered 200: the pages count as FAIL" % CONTROL, flush=True)
            for r in prow:
                r["verdict"] = FAIL
                r["detail"] += "; the control page %s answered 200, so it is this realm's pages that fail, not gnoweb" % CONTROL
    pages_live = all(r["verdict"] == LIVE for r in prow)
    fails = [r for r in rows if r["verdict"] == FAIL]
    infra = [r for r in rows if r["verdict"] == INFRA]
    overall = FAIL if fails else (INFRA if infra else LIVE)
    code = 1 if fails else (2 if infra else 0)
    line = "onyx-1: %s · %d/%d checks live, %d failed, %d inconclusive" % (overall, len(rows) - len(fails) - len(infra), len(rows), len(fails), len(infra))
    print(line)
    if a.summary:
        with open(a.summary, "a", encoding="utf-8") as f:
            f.write("### %s\n\n| Check | Verdict | Detail |\n|---|---|---|\n" % line)
            for r in rows:
                link = "[%s](%s)" % (r["check"], r["url"]) if r["url"].startswith("http") else "%s (`%s`)" % (r["check"], r["url"])
                f.write("| %s | %s | %s |\n" % (link, r["verdict"], r["detail"].replace("|", "\\|")))
            f.write("\nRead-only: no transaction, no key. Exit 2 (inconclusive) means Onyx's gnoweb or RPC did not answer in time.\n")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump({"overall": overall, "pages_live": pages_live, "rows": rows, "utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}, f, indent=1)
    return code


if __name__ == "__main__":
    sys.exit(main())
