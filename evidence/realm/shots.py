"""P1c: screenshot the realm's gnoweb pages at 1280 px and 390 px and measure the layout.

   python3 shots.py <outdir> <gnoweb-base-url> <realm-path-without-gno.land> <owner-address>

Per page and width it records: document scroll width vs viewport (horizontal scroll?), the
screen image box, and the keypad: how many distinct rows its 16 buttons sit on (4 = a 4x4 grid)
and the table's right edge. It also opens the first keypad link (gnoweb's $help call page) and
screenshots it, and writes a grayscale crop of the machine screen (afterglow legibility check).
"""
import json
import sys

from playwright.sync_api import sync_playwright

out, base, realm, owner = sys.argv[1:5]
pages = {
    "home": realm,
    "machine": realm + ":m/1",
    "machine-title": realm + ":m/2",
    "rom": realm + ":rom/2",
    "owner": realm + ":owner?addr=" + owner,
}
MEASURE = """() => {
  const r = e => { const b = e.getBoundingClientRect(); return [Math.round(b.x), Math.round(b.y), Math.round(b.width), Math.round(b.height)]; };
  const img = [...document.querySelectorAll('img')].find(i => (i.getAttribute('src') || '').startsWith('data:image/svg+xml'));
  const keys = [...document.querySelectorAll('a.gno-button')].filter(a => /func=Press/.test(a.getAttribute('href') || ''));
  const table = keys.length ? keys[0].closest('table') : null;
  const rows = table ? [...table.querySelectorAll('tr')].filter(tr => tr.querySelector('a.gno-button')).map(tr => tr.querySelectorAll('a.gno-button').length) : [];
  return {
    docScrollW: document.documentElement.scrollWidth, vw: innerWidth,
    hScroll: document.documentElement.scrollWidth > innerWidth,
    screen: img ? { box: r(img), natural: [img.naturalWidth, img.naturalHeight], srcBytes: img.getAttribute('src').length } : null,
    keypad: keys.length ? { buttons: keys.length, rows: rows.length, perRow: rows, table: table ? r(table) : null,
                            tableScrollW: table ? table.scrollWidth : null, labels: keys.map(k => k.textContent.trim()) } : null,
    forms: document.querySelectorAll('form').length,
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
            if k == "machine":
                pg.screenshot(path=f"{out}/{k}-{tag}-fold.png", full_page=False)
                img = pg.query_selector("img[src^='data:image/svg+xml']")
                if img:
                    img.screenshot(path=f"{out}/screen-{tag}.png")
                    pg.evaluate("document.querySelector(\"img[src^='data:image/svg+xml']\").style.filter='grayscale(1)'")
                    img.screenshot(path=f"{out}/screen-{tag}-grayscale.png")
                    pg.evaluate("document.querySelector(\"img[src^='data:image/svg+xml']\").style.filter=''")
                frm = pg.query_selector("form[data-controller='form-exec'], form")
                if frm:
                    frm.scroll_into_view_if_needed()
                    frm.screenshot(path=f"{out}/press-form-{tag}.png")
                key = pg.query_selector("a.gno-button[href*='func=Press']")
                href = key.get_attribute("href")
                pg.goto(base + href if href.startswith("/") else href, wait_until="networkidle")
                res[f"txlink-{tag}"] = {"href": href, **pg.evaluate("""() => ({
                    inputs: [...document.querySelectorAll('input')].filter(i => i.value && /func-Press/.test(i.name || i.id)).map(i => [i.name || i.id, i.value]),
                    command: (() => { const t = document.body.textContent; const i = t.indexOf('gnokey maketx call'); return i < 0 ? null : t.slice(i, i + 400).replace(/\s+/g, ' '); })(),
                    hScroll: document.documentElement.scrollWidth > innerWidth })""")}
                pg.screenshot(path=f"{out}/txlink-{tag}.png", full_page=False)
        ctx.close()
    b.close()
json.dump(res, open(f"{out}/measurements.json", "w"), indent=1)
print(json.dumps({k: {kk: v.get(kk) for kk in ("hScroll", "screen", "keypad", "forms", "inputs")} for k, v in res.items()}, indent=1))
