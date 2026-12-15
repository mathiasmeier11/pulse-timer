// Compares the web and Swift dumps entry by entry.
import {readFileSync} from 'node:fs';
const [a, b] = process.argv.slice(2).map(f => JSON.parse(readFileSync(f, 'utf8')));
const canon = x => JSON.stringify(x, (k, v) => v && typeof v === 'object' && !Array.isArray(v) ? Object.fromEntries(Object.keys(v).sort().map(k => [k, v[k]])) : v);
let bad = 0, segs = 0;
a.forEach((w, n) => {
  const s = b[n]; segs += w.segs.length;
  if (!s || w.name !== s.name) { bad++; console.log('NAME', w.name, '≠', s && s.name); return }
  if (canon(w.segs) !== canon(s.segs)) {
    bad++; console.log('DIFF', w.name);
    w.segs.forEach((g, i) => { if (canon(g) !== canon(s.segs[i])) console.log('  #' + i, canon(g), '\n   ', canon(s.segs[i])) });
    if (w.segs.length !== s.segs.length) console.log('  length', w.segs.length, s.segs.length);
  }
});
if (a.length !== b.length) { bad++; console.log('COUNT', a.length, b.length) }
console.log(bad ? `${bad} workout(s) differ` : `OK: ${a.length} workouts, ${segs} segments identical`);
process.exit(bad ? 1 : 0);
