"""P1d: screenshot the new routes at 1280 px and 390 px and measure the layout.

   python3 shots-p1d.py <outdir> <gnoweb-base-url> <realm-path> <shared-id> <exhibit-id> <fork-id> <rom-id>

Per page and width: horizontal scroll (document scrollWidth vs viewport), every data: SVG screen's box
(rendered width/height), the widest table's right edge vs the viewport, and the number of keypad buttons.
"""
import json, sys
from playwright.sync_api import sync_playwright

out, base, realm, sh, ex, fk, rom = sys.argv[1:8]
pages = {
    "home": realm,
    "shared": f"{realm}:m/{sh}",
    "exhibit": f"{realm}:m/{ex}",
    "preview": f"{realm}:m/{ex}?preview=6",
    "fork-finished": f"{realm}:m/{fk}",
    "rom-board": f"{realm}:rom/{rom}",
    "gas": f"{realm}:gas",
}
MEASURE = """() => {
  const r = e => { const b = e.getBoundingClientRect(); return [Math.round(b.x), Math.round(b.y), Math.round(b.width), Math.round(b.height)]; };
  const imgs = [...document.querySelectorAll('img')].filter(i => (i.getAttribute('src') || '').startsWith('data:image/svg+xml'));
  const tables = [...document.querySelectorAll('table')].map(t => ({box: r(t), scrollW: t.scrollWidth, clientW: t.clientWidth}));
  return {
    docScrollW: document.documentElement.scrollWidth, vw: innerWidth,
    hScroll: document.documentElement.scrollWidth > innerWidth,
    screens: imgs.map(i => ({box: r(i), alt: i.alt})),
    tables: tables.filter(t => t.box[0] + t.box[2] > innerWidth + 1 || t.scrollW > t.clientW + 1),
    pressButtons: document.querySelectorAll("a.gno-button[href*='func=Press']").length,
    htmlBytes: document.documentElement.outerHTML.length,
  };
}"""
res = {}
with sync_playwright() as p:
    b = p.chromium.launch()
    for vw, vh, tag in [(1280, 900, "desktop"), (390, 844, "390")]:
        ctx = b.new_context(viewport={"width": vw, "height": vh}, device_scale_factor=2 if tag == "390" else 1)
        pg = ctx.new_page()
        for k, u in pages.items():
            pg.goto(base + u, wait_until="networkidle")
            res[f"{k}-{tag}"] = pg.evaluate(MEASURE)
            pg.screenshot(path=f"{out}/{k}-{tag}.png", full_page=True)
            if k == "home":
                pg.screenshot(path=f"{out}/{k}-{tag}-fold.png", full_page=False)
        ctx.close()
    b.close()
json.dump(res, open(f"{out}/measurements.json", "w"), indent=1)
for k, v in res.items():
    print(k, "hScroll" if v["hScroll"] else "ok", "screens", [s["box"][2:] for s in v["screens"]][:8], "wide-tables", len(v["tables"]), "press", v["pressButtons"])
