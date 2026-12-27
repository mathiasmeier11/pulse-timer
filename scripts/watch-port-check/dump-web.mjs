// Dumps index.html build() for every built-in preset and the mode defaults, as JSON lines.
// tr() is stubbed to return its key, so labels compare as keys.
import {readFileSync} from 'node:fs';
const lines = readFileSync(new URL('../../index.html', import.meta.url), 'utf8').split('\n');
const from = lines.findIndex(l => l.startsWith('const DEF={'));
const to = lines.findIndex(l => l.startsWith('/* ---------- sessions: where'));
const code = lines.slice(from, to).join('\n')
  .replace(/^const saved=LS\.get\('cfg',\{\}\);$/m, 'const saved={};')
  .replace(/^let user=LS\.get\('presets',\[\]\);$/m, 'let user=[];')
  .replace(/^const save=.*$/m, '');
const tr = k => k, clone = o => JSON.parse(JSON.stringify(o));
const f = new Function('tr', 'clone', code + '\nreturn {build, BUILTIN, DEF};');
const {build, BUILTIN, DEF} = f(tr, clone);
const out = [];
const norm = segs => segs.map(g => {
  const o = {k: g.k, d: g.d === Infinity ? 'inf' : g.d, lbl: g.lbl};
  for (const x of ['r', 'R', 'c', 'C', 'i', 'I']) if (g[x] != null) o[x] = g[x];
  for (const x of ['tap', 'up', 'fin', 'cust']) if (g[x]) o[x] = true;
  o.s = g.s; o.e = g.e === Infinity ? 'inf' : g.e; return o;
});
for (const m of ['tabata', 'emom', 'amrap', 'fortime', 'custom']) out.push({name: 'default ' + m, segs: norm(build(m, DEF[m]))});
BUILTIN.forEach((p, i) => out.push({name: 'b' + i + ' ' + p.n, segs: norm(build(p.m, p.d))}));
// a few edge cases: no prep, no rest, cycleRest 0, cool-down, short EMOM, item with 0 s
const extra = [
  ['tabata', {prep: 0, work: 20, rest: 0, rounds: 3, cycles: 2, cycleRest: 0, cool: 30}],
  ['tabata', {prep: 5, work: 20, rest: 10, rounds: 2, cycles: 3, cycleRest: 0, cool: 0}],
  ['emom', {prep: 0, every: 45, rounds: 3}],
  ['fortime', {prep: 0, cap: 0}],
  ['custom', {prep: 0, sets: 2, setRest: 0, items: [{n: 'A', t: 30, k: 'work'}, {n: '', t: 0, k: 'rest'}, {n: '', t: 15, k: 'rest'}, {n: '', t: 20, k: 'work'}]}]];
extra.forEach(([m, d], i) => out.push({name: 'x' + i + ' ' + m, mode: m, cfg: d, segs: norm(build(m, d))}));
console.log(JSON.stringify(out, null, 1));
