// iPad 13" App Store screenshots (2064x2752 = 1032x1376 pt @2x) of the web build, driven over the Chrome DevTools Protocol.
// Serve www/ (python3 -m http.server 8765 -d www), then: node scripts/ipad-screenshots.mjs http://127.0.0.1:8765/index.html appstore/ipad-13/en en
import {spawn} from 'node:child_process';
import {writeFileSync, mkdirSync, mkdtempSync} from 'node:fs';
import {tmpdir} from 'node:os';
const [url, out, lang] = process.argv.slice(2);
mkdirSync(out, {recursive: true});
const prof = mkdtempSync(tmpdir() + '/chr');
const port = 9300 + Math.floor(Math.random() * 500);
const chrome = spawn('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  ['--headless=new', `--remote-debugging-port=${port}`, `--user-data-dir=${prof}`, '--no-first-run', '--hide-scrollbars', '--autoplay-policy=no-user-gesture-required', 'about:blank'], {stdio: 'ignore'});
const sleep = ms => new Promise(r => setTimeout(r, ms));
let targets;
for (let i = 0; i < 50; i++) { try { targets = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); break } catch { await sleep(200) } }
const page = targets.find(t => t.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise(r => ws.onopen = r);
let id = 0; const pend = {};
ws.onmessage = e => { const m = JSON.parse(e.data); if (m.id && pend[m.id]) { pend[m.id](m); delete pend[m.id] } };
const send = (method, params = {}) => new Promise(r => { const i = ++id; pend[i] = r; ws.send(JSON.stringify({id: i, method, params})) });
const js = async expr => { const r = await send('Runtime.evaluate', {expression: expr, awaitPromise: true, returnByValue: true}); if (r.result.exceptionDetails) throw new Error(JSON.stringify(r.result.exceptionDetails)); return r.result.result.value };
await send('Page.enable'); await send('Runtime.enable');
await send('Emulation.setDeviceMetricsOverride', {width: 1032, height: 1376, deviceScaleFactor: 2, mobile: true});
await send('Emulation.setTouchEmulationEnabled', {enabled: true});
// a clock the script can move forward, so a 4-minute Tabata ends without waiting
await send('Page.addScriptToEvaluateOnNewDocument', {source: `(()=>{const n=Date.now.bind(Date);window.__off=0;Date.now=()=>n()+window.__off})();`});
await send('Page.navigate', {url}); await sleep(1500);
await js(`localStorage.clear();localStorage.setItem('pulse.set',JSON.stringify({lang:'${lang}',theme:'pulse'}));location.reload()`);
await sleep(2500);
const shot = async name => { const r = await send('Page.captureScreenshot', {format: 'png'}); writeFileSync(`${out}/${name}.png`, Buffer.from(r.result.data, 'base64')); console.log(lang, name) };
await shot('01-home');
await js(`document.querySelector('#goBtn').click()`); await sleep(500);
await js(`window.__off+=12000`); await sleep(900); await shot('02-work');
await js(`window.__off+=20500`); await sleep(900); await shot('03-rest');
await js(`window.__off+=240000`); await sleep(1500); await shot('04-done');
await js(`document.querySelector('#back').click()`); await sleep(500);
await js(`document.querySelector('[data-m=custom]').click();window.scrollTo(0,0)`); await sleep(800); await shot('05-circuit');
ws.close(); chrome.kill();
