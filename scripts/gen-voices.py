"""Generates the Spanish, Italian and German coach voices (sounds/<coach>/*.wav and the lock-screen
alert sounds sounds/n-<coach>-*.wav), offline.

  es  Dora      Kokoro-82M voice ef_dora       (Apache 2.0)
  it  Nicola    Kokoro-82M voice im_nicola     (Apache 2.0)
  de  Thorsten  Piper de_DE-thorsten-medium    (dataset CC0, base model rdh CC0)

Setup (models are not in the repo):
  uv venv -p 3.12 venv && uv pip install -p venv/bin/python kokoro-onnx soundfile piper-tts
  kokoro-v1.0.onnx + voices-v1.0.bin: github.com/thewh1teagle/kokoro-onnx/releases (model-files-v1.0)
  de_DE-thorsten-medium.onnx(.json): huggingface.co/rhasspy/piper-voices
Run:  TTS_DIR=<folder with the models> venv/bin/python scripts/gen-voices.py [coach ...]
Clips match the existing ones: 24 kHz mono 16-bit, silence trimmed, 70 ms lead-in, 80 ms tail, peak 0.95.
"""
import os, sys, wave
import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), '..', 'sounds')
TTS = os.environ.get('TTS_DIR', '.')
SR = 24000

LINES = {
 'es': {
  'three': 'Tres', 'two': 'Dos', 'one': 'Uno', 'go': '¡Ya!', 'letsgo': '¡Vamos!',
  'break': '¡Descanso!', 'keepgoing': '¡Continúa!', 'half': '¡Mitad! ¡Sigue así!',
  'lastround': '¡Última ronda!', 'ready': 'Prepárate', 'blockrest': 'Descanso entre bloques',
  'cool': 'Vuelta a la calma', 'oneminute': 'Queda un minuto', 'tensec': 'Diez segundos',
  'next': '¡Siguiente!', 'nextup': 'Siguiente ejercicio', 'done': '¡Entrenamiento terminado!',
  'time': '¡Tiempo!', 'push': '¡Dale, más fuerte!',
  'greatjob': '¡Muy bien!', 'keepitup': '¡Así se hace!', 'yougotthis': '¡Tú puedes!',
  'stay': '¡Aguanta!', 'dontstop': '¡No pares!', 'almost': '¡Ya casi está!',
  'nicework': '¡Buen trabajo!', 'breathe': 'Respira', 'finish': '¡Todo hasta el final!'},
 'it': {
  'three': 'Tre', 'two': 'Due', 'one': 'Uno', 'go': 'Via!', 'letsgo': 'Andiamo!',
  'break': 'Recupero!', 'keepgoing': 'Continua!', 'half': 'Sei a metà! Non mollare!',
  'lastround': 'Ultimo round!', 'ready': 'Preparati', 'blockrest': 'Recupero tra i blocchi',
  'cool': 'Defaticamento', 'oneminute': 'Manca un minuto', 'tensec': 'Dieci secondi',
  'next': 'Prossimo!', 'nextup': 'Prossimo esercizio', 'done': 'Allenamento completato!',
  'time': 'Tempo!', 'push': 'Spingi!',
  'greatjob': 'Grande!', 'keepitup': 'Continua così!', 'yougotthis': 'Ce la puoi fare!',
  'stay': 'Tieni duro!', 'dontstop': 'Non fermarti!', 'almost': 'Ci sei quasi!',
  'nicework': 'Ottimo lavoro!', 'breathe': 'Respira', 'finish': 'Dai tutto fino alla fine!'},
 'de': {
  'three': 'Drei', 'two': 'Zwei', 'one': 'Eins', 'go': 'Los!', 'letsgo': "Auf geht's!",
  'break': 'Pause!', 'keepgoing': 'Weitermachen!', 'half': 'Halbzeit! Dranbleiben!',
  'lastround': 'Letzte Runde!', 'ready': 'Mach dich bereit', 'blockrest': 'Pause zwischen den Blöcken',
  'cool': 'Jetzt locker abwärmen', 'oneminute': 'Noch eine Minute', 'tensec': 'Noch zehn Sekunden',
  'next': 'Weiter!', 'nextup': 'Nächste Übung', 'done': 'Training geschafft!',
  'time': 'Zeit!', 'push': 'Gib alles!',
  'greatjob': 'Super!', 'keepitup': 'Weiter so!', 'yougotthis': 'Du schaffst das!',
  'stay': 'Halt durch!', 'dontstop': 'Nicht aufhören!', 'almost': 'Fast geschafft!',
  'nicework': 'Gute Arbeit!', 'breathe': 'Tief durchatmen', 'finish': 'Volle Kraft bis zum Schluss!'},
}
COACHES = {'dora': ('es', 'kokoro', 'ef_dora', 'es'), 'nicola': ('it', 'kokoro', 'im_nicola', 'it'),
           'thorsten': ('de', 'piper', 'de_DE-thorsten-medium', None)}

_k = None
def kokoro(text, voice, lang):
    global _k
    from kokoro_onnx import Kokoro
    if _k is None: _k = Kokoro(os.path.join(TTS, 'kokoro-v1.0.onnx'), os.path.join(TTS, 'voices-v1.0.bin'))
    a, sr = _k.create(text, voice=voice, speed=1.05, lang=lang)
    assert sr == SR
    return np.asarray(a, dtype=np.float32)

_p = None
def piper(text, model):
    global _p
    from piper import PiperVoice, SynthesisConfig
    if _p is None: _p = PiperVoice.load(os.path.join(TTS, model + '.onnx'))
    a = np.concatenate([c.audio_float_array for c in _p.synthesize(text, syn_config=SynthesisConfig(length_scale=0.95))])
    sr = _p.config.sample_rate
    x = np.arange(0, len(a) * SR / sr) * sr / SR   # resample to 24 kHz (linear is fine for speech at this rate)
    return np.interp(x, np.arange(len(a)), a).astype(np.float32)

def finish(a):
    nz = np.nonzero(np.abs(a) > 0.01 * np.abs(a).max())[0]
    a = a[max(0, nz[0] - int(.01 * SR)):nz[-1] + int(.03 * SR)]
    a = a / np.abs(a).max() * 0.95
    return np.concatenate([np.zeros(int(.07 * SR)), a, np.zeros(int(.08 * SR))]).astype(np.float32)

def write(path, a):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(a, -1, 1) * 32767).astype('<i2').tobytes())

def at(parts):
    """mix clips placed at given times (s)"""
    n = max(int(t * SR) + len(a) for t, a in parts)
    out = np.zeros(n, dtype=np.float32)
    for t, a in parts: out[int(t * SR):int(t * SR) + len(a)] += a
    return out

for name in (sys.argv[1:] or COACHES):
    lang, engine, voice, klang = COACHES[name]
    clips = {}
    for key, text in LINES[lang].items():
        a = kokoro(text, voice, klang) if engine == 'kokoro' else piper(text, voice)
        clips[key] = finish(a)
        write(os.path.join(ROOT, name, key + '.wav'), clips[key])
    # lock-screen alerts, same layout as the other coaches: 3-2-1 one second apart, then the cue
    write(os.path.join(ROOT, f'n-{name}-cd.wav'), at([(0, clips['three']), (1, clips['two']), (2, clips['one']), (3, clips['go'])]))
    write(os.path.join(ROOT, f'n-{name}-last.wav'), at([(0, clips['three']), (1, clips['two']), (2, clips['one']), (3, clips['lastround'])]))
    write(os.path.join(ROOT, f'n-{name}-break.wav'), clips['break'])
    write(os.path.join(ROOT, f'n-{name}-done.wav'), clips['done'])
    print(name, 'ok')
