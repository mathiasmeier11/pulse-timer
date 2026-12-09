# Abonnement Pulse Timer : la marche à suivre dans App Store Connect

**État de l'app : tout est prêt côté code.**
- L'écran d'abonnement (`screens/fr-06-abonnement.png`) affiche le prix, l'essai, le renouvellement automatique, Restaurer les achats, les Conditions et la Confidentialité.
- La section Réglages › Abonnement et le rappel 2 jours avant la fin de l'essai sont faits.
- L'achat a été testé avec le fichier `Pulse.storekit`, qui simule l'achat sans argent réel.
- Il ne reste que la partie Apple ci-dessous, à faire dans l'ordre.

## 0. Ordre rapide, avec les liens
1. Contrat, banque, impôts : https://appstoreconnect.apple.com/business
2. Small Business Program : https://developer.apple.com/app-store/small-business-program/
3. Fiche de l'app, si elle n'existe pas encore : https://appstoreconnect.apple.com/apps › **+** › Nouvelle app.
   - Plateforme iOS, nom « Pulse Timer », langue principale Anglais.
   - Identifiant de lot `ch.mathiasmeier.pulse`, SKU `pulse-timer`.
4. Abonnement et essai : dans l'app › Monétisation › Abonnements (sections 3 et 4 ci-dessous). Aide Apple :
   - https://developer.apple.com/help/app-store-connect/manage-subscriptions/offer-auto-renewable-subscriptions
   - https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-introductory-offers-for-auto-renewable-subscriptions
5. Compte de test : https://appstoreconnect.apple.com/access/users/sandbox
6. Envoyer le build depuis Xcode : Product › Archive › Distribute App › App Store Connect.
7. Remplir la version 1.0.0 (textes dans `metadata.md`, captures dans `screens/`), lier l'abonnement, puis Soumettre pour vérification.

## Captures d'écran (dossier `appstore/screens/`, 1320 × 2868 = iPhone 6,9 po)
Apple n'exige que la taille 6,9 po ; il réduit lui-même pour les autres iPhone. Specs : https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications
- **Fiche App Store**, de 3 à 10 captures par langue. Ordre conseillé :
  1. `01-accueil`
  2. `02-effort`
  3. `03-repos`
  4. `04-reglages`
  5. `05-themes`
- Les fichiers `fr-*` vont dans la fiche française, les `en-*` dans l'anglaise. Pour l'espagnol, l'italien et l'allemand, Apple reprend celles de la langue principale si tu n'en mets pas.
- **Vérification de l'abonnement** : une seule capture, `fr-06-abonnement.png` ou `en-06-abonnement.png`.

## 1. Contrats, banque et impôts (une seule fois)
App Store Connect › **Business** (ou « Accords, taxes et informations bancaires ») :
1. Accepte le **Paid Apps Agreement** (contrat pour les apps payantes).
2. Ajoute ton **compte bancaire** : IBAN suisse en CHF. Apple verse chaque mois ce que tu as gagné, une fois le seuil minimal de paiement atteint.
3. Remplis les **formulaires fiscaux** : pour un particulier en Suisse, le formulaire américain W-8BEN (Apple te guide). La TVA suisse sur les ventes est collectée et reversée par Apple.

## 2. Small Business Program (commission 15 % au lieu de 30 %)
Inscris-toi sur https://developer.apple.com/app-store/small-business-program/ . C'est gratuit et valable tant que tu gagnes moins de 1 million de dollars par an.
Estimation pour toi par abonné et par an : CHF 2.00 TTC, soit environ CHF 1.85 hors TVA (8,1 %). Après la commission de 15 %, il te reste environ **CHF 1.57**.

## 3. Créer l'abonnement
App › **Monétisation › Abonnements** :
1. **Groupe d'abonnements** : nom « Pulse Timer ». Ajoute un nom d'affichage du groupe dans les 5 langues (« Pulse Timer » partout).
2. **Créer un abonnement** dans ce groupe :
   - Nom de référence : `Pulse Timer yearly`
   - **ID de produit : `ch.mathiasmeier.pulse.yearly`** (exactement celui-ci : l'app le cherche)
   - Durée : **1 an**
3. **Prix** : choisis la Suisse comme pays de référence et le palier **CHF 2.00**. Si ce palier n'existe pas, prends le plus proche. Apple calcule les autres pays automatiquement.
4. **Localisations** (nom affiché et description) :

| Langue | Nom affiché | Description |
|---|---|---|
| Anglais | Pulse Timer – 1 year | Full access to Pulse Timer for one year. |
| Français | Pulse Timer – 1 an | Accès complet à Pulse Timer pendant un an. |
| Espagnol | Pulse Timer – 1 año | Acceso completo a Pulse Timer durante un año. |
| Italien | Pulse Timer – 1 anno | Accesso completo a Pulse Timer per un anno. |
| Allemand | Pulse Timer – 1 Jahr | Voller Zugang zu Pulse Timer für ein Jahr. |

5. **Informations pour la vérification** : une capture de l'écran d'abonnement de l'app, et cette note :
   > The app is fully usable during the 1-month free trial (introductory offer). After the trial, starting a workout requires the yearly subscription. The paywall shows from the Start button and in Settings › Subscription, with Restore Purchases, Terms of Use and Privacy Policy links.

## 4. L'essai gratuit d'un mois
Sur la page de l'abonnement › **Prix de l'abonnement › Offres de lancement › Créer** :
- Pays : tous
- Début : maintenant, sans date de fin
- Type : **Gratuit**, durée **1 mois**

Apple n'accorde l'essai qu'une fois par compte Apple. L'app le sait et affiche alors « S'abonner » au lieu de « Commencer mon mois gratuit ».

## 5. Lier l'abonnement à la version 1.0.0
Le premier abonnement doit partir **avec une version de l'app** : sur la page de la version 1.0.0, section **Achats intégrés et abonnements**, ajoute `Pulse Timer yearly`, puis soumets les deux ensemble.

## 6. Fiche App Store
Apple exige des liens vers les conditions d'utilisation et la confidentialité :
- **URL de la politique de confidentialité** : https://mathiasmeier11.github.io/pulse-timer/privacy.html
- **Conditions d'utilisation** : l'app utilise le contrat standard d'Apple (EULA). Ajoute à la fin de la description :
  `Conditions d'utilisation : https://www.apple.com/legal/internet-services/itunes/dev/stdeula/`
- Mentionne l'abonnement dans la description, par exemple : « 1 mois gratuit, puis CHF 2.00 par an. Annulable à tout moment. »

## 7. Tester avant d'envoyer
- **Dans Xcode** : Product › Scheme › Edit Scheme › Run › Options › *StoreKit Configuration* = `Pulse.storekit` (déjà réglé dans le schéma partagé). Appuie sur Run : l'achat est simulé, sans argent réel. Debug › StoreKit › *Manage Transactions* permet d'effacer l'achat pour recommencer.
- **Sur TestFlight** : crée un compte de test dans App Store Connect › Utilisateurs et accès › **Sandbox**. Dans le bac à sable, un an d'abonnement dure une heure et un mois d'essai 5 minutes.

## À savoir
- **Changer le prix plus tard** : tu peux baisser quand tu veux. Pour une hausse, Apple prévient les abonnés existants, ou leur demande leur accord au-delà d'un certain seuil.
- **Règle 3.1.2 d'Apple** : un abonnement doit apporter une « valeur continue ». Les minuteurs d'entraînement par abonnement sont courants, mais un vérificateur peut le contester. Si c'est le cas, l'alternative est un achat unique avec un essai gratuit, et l'app s'adapte facilement.
- **Version web (GitHub Pages)** : elle reste gratuite et complète. Si tu veux que seul l'App Store compte, on pourra la limiter ou la retirer, tout en gardant les pages confidentialité et assistance.
