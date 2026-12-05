// Replays a recorded run with site/assets/chip8.wasm and compares every frame with the chain's.
// Usage: node scripts/sitewasm/verify.cjs [evidence/site/dev20/maze.tsv]  (exit 1 on any difference)
// The tsv rows (step, key, height, gas_used, tx_hash, frame, status) come from gnokey receipts and the
// realm's own machine page (vm/qrender) after each transaction; `frame` is the first 16 hex digits of FrameHash.
const fs = require('fs'), path = require('path');
const root = path.join(__dirname, '../..');
const assets = process.env.SITE_ASSETS || path.join(root, 'site/assets'); // a rebuilt copy can be checked too
require(path.join(assets, 'wasm_exec.js'));
const tsv = process.argv[2] || path.join(root, 'evidence/site/dev20/maze.tsv');
const rows = fs.readFileSync(tsv, 'utf8').trim().split('\n').slice(1).map(l => l.split('\t'));
const renders = path.join(path.dirname(tsv), 'maze');
const go = new Go();
WebAssembly.instantiate(fs.readFileSync(path.join(assets, 'chip8.wasm')), go.importObject).then(r => {
  go.run(r.instance);
  const c = globalThis.chip8wasm, rom = new Uint8Array(fs.readFileSync(path.join(root, 'roms/maze.ch8')));
  let hashOK = 0, svgOK = 0;
  for (const [step, key, height, gas, , frame, status] of rows) {
    const res = step === '00' ? c.boot(rom, 'vip', 300) : c.press(parseInt(key, 16), 300);
    // the realm's page embeds chip8.SVG(FB, Prev) as base64: compare byte for byte
    const md = fs.readFileSync(path.join(renders, step + '.md'), 'utf8');
    const b64 = (md.match(/data:image\/svg\+xml;base64,([A-Za-z0-9+/=]+)\)/) || [])[1];
    const svgEq = b64 !== undefined && Buffer.from(b64, 'base64').toString() === res.svg;
    const hashEq = res.hash.slice(0, 16) === frame;
    hashOK += hashEq; svgOK += svgEq;
    console.log([step, key, height, gas, frame, res.hash.slice(0, 16), hashEq ? 'hash=' : 'HASH!', svgEq ? 'svg=' : 'SVG!', res.status].join('\t'));
  }
  console.log(`frames ${rows.length} · hash equal ${hashOK}/${rows.length} · svg byte-identical ${svgOK}/${rows.length}`);
  process.exit(hashOK === rows.length && svgOK === rows.length ? 0 : 1);
});
