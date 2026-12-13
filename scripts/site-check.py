#!/usr/bin/env python3
"""The judge page says what the README says, and the live site serves what is in site/.

  python3 scripts/site-check.py                              # offline: JUDGE.md + site/judge/ carry the README claim
  python3 scripts/site-check.py https://crowdpad.edycu.dev   # + live: every file in site/ is served byte for byte,
                                                             #   pages 200 with canonical/og:url on that origin,
                                                             #   and the live judge page shows the claim
  python3 scripts/site-check.py --submit                     # + the submit gate: README, JUDGE.md and the judge page
                                                             #   link a public demo video (fails until they do)
The claim is the README's tagline (the <p><em>…</em></p> under the title). Standard library only. Exit 0 = all pass.
"""
import hashlib
import html
import os
import re
import sys
import time
import urllib.error
import urllib.request

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SITE = os.path.join(ROOT, "site")
PAGES = {"": "index.html", "deck/": "deck/index.html", "judge/": "judge/index.html"}
fails = []


def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + (" — " + detail if detail else ""))
    if not ok:
        fails.append(name)


def visible(page):
    page = re.sub(r"<(script|style)\b.*?</\1>", " ", page, flags=re.S | re.I)
    page = re.sub(r"</?(span|b|i|em|strong|code|a|small)\b[^>]*>", "", page, flags=re.I)  # inline: no word break
    page = re.sub(r"<[^>]+>", " ", page)
    return re.sub(r"\s+", " ", html.unescape(page)).strip()


def claim():
    readme = open(os.path.join(ROOT, "README.md"), encoding="utf-8").read()
    m = re.search(r"<p><em>(.+?)</em></p>", readme)
    assert m, "README.md: no <p><em>tagline</em></p>"
    return re.sub(r"\s+", " ", m.group(1)).strip()


def fetch(url, tries=5):
    last = None
    for i in range(tries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "crowdpad-site-check/1", "Cache-Control": "no-cache"})
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.status, r.read()
        except urllib.error.HTTPError as e:
            if e.code < 500:
                return e.code, e.read()
            last = "HTTP %d" % e.code
        except OSError as e:
            last = type(e).__name__
        time.sleep(2 * (2 ** i))
    return None, last


def offline(c):
    md = re.sub(r"\s+", " ", open(os.path.join(ROOT, "JUDGE.md"), encoding="utf-8").read())
    check("JUDGE.md carries the README claim", c in md)
    page = open(os.path.join(SITE, "judge", "index.html"), encoding="utf-8").read()
    check("site/judge/index.html shows the README claim (visible text)", c in visible(page))
    for path, f in PAGES.items():
        check("site/%s exists" % f, os.path.exists(os.path.join(SITE, f)))


def live(base, c):
    base = base.rstrip("/")
    for path, f in PAGES.items():
        st, body = fetch("%s/%s" % (base, path))
        check("%s/%s answers 200" % (base, path), st == 200, str(st if st else body))
        if st != 200:
            continue
        text = body.decode("utf-8", "replace")
        can = re.search(r'<link rel="canonical" href="([^"]+)"', text)
        ogu = re.search(r'<meta property="og:url" content="([^"]+)"', text)
        ogi = re.search(r'<meta property="og:image" content="([^"]+)"', text)
        want = "%s/%s" % (base, path)
        check("/%s canonical + og:url = %s" % (path, want), bool(can and ogu) and can.group(1) == want and ogu.group(1) == want,
              "canonical %s, og:url %s" % (can and can.group(1), ogu and ogu.group(1)))
        check("/%s og:image on %s" % (path, base), bool(ogi) and ogi.group(1).startswith(base + "/"), ogi and ogi.group(1))
        if path == "judge/":
            check("live /judge/ shows the README claim", c in visible(text))
    n = same = 0
    diff = []
    for d, _, files in os.walk(SITE):
        for fn in sorted(files):
            rel = os.path.relpath(os.path.join(d, fn), SITE).replace(os.sep, "/")
            url = "%s/%s" % (base, rel[:-len("index.html")] if rel.endswith("index.html") else rel)
            st, body = fetch(url)
            n += 1
            local = open(os.path.join(SITE, rel), "rb").read()
            if st == 200 and hashlib.sha256(body).digest() == hashlib.sha256(local).digest():
                same += 1
            else:
                diff.append("%s (%s)" % (rel, st))
    check("live == site/ byte for byte (%d/%d files)" % (same, n), same == n, ", ".join(diff[:6]))


def submit_gate():
    """The demo video is a hard gate of the event: before submitting, every judge-facing page must link it."""
    readme = open(os.path.join(ROOT, "README.md"), encoding="utf-8").read()
    m = re.search(r"^- \*\*Demo video:\*\* .*?(https?://[^\s)\]>;,\"']+)", readme, re.M)
    check("--submit: README Demo Materials links the demo video", bool(m),
          "the line has no URL yet" if not m else m.group(1))
    if m:
        url = m.group(1).rstrip(".")
        for rel in ("JUDGE.md", "site/judge/index.html"):
            body = open(os.path.join(ROOT, rel), encoding="utf-8").read()
            check("--submit: %s links the same video" % rel, url in body or html.escape(url) in body, url)


def main():
    c = claim()
    print("claim: " + c)
    offline(c)
    if "--submit" in sys.argv:
        submit_gate()
    for base in [a for a in sys.argv[1:] if a.startswith("http")]:
        live(base, c)
    print("%s · %d failed" % ("site-check PASS" if not fails else "site-check FAIL", len(fails)))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
