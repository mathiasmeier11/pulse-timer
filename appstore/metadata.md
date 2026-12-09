# Pulse Timer 1.0.0 – fiche App Store Connect (prête à copier)

Langue principale : **Français**. Limites de caractères Apple entre parenthèses.

| Champ | Valeur |
|---|---|
| Nom (30) | Pulse Timer *(le nom doit être unique sur l'App Store ; si refusé : « Pulse Timer – Tabata & HIIT »)* |
| Sous-titre (30) | Tabata, HIIT, EMOM, AMRAP |
| Bundle ID | ch.mathiasmeier.pulse |
| SKU | pulse-ios-001 |
| Catégorie principale | Santé et forme (Health & Fitness) |
| Catégorie secondaire | Sport *(optionnel)* |
| Prix | Gratuit |
| Âge | Répondre « Non / Aucun » à toutes les questions → classement le plus bas |
| Confidentialité (étiquettes) | « Aucune donnée collectée » (Data Not Collected) |
| URL politique de confidentialité | https://mathiasmeier11.github.io/pulse-timer/privacy.html *(une fois GitHub Pages actif)* |
| URL d'assistance | https://mathiasmeier11.github.io/pulse-timer/support.html |
| Copyright | 2026 *[ton nom légal]* |
| Chiffrement (export) | Déjà déclaré dans l'app : `ITSAppUsesNonExemptEncryption = NO` |
| Appareils | iPhone uniquement |

## Mots-clés (100, séparés par des virgules, sans espaces)
```
tabata,minuteur,chrono,hiit,emom,amrap,crossfit,fractionné,circuit,entraînement,sport,fitness,timer
```

## Texte promotionnel (170)
Ton coach d'intervalles : voix de coach, sons de cloche et vibrations à chaque phase. Écran toujours allumé, alertes même téléphone verrouillé.

## Description (4000)
Pulse Timer est un minuteur d'entraînement simple et lisible de loin, pensé pour le Tabata, le HIIT et le cross-training.

5 MODES
• Tabata / intervalles : travail, repos, rounds et blocs
• EMOM : chaque minute, une nouvelle série
• AMRAP : un maximum de rounds, en notant chaque round d'une touche
• For Time : chrono avec time cap
• Circuit : tes propres exercices nommés, dans l'ordre que tu veux

UN VRAI COACH
• App et coach vocal en 5 langues : français (Camille), anglais (5 voix), espagnol (Dora), italien (Nicola), allemand (Thorsten)
• Voix de motivation en option, dans la langue du coach
• 3 packs de sons : cloche de boxe, marimba ou bips rétro
• Volume de la voix, des sons et de la musique (volume général de l'iPhone) réglables, même en pleine séance ; Spotify ou YouTube Music continuent de jouer
• Retour haptique à chaque changement de phase
• Alertes sonores sur l'écran verrouillé si l'app passe en arrière-plan
• L'écran reste allumé pendant la séance

CONÇU POUR LA SALLE
• Chiffres géants, couleurs par phase (rouge = travail, vert = repos)
• Pause, retour et intervalle suivant d'une touche
• Presets intégrés (dont Calisthénique : muscle up, dips, pull up, push up) et presets personnels
• Récap de fin : durée, temps de travail, rounds et temps intermédiaires

RESPECT DE TA VIE PRIVÉE
Aucun compte, aucune pub, aucun suivi. Tout reste sur ton iPhone, même hors ligne.

## Nouveautés de cette version
Première version.

## Notes pour l'équipe App Review (en anglais)
```
Pulse Timer is an interval training timer (Tabata, EMOM, AMRAP, For Time, custom circuits). No login is required.
Native iOS features used:
- Haptic feedback (Taptic Engine) on every phase change and round tap.
- Screen kept awake during a workout (idle timer disabled).
- Background audio (UIBackgroundModes: audio): during a running workout, the audible countdown beeps and coach voice cues keep playing when the user switches to another app (e.g. their music app) or locks the phone. Audio mixes with other apps and only ducks them briefly during cues. Background audio stops when the workout ends. To test: tap START, then lock the phone or open another app.
- Local notifications for every upcoming phase change (visual banners while background audio plays the cues).
- Yearly auto-renewable subscription with a 1-month free trial (StoreKit 2); Settings › Subscription has Restore Purchases.
- Bundled recorded coach voice clips and sound packs played offline; no speech synthesis or network access.
All data stays on device; the app works fully offline.
```

## Captures d'écran (iPhone 6,9 po, 1320 × 2868)
`01-accueil.png`, `02-travail.png`, `03-repos.png`, `04-termine.png`, `05-circuit.png` – générées depuis l'app ; à remplacer idéalement par des captures faites sur ton iPhone (bouton latéral + volume haut).
