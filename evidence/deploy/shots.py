"""Screenshot realm pages in gnoweb at 1280 and 390 px; record HTTP status, horizontal scroll and what is above the fold.
   python3 evidence/deploy/shots.py <outdir> <gnoweb base> <realm path> [route ...]   (routes: "" = home, ":m/2", ...)
Writes <outdir>/<name>-<width>-fold.png, <name>-<width>-full.png and <outdir>/shots.json."""
import json, sys
from playwright.sync_api import sync_playwright
out, base, realm = sys.argv[1:4]
routes = sys.argv[4:] or [""]
M = """() => ({scrollW: document.documentElement.scrollWidth, vw: innerWidth, hScroll: document.documentElement.scrollWidth > innerWidth,
  pageH: document.documentElement.scrollHeight,
  aboveFold: [...document.querySelectorAll('h1,h2,img,a.gno-button,strong')].filter(e => e.getBoundingClientRect().top < innerHeight && e.getBoundingClientRect().bottom > 0)
    .map(e => e.tagName + ': ' + (e.alt || e.textContent || '').trim().slice(0, 70))})"""
res = {}
with sync_playwright() as p:
    b = p.chromium.launch()
    for vw, vh, t in [(1280, 800, "1280"), (390, 844, "390")]:
        pg = b.new_context(viewport={"width": vw, "height": vh}, device_scale_factor=1 if t == "1280" else 2).new_page()
        for r in routes:
            name = "home" if r == "" else r.strip(":").replace("/", "-").split("?")[0]
            resp = pg.goto(base + realm + r, wait_until="networkidle")
            res[f"{name}-{t}"] = dict(url=base + realm + r, status=resp.status, **pg.evaluate(M))
            pg.screenshot(path=f"{out}/{name}-{t}-fold.png"); pg.screenshot(path=f"{out}/{name}-{t}-full.png", full_page=True)
    b.close()
json.dump(res, open(f"{out}/shots.json", "w"), indent=1)
for k, v in res.items(): print(k, v["status"], "hScroll" if v["hScroll"] else "no-hscroll", v["aboveFold"][:6])
