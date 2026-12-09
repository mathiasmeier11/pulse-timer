# Pulse Timer – Tabata & interval timer

Timer d'intervalles installable sur iPhone (PWA) : Tabata, EMOM, AMRAP, For Time, Circuit.

## Installer sur l'iPhone
1. Ouvre l'URL GitHub Pages du repo dans **Safari**.
2. Touche **Partager** → **Sur l'écran d'accueil**.
3. Lance Pulse Timer depuis l'icône : plein écran, fonctionne hors ligne.

Aucun build : site statique (index.html, manifest, service worker, polices locales).

## App iOS (App Store)
L'app iOS emballe les mêmes fichiers avec [Capacitor 8](https://capacitorjs.com) et ajoute : haptique, écran toujours allumé, alertes (notifications locales) écran verrouillé.

Prérequis sur le Mac : Xcode 26 ou plus récent, Node 22+.

```bash
npm install
npm run ios        # copie le web dans www/, synchronise ios/ et ouvre Xcode
```
Dans Xcode : cible **App** › *Signing & Capabilities* › choisir ta Team, puis *Product › Archive* › *Distribute App* › *App Store Connect*.

Fiche App Store prête à copier : [appstore/metadata.md](appstore/metadata.md). Politique de confidentialité : `privacy.html`, assistance : `support.html`.

## Sons et voix
Packs de sons (`sounds/ring-*`, `sounds/doux-*`) synthétisés pour Pulse Timer. Voix des coachs (`sounds/<coach>/`) générées hors ligne : Camille, Mike, Rex, Jay, Bass, Kate, Dora (es) et Nicola (it) avec le modèle libre [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) (licence Apache 2.0) ; Thorsten (de) avec [Piper](https://github.com/rhasspy/piper) `de_DE-thorsten-medium` (données CC0). Script : `scripts/gen-voices.py`. Les fichiers `sounds/n-*.wav` servent de sons aux alertes écran verrouillé (copiés à la racine de `www/` par `npm run build`).
