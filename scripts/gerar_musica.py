"""Compõe a trilha do jogo em godot_project/assets/audio/ (WAV mono, 22 kHz, em laço sem emenda).

Uso: python3 scripts/gerar_musica.py [valen sylvara frostspire crypt ignis tower hiberna]
Cada tema é uma sequência de acordes com melodia; as notas que passam do fim continuam no começo.
"""
import math, random, struct, sys, wave
from functools import lru_cache
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "audio"
random.seed(11)


@lru_cache(maxsize=None)
def note(kind, midi, seconds):
    """Uma nota pronta: "corda", "sino", "coro", "baixo", "metal" ou "tambor"."""
    freq = 440.0 * 2 ** ((midi - 69) / 12)
    step = 2 * math.pi * freq / RATE
    sin, exp = math.sin, math.exp
    tail = {"corda": 1.2, "sino": 1.6, "coro": 0.9, "baixo": 0.3, "metal": 0.15, "tambor": 0.3}[kind]
    total = int((seconds + tail) * RATE)
    if kind == "corda":  # harpa dedilhada
        return [(sin(i * step) + 0.5 * sin(2 * i * step) * exp(-i / RATE * 3) + 0.25 * sin(3 * i * step) * exp(-i / RATE * 6))
                * exp(-i / RATE * 2.6) * min(1, i / 60) for i in range(total)]
    if kind == "sino":
        return [(sin(i * step) + 0.4 * sin(2.76 * i * step) * exp(-i / RATE * 5)) * exp(-i / RATE * 2.0) * min(1, i / 40) for i in range(total)]
    if kind == "tambor":
        return [sin(2 * math.pi * (freq * i / RATE + 1.6 * (1 - exp(-i / RATE * 30)))) * exp(-i / RATE * 9)
                + random.uniform(-0.25, 0.25) * exp(-i / RATE * 45) for i in range(total)]
    hold, attack = seconds * RATE, {"coro": 0.45, "baixo": 0.02, "metal": 0.04}[kind] * RATE
    release = tail * RATE
    out = []
    for i in range(total):
        env = min(1, i / attack) * (1 if i < hold else max(0, 1 - (i - hold) / release))
        a = i * step
        if kind == "coro":  # vozes levemente desafinadas
            value = sin(a) + 0.8 * sin(a * 1.004) + 0.35 * sin(2 * a) + 0.2 * sin(3.01 * a)
        elif kind == "baixo":
            value = sin(a) + 0.45 * sin(2 * a) + 0.15 * sin(3 * a)
        else:
            value = sum(sin(k * a) / k for k in range(1, 7))
        out.append(value * env)
    return out


def compose(name, bpm, beats, events, gain=0.8):
    """events: (tempo em batidas, instrumento, nota MIDI, duração em batidas, volume)."""
    beat = 60.0 / bpm
    size = round(beats * beat * RATE)
    mix = [0.0] * size
    for at, kind, midi, length, volume in events:
        start = int(at * beat * RATE)
        for i, value in enumerate(note(kind, midi, round(length * beat, 3))):
            mix[(start + i) % size] += value * volume
    # Um eco curto, também em círculo, dá o espaço do lugar.
    for delay, amount in ((0.19, 0.28), (0.31, 0.18), (0.47, 0.12)):
        shift = int(delay * RATE)
        mix = [mix[i] + amount * mix[i - shift] for i in range(size)]
    peak = max(abs(v) for v in mix)
    data = struct.pack(f"<{size}h", *(int(math.tanh(v / peak * 1.4) / math.tanh(1.4) * gain * 32000) for v in mix))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(data)
    print(f"{name}: {size / RATE:.1f} s")


def valen():
    """Praça ensolarada: harpa em ré maior, melodia de sinos."""
    chords = [(50, 54, 57), (45, 52, 57), (47, 54, 59), (43, 50, 59), (50, 54, 57), (45, 52, 61), (43, 50, 59), (45, 52, 57)]
    melody = [(0, 78), (1.5, 76), (2, 74), (4, 73), (5.5, 74), (6, 76), (8, 74), (9.5, 71), (10, 74), (12, 71),
              (16, 74), (17.5, 78), (18, 81), (20, 79), (21, 78), (22, 76), (24, 78), (25.5, 76), (26, 74), (28, 76), (30, 73)]
    events = []
    for bar in range(16):
        chord = chords[bar % 8]
        for k, index in enumerate((0, 1, 2, 1, 2, 1, 2, 1)):
            events.append((bar * 4 + k / 2, "corda", chord[index] + (12 if k in (2, 4, 6) else 0), 0.5, 0.5))
        for pitch in chord:
            events.append((bar * 4, "coro", pitch + 12, 4, 0.09))
    for at, pitch in melody:
        events.append((at, "sino", pitch, 1, 0.42))
        events.append((at + 32, "corda" if at < 16 else "sino", pitch, 1, 0.5))
    compose("music_valen", 92, 64, events, 0.7)


def sylvara():
    """Bosque de Sylvara: harpa lenta em lá dórico, coro suave e sinos como gotas de seiva."""
    chords = [(45, 52, 60), (43, 50, 59), (38, 54, 57), (40, 52, 59), (45, 52, 60), (41, 53, 57), (43, 50, 59), (40, 52, 56)]
    melody = [(1, 76), (3, 72), (4, 74), (6.5, 71), (9, 69), (11, 78), (12, 76), (15, 71), (17, 76), (18.5, 79), (20, 81), (23, 77),
              (25, 74), (26.5, 71), (28, 76), (30, 68)]
    events = []
    for bar in range(16):
        chord = chords[bar % 8]
        for k, index in ((0, 0), (1, 1), (1.5, 2), (2.5, 1), (3, 2)):
            events.append((bar * 4 + k, "corda", chord[index] + (12 if k in (1.5, 3) else 0), 1, 0.42))
        for pitch in chord:
            events.append((bar * 4, "coro", pitch + 12, 4, 0.14))
        events.append((bar * 4, "tambor", 33, 1, 0.3 if bar % 2 == 0 else 0.12))
    for at, pitch in melody:
        events.append((at, "sino", pitch, 1, 0.34))
        events.append((at + 32, "sino", pitch + (12 if at > 16 else 0), 1, 0.2))
        events.append((at + 32.5, "corda", pitch, 1, 0.3))
    compose("music_sylvara", 72, 64, events, 0.7)


def frostspire():
    """Cidadela de Gelo Eterno: sinos espaçados, coro grave e tambor de marcha distante, em ré menor."""
    chords = [(38, 50, 57), (46, 53, 58), (41, 53, 60), (45, 52, 61), (38, 50, 57), (43, 50, 58), (46, 53, 62), (45, 52, 61)]
    melody = [(0, 81), (2, 77), (3, 76), (4, 74), (7, 77), (8, 81), (10, 84), (12, 82), (15, 76), (16, 77), (18, 74), (20, 79), (22, 77),
              (24, 74), (26, 70), (28, 73), (30, 76)]
    events = []
    for bar in range(16):
        chord = chords[bar % 8]
        for pitch in chord:
            events.append((bar * 4, "coro", pitch + 12, 4, 0.17))
        events.append((bar * 4, "coro", chord[0], 4, 0.12))
        for k, index in ((0, 0), (1.5, 1), (3, 2)):
            events.append((bar * 4 + k, "corda", chord[index] + 12, 1, 0.26))
        for k, volume in ((0, 0.4), (2, 0.2), (2.5, 0.16), (3, 0.24)):
            events.append((bar * 4 + k, "tambor", 33, 0.6, volume if bar % 8 > 1 else volume * 0.5))
    for at, pitch in melody:
        events.append((at, "sino", pitch, 1, 0.36))
        events.append((at + 32, "sino", pitch, 1, 0.24))
        events.append((at + 32, "metal", pitch - 24, 1.6, 0.12))
    compose("music_frostspire", 66, 64, events, 0.7)


def crypt():
    """Cripta: coro grave em ré menor, gotas de sino e batida distante."""
    chords = [(38, 45, 53), (38, 46, 53), (36, 43, 52), (37, 45, 52)]
    drops = [(3, 77), (6.5, 74), (13, 69), (19, 81), (21.5, 77), (27, 73), (30.5, 76), (37, 77), (43, 74), (46, 69), (52, 65), (58, 73), (61, 76)]
    events = []
    for bar in range(8):
        for pitch in chords[bar % 4]:
            events.append((bar * 8, "coro", pitch + 12, 8, 0.3))
        events.append((bar * 8, "baixo", chords[bar % 4][0], 7, 0.35))
        events.append((bar * 8, "tambor", 33, 1, 0.8))
        events.append((bar * 8 + 1, "tambor", 31, 1, 0.45))
    for at, pitch in drops:
        events.append((at, "sino", pitch, 1, 0.24))
    compose("music_crypt", 76, 64, events, 0.7)


def ignis():
    """Luta com Ignis: baixo insistente, tambores e metais em mi menor."""
    roots = [40, 40, 36, 38, 40, 43, 41, 39]
    theme = [(0, 64, 1.5), (1.5, 67, 0.5), (2, 71, 2), (4, 70, 1), (5, 67, 1), (6, 64, 2), (8, 60, 1.5), (9.5, 64, 0.5), (10, 67, 2), (12, 66, 2), (14, 62, 2),
             (16, 64, 1), (17, 67, 1), (18, 71, 1), (19, 76, 1), (20, 74, 2), (22, 71, 2), (24, 72, 1.5), (25.5, 71, 0.5), (26, 69, 2), (28, 66, 2), (30, 63, 2)]
    events = []
    for bar in range(16):
        root = roots[bar % 8]
        for k in range(8):
            events.append((bar * 4 + k / 2, "baixo", root + (12 if k in (3, 6) else 0), 0.35, 0.55))
        for at, volume in ((0, 1.0), (1.5, 0.6), (2, 0.9), (3, 0.55), (3.5, 0.7)):
            events.append((bar * 4 + at, "tambor", 36 if at in (0, 2) else 41, 0.5, volume))
        for pitch in (root + 24, root + 31):
            events.append((bar * 4, "coro", pitch, 4, 0.14))
    for at, pitch, length in theme:
        events.append((at, "metal", pitch - 12, length * 0.9, 0.26))
        events.append((at + 32, "metal", pitch, length * 0.9, 0.24))
        events.append((at + 32, "metal", pitch - 12, length * 0.9, 0.18))
    compose("music_ignis", 138, 64, events, 0.8)


def tower():
    """Torre Perdida: tique-taque de relógio, sinos em cânone e coro gelado, em dó sustenido menor."""
    chords = [(37, 44, 52), (33, 45, 52), (40, 47, 56), (42, 45, 54), (37, 44, 52), (38, 45, 54), (33, 40, 49), (32, 44, 51)]
    melody = [(0, 80), (3, 76), (4, 75), (7, 73), (8, 76), (11, 80), (12, 83), (15, 81), (16, 80), (19, 73), (20, 74), (23, 78), (24, 76), (27, 73), (28, 72), (30, 75)]
    events = []
    for bar in range(16):
        chord = chords[bar % 8]
        for pitch in chord:
            events.append((bar * 4, "coro", pitch + 12, 4, 0.16))
        # O relógio: tique agudo, taque grave.
        for k in range(8):
            events.append((bar * 4 + k / 2, "corda", 88 if k % 2 == 0 else 83, 0.1, 0.1 if k % 4 else 0.16))
        events.append((bar * 4, "baixo", chord[0], 3.4, 0.24))
        events.append((bar * 4, "tambor", 31, 1, 0.42 if bar % 2 == 0 else 0.2))
    for at, pitch in melody:
        events.append((at, "sino", pitch, 1, 0.34))
        events.append((at + 1.5, "sino", pitch - 12, 1, 0.14))
        events.append((at + 32, "sino", pitch, 1, 0.26))
        events.append((at + 33, "corda", pitch - 12, 1, 0.24))
    compose("music_tower", 70, 64, events, 0.7)


def hiberna():
    """Luta com Hiberna: compasso de relógio acelerado, sinos cortantes e metais em dó sustenido menor."""
    roots = [37, 37, 33, 35, 37, 40, 38, 32]
    theme = [(0, 73, 1), (1, 76, 1), (2, 80, 2), (4, 81, 1), (5, 80, 1), (6, 76, 2), (8, 73, 1), (9, 76, 1), (10, 81, 2), (12, 83, 1.5), (13.5, 81, 0.5), (14, 78, 2),
             (16, 85, 1), (17, 83, 1), (18, 80, 2), (20, 76, 1), (21, 80, 1), (22, 83, 2), (24, 81, 1), (25, 78, 1), (26, 74, 2), (28, 75, 2), (30, 72, 2)]
    events = []
    for bar in range(16):
        root = roots[bar % 8]
        for k in range(8):
            events.append((bar * 4 + k / 2, "baixo", root + (12 if k in (2, 5, 7) else 0), 0.3, 0.52))
            events.append((bar * 4 + k / 2, "corda", 85 if k % 2 == 0 else 80, 0.1, 0.13))
        for at, volume in ((0, 1.0), (1, 0.45), (2, 0.85), (2.5, 0.5), (3, 0.6), (3.5, 0.75)):
            events.append((bar * 4 + at, "tambor", 36 if at in (0, 2) else 43, 0.5, volume))
        for pitch in (root + 24, root + 27, root + 31):
            events.append((bar * 4, "coro", pitch, 4, 0.13))
    for at, pitch, length in theme:
        events.append((at, "sino", pitch, length, 0.3))
        events.append((at, "metal", pitch - 24, length * 0.9, 0.2))
        events.append((at + 32, "metal", pitch - 12, length * 0.9, 0.2))
        events.append((at + 32, "sino", pitch, length, 0.24))
    compose("music_hiberna", 144, 64, events, 0.8)


if __name__ == "__main__":
    themes = {"valen": valen, "sylvara": sylvara, "frostspire": frostspire, "crypt": crypt, "ignis": ignis, "tower": tower, "hiberna": hiberna}
    for name in sys.argv[1:] or themes:
        themes[name]()
