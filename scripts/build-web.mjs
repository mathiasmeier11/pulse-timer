// Copies the static PWA files into www/ (Capacitor's webDir). No bundler needed.
import {cpSync, rmSync, mkdirSync} from 'node:fs';
const out = 'www';
rmSync(out, {recursive: true, force: true});
mkdirSync(out);
for (const f of ['index.html', 'privacy.html', 'support.html', 'manifest.webmanifest', 'go.wav', 'rest.wav', 'fonts', 'icons']) cpSync(f, `${out}/${f}`, {recursive: true});
console.log('www/ ready');
