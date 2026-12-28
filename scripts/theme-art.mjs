// Draws the pictures of the themes (themes/*.webp): sun, moon, mars, saturn, nebula, black hole.
// Everything is computed here, no photo is used. Run: node scripts/theme-art.mjs [name ...]   (needs python3 with Pillow for webp)
import {writeFileSync, mkdirSync, rmSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {tmpdir} from 'node:os';
mkdirSync('themes', {recursive: true});
const fr = x => x - Math.floor(x), mix = (a, b, t) => a + (b - a) * t, cl = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), ss = (a, b, x) => { x = cl((x - a) / (b - a)); return x * x * (3 - 2 * x) };
const hash = (x, y, z) => { let h = Math.imul(x, 374761393) ^ Math.imul(y, 668265263) ^ Math.imul(z, 1274126177); h = Math.imul(h ^ (h >>> 13), 1103515245); return ((h ^ (h >>> 16)) >>> 0) / 4294967295 };
const noise = (x, y, z) => { const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z), f = t => t * t * t * (t * (t * 6 - 15) + 10), u = f(x - X), v = f(y - Y), w = f(z - Z);
  const l = (a, b, c) => mix(hash(X, b, c), hash(X + 1, b, c), u); return mix(mix(l(0, Y, Z), l(0, Y + 1, Z), v), mix(l(0, Y, Z + 1), l(0, Y + 1, Z + 1), v), w) };
const fbm = (x, y, z, o = 6, g = .5) => { let a = 1, s = 0, n = 0; for (let i = 0; i < o; i++) { s += a * noise(x, y, z); n += a; a *= g; x = x * 2.03 + 11; y = y * 2.03 + 7; z = z * 2.03 + 3 } return s / n };
const ramp = (st, t) => { t = cl(t); for (let i = 1; i < st.length; i++) if (t <= st[i][0]) { const [a, c] = st[i - 1], [b, d] = st[i], k = (t - a) / (b - a); return c.map((x, j) => mix(x, d[j], k)) } return st[st.length - 1][1] };
const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255), R = l => l.map(([t, h]) => [t, hex(h)]);
const norm = v => { const l = Math.hypot(...v); return v.map(x => x / l) }, dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
function out(name, w, h, f, q = 82) { const b = Buffer.alloc(w * h * 4);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const c = f(x + .5, y + .5), i = (y * w + x) * 4; for (let k = 0; k < 4; k++) b[i + k] = 255 * cl(c[k]) }
  const t = `${tmpdir()}/${name}.rgba`; writeFileSync(t, b);
  execFileSync('python3', ['-c', `from PIL import Image;Image.frombytes('RGBA',(${w},${h}),open('${t}','rb').read()).save('themes/${name}.webp',quality=${q},method=6)`]); rmSync(t); console.log(name) }
const sphere = (N, shade) => (x, y) => { const X = (x / N - .5) * 2, Y = (y / N - .5) * 2, r = Math.hypot(X, Y); if (r > 1.004) return [0, 0, 0, 0]; const k = Math.min(r, .9999) / (r || 1), p = [X * k, Y * k, Math.sqrt(1 - Math.min(r, .9999) ** 2)]; return [...shade(p, r), cl((1 - r) * N / 2 + .5)] };
/* round hollows with a raised edge, on a unit sphere */
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const holes = (n, a, b, pw) => Array.from({length: n}, () => { const z = rnd() * 2 - 1, t = rnd() * 6.2832, s = Math.sqrt(1 - z * z); return {c: [s * Math.cos(t), z, Math.abs(s * Math.sin(t))], r: a + (b - a) * rnd() ** pw, d: .5 + rnd() * .5} });
const grid = l => { const G = {}; for (const h of l) { const k = 1.9 * h.r; for (let i = Math.floor((h.c[0] - k) * 10); i <= (h.c[0] + k) * 10; i++) for (let j = Math.floor((h.c[1] - k) * 10); j <= (h.c[1] + k) * 10; j++) (G[i + ',' + j] ||= []).push(h) } return G };
const pit = (G, p) => { let h = 0; for (const c of G[Math.floor(p[0] * 10) + ',' + Math.floor(p[1] * 10)] || []) { const d = Math.hypot(p[0] - c.c[0], p[1] - c.c[1], p[2] - c.c[2]) / c.r; if (d < 1.9) h += c.r * c.d * (d < 1 ? (d * d * 1.25 - 1) * .55 : .1375 * Math.exp(-(d - 1) * 4.5)) } return h };
const bump = (H, p, k, e = .0022) => { const h = H(p), a = H([p[0] + e, p[1], p[2]]), b = H([p[0], p[1] + e, p[2]]); return norm([p[0] - k * (a - h) / e, p[1] - k * (b - h) / e, p[2]]) };
const N = 1000, L = norm([-.55, -.45, .62]);
const art = {
  moon() { const G = grid([...holes(26, .07, .17, 2), ...holes(900, .008, .06, 4)]), H = p => pit(G, p) + .012 * fbm(p[0] * 9, p[1] * 9, p[2] * 9, 6);
    out('moon', N, N, sphere(N, p => { const m = ss(.47, .6, fbm(p[0] * 1.5 + 4.2, p[1] * 1.5 + 1, p[2] * 1.5 + 9, 5)), a = .86 - .36 * m + .14 * (fbm(p[0] * 14, p[1] * 14, p[2] * 14, 5) - .5), l = Math.max(0, dot(bump(H, p, .95), L)) ** .8, v = a * (.1 + 1.05 * l); return [v * .99, v, v * 1.03] })) },
  mars() { const G = grid(holes(240, .01, .07, 4)), H = p => pit(G, p) * .5 + .022 * fbm(p[0] * 6, p[1] * 6, p[2] * 6, 7), C = R([[0, '#4a1f14'], [.38, '#7d3418'], [.5, '#b9522a'], [.62, '#d9763f'], [.8, '#efa56b'], [1, '#f6c795']]);
    out('mars', N, N, sphere(N, (p, r) => { const w = fbm(p[0] * 2.2, p[1] * 2.2, p[2] * 2.2, 5), t = fbm(p[0] * 2 + 2 * w, p[1] * 3.2 + 5, p[2] * 2 + 2 * w, 8, .55), cap = ss(.885, .925, p[1] + .05 * (fbm(p[0] * 9, p[1] * 9, p[2] * 9, 5) - .5) * 2), l = Math.max(0, dot(bump(H, p, .9), L)) ** .85;
      const c = ramp(C, (t - .5) * 2.1 + .5).map((x, i) => mix(x, [.97, .95, .93][i], cap)), rim = ss(.86, 1, r) * Math.max(0, dot(p, L)) * .5; return c.map((x, i) => x * (.07 + 1.12 * l) + rim * [1, .62, .42][i]) })) },
  sun() { const C = R([[0, '#5a1200'], [.25, '#b93a02'], [.45, '#ef7410'], [.62, '#ffa726'], [.8, '#ffd257'], [1, '#fff6cf']]), S = [[-.38, .3, .06], [-.27, .34, .035], [.42, -.2, .05], [.3, .52, .03]];
    out('sun', N, N, sphere(N, (p, r) => { const w = fbm(p[0] * 3, p[1] * 3, p[2] * 3, 4), g = fbm(p[0] * 26 + 3 * w, p[1] * 26 + 3 * w, p[2] * 26, 4, .6), f = Math.abs(fbm(p[0] * 5 + 2 * w, p[1] * 5, p[2] * 5 + 2 * w, 6, .55) - .5) * 2; let t = .82 - .36 * r ** 3 + (g - .5) * .55 - .28 * (1 - ss(0, .16, f)) + .14 * ss(.25, .5, f);
      for (const [x, y, s] of S) t -= .75 * Math.exp(-(((p[0] - x) ** 2 + (p[1] - y) ** 2) / (s * s)) * (1 + .8 * (g - .5))); return ramp(C, t) })) },
  saturn() { const W = 1500, HH = 900, r = 250, tl = -.34, B = R([[0, '#8d7452'], [.25, '#b89b71'], [.45, '#d8c095'], [.6, '#c9ab7b'], [.8, '#e9dab7'], [1, '#f4ecd3']]), op = .3;
    const body = (p, rr) => { const y = p[1] * Math.cos(.3) - p[2] * Math.sin(.3), t = fbm(3, y * 7 + .05 * fbm(p[0] * 3, y * 20, p[2] * 3, 4), 5, 5, .62), l = Math.max(0, dot(p, L)) ** .8; return ramp(B, (t - .5) * 2.2 + .55).map(x => x * (.05 + 1.05 * l)) };
    const ring = d => d < 1.24 || d > 2.27 ? 0 : (d < 1.53 ? .25 * ss(1.24, 1.5, d) : d < 1.95 ? .78 + .22 * noise(d * 60, 1, 1) : d < 2.03 ? .05 : .58 + .12 * noise(d * 50, 2, 1)) * (1 - ss(2.24, 2.27, d)) * (.75 + .25 * noise(d * 130, 5, 1));
    out('saturn', W, HH, (x, y) => { const X0 = (x - W / 2) / r, Y0 = (y - HH / 2) / r, X = X0 * Math.cos(tl) + Y0 * Math.sin(tl) * -1, Y = X0 * Math.sin(tl) + Y0 * Math.cos(tl), q = Math.hypot(X, Y), d = Math.hypot(X, Y / op), a = ring(d), front = Y > 0;
      let c = [0, 0, 0], al = 0; if (q < 1.004) { const k = Math.min(q, .9999); c = body([X, Y, Math.sqrt(1 - k * k)], q); const s = ring(Math.hypot(X + .1, (Y + .14) / op)); if (Y > -.2 && Y < .16) c = c.map(v => v * (1 - .55 * s * ss(-.2, -.1, Y))); al = cl((1 - q) * r + .5) }
      if (a > 0 && (front || q >= 1)) { const sh = front ? 1 : 1 - .8 * ss(.1, .4, X) * (1 - ss(1.05, 1.75, X)), rc = [.93, .85, .7].map(v => v * (.45 + .6 * a) * sh), k = a * .96; c = c.map((v, i) => mix(v, rc[i], al ? k : 1)); al = al ? 1 : k } else if (a > 0 && al < 1) al = Math.max(al, a * .9);
      return [...c, al] });
    const M = 900; out('saturn-d', M, M, sphere(M, body)) },
  nebula() { const W = 1000, HH = 1500, st = Array.from({length: 900}, () => [rnd() * W, rnd() * HH, .5 + 1.5 * rnd() ** 6, .3 + .7 * rnd()]), G = {}; st.forEach(s => (G[(s[0] >> 4) + ',' + (s[1] >> 4)] ||= []).push(s));
    out('nebula', W, HH, (x, y) => { const X = x / 420, Y = y / 420, w1 = fbm(X * 1.3, Y * 1.3, 1, 6), w2 = fbm(X * 1.3 + 7, Y * 1.3 + 3, 4, 6), a = fbm(X * 1.2 + 2.6 * w1, Y * 1.2 + 2.6 * w2, 2, 7, .53), b = fbm(X * 1.6 + 2 * w2 + 9, Y * 1.6 + 2 * w1, 8, 7, .53), dk = ss(.5, .68, fbm(X * 2.4 + 3 * w2, Y * 2.4 + 2 * w1, 15, 7, .56));
      const p = ss(.43, .72, a), t = ss(.45, .72, b), hot = ss(.62, .78, a) * ss(.42, .6, b); let c = [.022 + .8 * p * .95 + .05 * t, .018 + .16 * p + .5 * t, .06 + .55 * p + .56 * t]; c = c.map((v, i) => (v * .8 + hot * [1, .72, .6][i] * .75) * (1 - .8 * dk));
      for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (const s of G[(((x | 0) >> 4) + i) + ',' + (((y | 0) >> 4) + j)] || []) { const d = Math.hypot(x - s[0], y - s[1]), g = s[3] * Math.exp(-((d / s[2]) ** 2)); c = c.map(v => v + g) } return [...c, 1] }, 74) },
  hole() { const W = 1500, HH = 900, r = 170, C = R([[0, '#1a0702'], [.3, '#8a3a12'], [.55, '#e08a3c'], [.78, '#ffd59a'], [1, '#fff7e6']]);
    out('hole', W, HH, (x, y) => { const a0 = -.2, X0 = (x - W / 2) / r, Y0 = (y - HH / 2) / r, X = X0 * Math.cos(a0) + Y0 * Math.sin(a0), Y = -X0 * Math.sin(a0) + Y0 * Math.cos(a0), q = Math.hypot(X, Y), an = Math.atan2(Y, X), dop = 1.0 - .42 * X / Math.max(1, q);
      const str = (d, k) => .55 + .9 * (fbm(d * 7, k, 3, 5, .6) - .3); let e = 0;
      e += Math.exp(-(((q - 1.03) / .025) ** 2)) * 1.1; const hal = q > 1.05 ? Math.exp(-(q - 1.05) / .34) * str(q * 1.6, an * 1.2) * (Y < 0 ? 1 : .62) : 0; e += hal * .9;
      const d = Math.hypot(X, Y / .085), disc = d > 1.3 && d < 4.2 ? ss(1.3, 1.6, d) * Math.exp(-(d - 1.5) / 1.25) * str(d, 2 + Math.atan2(Y / .085, X) * .7) * 1.35 : 0, front = Y > -.02; if (front || q > 1.02) e += disc;
      e *= dop; const gl = .16 * Math.exp(-Math.max(0, q - 1) / .8) * (1 - ss(1.4, 2.5, q)), c = ramp(C, e * .85), al = cl(e * 1.5 + gl); return q < 1 && e < .02 ? [0, 0, 0, 1] : [...c.map((v, i) => mix([.6, .28, .1][i], v, cl(e * 4))), Math.max(al, q < 1.02 ? 1 : 0)] }) }};
for (const n of process.argv[2] ? process.argv.slice(2) : Object.keys(art)) art[n]();
