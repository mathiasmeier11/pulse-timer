// Copies the static PWA files into www/ (Capacitor's webDir). No bundler needed.
import {cpSync, rmSync, mkdirSync, readdirSync} from 'node:fs';
const out = 'www';
rmSync(out, {recursive: true, force: true});
mkdirSync(out);
for (const f of ['index.html', 'privacy.html', 'support.html', 'manifest.webmanifest', 'sounds', 'fonts', 'icons', 'themes']) cpSync(f, `${out}/${f}`, {recursive: true});
// iOS notification sounds must sit at the top level of the bundled web folder
for (const f of readdirSync('sounds')) if (f.startsWith('n-')) cpSync(`sounds/${f}`, `${out}/${f}`);
console.log('www/ ready');
