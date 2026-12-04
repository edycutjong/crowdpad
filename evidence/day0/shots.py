"""Day-0 check 4: screenshot both display paths at 1280 px and 390 px.
   python3 shots.py <outdir> [gnoweb-base-url] [file-prefix]"""
import sys, json
from playwright.sync_api import sync_playwright
base=sys.argv[2] if len(sys.argv)>2 else "http://127.0.0.1:8888"; tag0=sys.argv[3] if len(sys.argv)>3 else ""
out=sys.argv[1]; A="g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg"
pages={"pct-svg":f"/r/{A}/day0:svg/{A}","b64-svg":f"/r/{A}/day0b:svg/{A}","halfblock":f"/r/{A}/day0b:blk/{A}"}
res={}
with sync_playwright() as p:
    b=p.chromium.launch()
    for vw,vh,tag in [(1280,900,"desktop"),(390,844,"390")]:
        ctx=b.new_context(viewport={"width":vw,"height":vh},device_scale_factor=2 if tag=="390" else 1)
        pg=ctx.new_page()
        for k,u in pages.items():
            pg.goto(base+u, wait_until="networkidle")
            info=pg.evaluate("""()=>{const i=document.querySelector('main img[alt=frame], img[alt=frame]');
              const pre=[...document.querySelectorAll('pre')].find(p=>/[▀▄█]/.test(p.textContent));
              const r=x=>x?x.getBoundingClientRect():null;
              return {img: i?{src_prefix:i.getAttribute('src').slice(0,40), natural:[i.naturalWidth,i.naturalHeight], box:r(i)&&[Math.round(r(i).width),Math.round(r(i).height)]}:null,
                      pre: pre?{box:[Math.round(r(pre).width),Math.round(r(pre).height)], scrollW:pre.scrollWidth, clientW:pre.clientWidth, lines:pre.textContent.split('\\n').length}:null,
                      docScrollW:document.documentElement.scrollWidth, vw:innerWidth}}""")
            pg.screenshot(path=f"{out}/{tag0}{k}-{tag}.png", full_page=False)
            res[f"{k}-{tag}"]=info
        ctx.close()
    b.close()
print(json.dumps(res,indent=1))
