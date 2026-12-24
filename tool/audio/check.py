#!/usr/bin/env python3
"""Measures the files in assets/audio/ as a phone would decode them, and fails
if one breaks the rules of docs/design/09-sound.md §3.

    python3 tool/audio/check.py                    # the table
    python3 tool/audio/check.py --pictures DIR     # and a spectrogram per file

Loudness and peaks come from ffmpeg's ebur128, not from synth.py's own meter.
"""

import re
import subprocess
import sys
from pathlib import Path

import numpy as np

from synth import EFFECT_LUFS, EFFECTS, LOOP_LUFS, LOOPS, OUT, SR, average, finish, loudest

# A sound this short can't fill the 400 ms the meter looks at.
TOO_SHORT = {'ui_tap'}
MAX_BYTES = 1_500_000


def ffmpeg(*args):
    return subprocess.run(['ffmpeg', '-hide_banner', '-nostats', *args], capture_output=True, check=True)


def db(x):
    return 20 * np.log10(max(x, 1e-6))


def measure(path, loop, source):
    raw = ffmpeg('-v', 'error', '-i', str(path), '-f', 'f32le', '-ac', '1', '-').stdout
    x = np.frombuffer(raw, '<f4').astype(float)
    info = ffmpeg('-i', str(path), '-f', 'null', '-').stderr.decode()
    assert re.search(rf'{SR} Hz, (mono|1 channels)', info), f'{path.name}: not mono {SR} Hz'
    log = ffmpeg('-i', str(path), '-af', 'adelay=500,apad=pad_dur=1,ebur128=peak=true', '-f', 'null', '-').stderr.decode()
    integrated = float(re.findall(r'I:\s+(-?[\d.]+) LUFS', log)[-1])
    momentary = max(float(m) for m in re.findall(r'M:\s*(-?[\d.]+)', log))
    peak = float(re.findall(r'Peak:\s+(-?[\d.]+) dBFS', log)[-1])
    power = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    loud = np.abs(x) > 0.1 * np.max(np.abs(x))
    quarter = SR // 4
    n = min(len(x), len(source))
    error = np.sqrt(np.sum((x[:n] - source[:n]) ** 2) / np.sum(source ** 2))
    return dict(
        seconds=len(x) / SR, kb=path.stat().st_size / 1000, lufs=integrated if loop else momentary, peak=peak,
        centroid=np.sum(f * power) / np.sum(power), phone=100 * np.sum(power[(f >= 200) & (f <= 5000)]) / np.sum(power),
        dc=db(abs(np.mean(x))), onset=1000 * np.argmax(loud) / SR,
        first=db(abs(x[0])), last=db(abs(x[-1])), codec=db(error),
        seam=db(np.sqrt(np.mean(np.concatenate([x[-quarter:], x[:quarter]]) ** 2))))


def main():
    wrong = []
    print('| File | s | kB | LUFS | True peak | Centroid Hz | 200-5000 Hz | DC | Onset ms | First / last sample dBFS | Codec error dB |')
    print('|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|')
    for table, target in ((EFFECTS, EFFECT_LUFS), (LOOPS, LOOP_LUFS)):
        loop = table is LOOPS
        for name, sound, kbps in table:
            path = OUT / (name + ('.wav' if kbps is None else '.m4a'))
            m = measure(path, loop, finish(sound(), target, average if loop else loudest))
            print(f"| `{path.name}` | {m['seconds']:.2f} | {m['kb']:.0f} | {m['lufs']:.1f} | {m['peak']:.1f} | "
                  f"{m['centroid']:.0f} | {m['phone']:.0f}% | {m['dc']:.0f} | {m['onset']:.0f} | {m['first']:.0f} / {m['last']:.0f} | {m['codec']:.0f} |")
            rules = {
                'loudness': name in TOO_SHORT or abs(m['lufs'] - target) <= 1,
                'peak': m['peak'] <= -1,
                'DC': m['dc'] <= -60,
                'click at an end': max(m['first'], m['last']) <= -50,
                'codec': m['codec'] <= -30,
                'phone range': m['phone'] >= 95,
                'loop seam': not loop or m['seam'] <= -50,
            }
            if loop:
                print(f"  seam of {name}: {m['seam']:.0f} dBFS over the last and first 250 ms", file=sys.stderr)
            wrong += [f'{path.name}: {rule}' for rule, ok in rules.items() if not ok]
            if '--pictures' in sys.argv:
                out = Path(sys.argv[sys.argv.index('--pictures') + 1])
                out.mkdir(parents=True, exist_ok=True)
                ffmpeg('-y', '-v', 'error', '-i', str(path), '-lavfi',
                       f'aresample=16000,showspectrumpic=s=560x300:legend=1:scale=log:fscale=lin:drange=80,drawtext=text={name}:x=8:y=8:fontcolor=white',
                       str(out / f'{name}.png'))
    known = {n + ('.wav' if k is None else '.m4a') for n, _, k in EFFECTS + LOOPS}
    wrong += [f'{p.name}: not made by synth.py' for p in OUT.iterdir() if p.name not in known]
    total = sum(p.stat().st_size for p in OUT.iterdir())
    print(f'\nTotal {total / 1000:.0f} kB in {len(known)} files.')
    if total > MAX_BYTES:
        wrong.append('folder too big')
    print('All rules hold.' if not wrong else 'BROKEN\n' + '\n'.join(wrong))
    sys.exit(bool(wrong))


if __name__ == '__main__':
    main()
