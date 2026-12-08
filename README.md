# Pulse – Tabata & interval timer

Timer d'intervalles installable sur iPhone (PWA) : Tabata, EMOM, AMRAP, For Time, Circuit.

## Installer sur l'iPhone
1. Ouvre l'URL GitHub Pages du repo dans **Safari**.
2. Touche **Partager** → **Sur l'écran d'accueil**.
3. Lance Pulse depuis l'icône : plein écran, fonctionne hors ligne.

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
