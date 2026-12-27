// Builds the watch app's String Catalogs from the web app's translations (index.html TX) plus the watch-only strings.
// Run: node scripts/watch-strings.mjs   (writes ios/App/PulseWatch/Localizable.xcstrings and InfoPlist.xcstrings)
import {readFileSync, writeFileSync} from 'node:fs';
const LANGS = ['en', 'fr', 'es', 'it', 'de'];
const h = readFileSync(new URL('../index.html', import.meta.url), 'utf8').split('\n');
const a = h.findIndex(l => l.startsWith('const TX={')), b = h.findIndex((l, i) => i > a && l.startsWith('const tr='));
const TX = eval('(' + h.slice(a, b).join('\n').replace(/^const TX=/, '').replace(/;\s*$/, '') + ')');
const FROM_WEB = ['mTabata', 'mEmom', 'mAmrap', 'mFortime', 'mCustom', 'pPrep', 'pWork', 'pRest', 'pBlock', 'pCool', 'pInterval',
  'pRoundRest', 'bTab4', 'bBox', 'bNoLim', 'bFull', 'bCali', 'bFlex', 'xBurpees', 'xJump', 'xClimb', 'xMuscle', 'xDips', 'xPull', 'xPush',
  'xRest', 'xHamLieL', 'xHamLieR', 'xFold', 'xHamStL', 'xHamStR', 'xGoodM',
  'fWork', 'fRest', 'fRounds', 'fCycles', 'fCycleRest', 'fPrep', 'fCool', 'fEvery', 'fDur', 'fCap', 'fSets', 'fSetRest',
  'doneH', 'yourTime', 'capHit', 'roundN', 'round1', 'totalT', 'workT', 'roundsN', 'exN', 'roundsLog', 'split', 'iRound', 'iBlock',
  'iTour', 'iEx', 'iFast', 'iMax', 'iPrep', 'iBlockDone', 'left', 'myPreset', 'stopQ', 'stopBtn', 'cont', 'subTabata', 'subBlocks',
  'subEmom', 'subAmrap', 'subCap', 'subNoCap', 'subCustom', 'exercises', 'ok', 'finBtn', 'pwTitle', 'pwTitleNo', 'pwBtnTrial',
  'pwBtnSub', 'pwFine', 'pwFineNo', 'restore', 'later', 'restoreNone', 'pwErr', 'pwPending', 'stNoneTrial', 'stNoneS', 'pwB1', 'pwB2',
  'pwB3', 'terms', 'privacy', 'less', 'more', 'pause'];
const WATCH = {
  wModes: ['Modes', 'Modes', 'Modos', 'Modalità', 'Modi'],
  wMyPresets: ['My presets', 'Mes presets', 'Mis plantillas', 'I miei preset', 'Meine Vorlagen'],
  wPresets: ['Presets', 'Presets', 'Plantillas', 'Preset', 'Vorlagen'],
  wStart: ['Start', 'Démarrer', 'Empezar', 'Avvia', 'Starten'],
  wSyncHint: ['Open Pulse Timer on your iPhone to bring your presets to the watch.', 'Ouvre Pulse Timer sur ton iPhone pour retrouver tes presets sur la montre.',
    'Abre Pulse Timer en tu iPhone para tener tus plantillas en el reloj.', 'Apri Pulse Timer sull’iPhone per avere i tuoi preset sull’orologio.',
    'Öffne Pulse Timer auf deinem iPhone, um deine Vorlagen auf die Watch zu holen.'],
  wEditOnPhone: ['Edit the exercises on your iPhone.', 'Modifie les exercices sur ton iPhone.', 'Edita los ejercicios en tu iPhone.',
    'Modifica gli esercizi sull’iPhone.', 'Die Übungen bearbeitest du auf dem iPhone.']
};
const INFOPLIST = {
  CFBundleDisplayName: ['Pulse Timer', 'Pulse Timer', 'Pulse Timer', 'Pulse Timer', 'Pulse Timer'],
  NSHealthShareUsageDescription: ['Pulse Timer shows your heart rate and calories during a workout.',
    'Pulse Timer affiche ta fréquence cardiaque et tes calories pendant la séance.',
    'Pulse Timer muestra tu frecuencia cardiaca y tus calorías durante el entrenamiento.',
    'Pulse Timer mostra la frequenza cardiaca e le calorie durante l’allenamento.',
    'Pulse Timer zeigt während des Trainings deine Herzfrequenz und Kalorien an.'],
  NSHealthUpdateUsageDescription: ['Pulse Timer saves your workouts to Health.', 'Pulse Timer enregistre tes séances dans Santé.',
    'Pulse Timer guarda tus entrenamientos en Salud.', 'Pulse Timer salva i tuoi allenamenti in Salute.',
    'Pulse Timer sichert deine Trainings in Health.']
};
const unit = v => ({stringUnit: {state: 'translated', value: v}});
function catalog(table) {
  const strings = {};
  for (const [k, vals] of Object.entries(table).sort(([x], [y]) => x.localeCompare(y)))
    strings[k] = {extractionState: 'manual', localizations: Object.fromEntries(LANGS.map((l, i) => [l, unit(vals[i])]))};
  return JSON.stringify({sourceLanguage: 'en', strings, version: '1.0'}, null, 2) + '\n';
}
const table = {};
for (const k of FROM_WEB) {
  const vals = LANGS.map(l => TX[l][k] ?? TX.en[k]);
  if (vals.some(v => v == null)) throw new Error('missing ' + k);
  table[k] = vals;
}
Object.assign(table, WATCH);
writeFileSync(new URL('../ios/App/PulseWatch/Localizable.xcstrings', import.meta.url), catalog(table));
writeFileSync(new URL('../ios/App/PulseWatch/InfoPlist.xcstrings', import.meta.url), catalog(INFOPLIST));
console.log(Object.keys(table).length + ' strings, ' + Object.keys(INFOPLIST).length + ' Info.plist strings');
