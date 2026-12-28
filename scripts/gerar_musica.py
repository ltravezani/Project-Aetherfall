"""Compõe a trilha do jogo em godot_project/assets/audio/ (WAV mono, 22 kHz, em laço sem emenda).

Uso: python3 scripts/gerar_musica.py [valen sylvara frostspire crypt ignis tower hiberna alaric tomorrow skirmish hands ringer meridian
     ysmerel semluz ithravel dusk naevra]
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
    """Uma nota pronta: "corda", "sino", "coro", "baixo", "metal", "tambor", "sombra" ou "pulso"."""
    freq = 440.0 * 2 ** ((midi - 69) / 12)
    step = 2 * math.pi * freq / RATE
    sin, exp = math.sin, math.exp
    tail = {"corda": 1.2, "sino": 1.6, "coro": 0.9, "baixo": 0.3, "metal": 0.15, "tambor": 0.3, "sombra": 1.4, "pulso": 0.25}[kind]
    total = int((seconds + tail) * RATE)
    if kind == "corda":  # harpa dedilhada
        return [(sin(i * step) + 0.5 * sin(2 * i * step) * exp(-i / RATE * 3) + 0.25 * sin(3 * i * step) * exp(-i / RATE * 6))
                * exp(-i / RATE * 2.6) * min(1, i / 60) for i in range(total)]
    if kind == "sino":
        return [(sin(i * step) + 0.4 * sin(2.76 * i * step) * exp(-i / RATE * 5)) * exp(-i / RATE * 2.0) * min(1, i / 40) for i in range(total)]
    if kind == "tambor":
        return [sin(2 * math.pi * (freq * i / RATE + 1.6 * (1 - exp(-i / RATE * 30)))) * exp(-i / RATE * 9)
                + random.uniform(-0.25, 0.25) * exp(-i / RATE * 45) for i in range(total)]
    if kind == "pulso":  # baixo elétrico que se fecha logo depois do ataque
        return [sum(sin(k * i * step) / k * exp(-i / RATE * (1.6 + k * 2.4)) for k in range(1, 9)) * min(1, i / 50) for i in range(total)]
    hold, attack = seconds * RATE, {"coro": 0.45, "baixo": 0.02, "metal": 0.04, "sombra": 1.1}[kind] * RATE
    release = tail * RATE
    out = []
    for i in range(total):
        env = min(1, i / attack) * (1 if i < hold else max(0, 1 - (i - hold) / release))
        a = i * step
        if kind == "coro":  # vozes levemente desafinadas
            value = sin(a) + 0.8 * sin(a * 1.004) + 0.35 * sin(2 * a) + 0.2 * sin(3.01 * a)
        elif kind == "sombra":  # colchão grave que respira: duas serras surdas, uma um pouco fora do tom
            open_ = 0.5 + 0.5 * sin(2 * math.pi * 0.17 * i / RATE)
            value = sum((sin(k * a) + sin(k * a * 1.006)) / k * (1 if k < 3 else open_ / (k - 1)) for k in range(1, 6)) * 0.6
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


def alaric():
    """Luta com Alarico: marcha de guerra em ré menor que se abre em maior no fim, como um degelo."""
    chords = [(38, 45, 53), (38, 46, 53), (43, 46, 50), (45, 49, 52), (38, 45, 53), (41, 45, 48), (46, 50, 53), (45, 49, 52),
              (38, 45, 53), (36, 43, 52), (46, 50, 53), (41, 45, 48), (43, 46, 50), (45, 49, 52), (46, 50, 53), (38, 45, 54)]
    theme = [(0, 74, 1.5), (1.5, 74, 0.5), (2, 77, 1), (3, 76, 1), (4, 74, 1.5), (5.5, 72, 0.5), (6, 70, 2), (8, 70, 1), (9, 74, 1), (10, 79, 2), (12, 76, 1.5), (13.5, 74, 0.5), (14, 73, 2),
             (16, 74, 1.5), (17.5, 76, 0.5), (18, 77, 1), (19, 81, 1), (20, 81, 1.5), (21.5, 79, 0.5), (22, 77, 2), (24, 82, 1), (25, 81, 1), (26, 77, 2), (28, 76, 2), (30, 81, 2)]
    events = []
    for bar in range(16):
        chord = chords[bar]
        root = chord[0]
        for k in range(8):
            events.append((bar * 4 + k / 2, "baixo", root + (12 if k in (3, 7) else 0), 0.32, 0.5))
        # Passo de marcha: dois golpes graves e um rufo antes do compasso seguinte.
        for at, volume in ((0, 1.0), (1, 0.5), (2, 0.9), (3, 0.5), (3.25, 0.4), (3.5, 0.6), (3.75, 0.7)):
            events.append((bar * 4 + at, "tambor", 34 if at in (0, 2) else 43, 0.4, volume))
        for pitch in chord:
            events.append((bar * 4, "coro", pitch + 12, 4, 0.15))
    for at, pitch, length in theme:
        events.append((at, "metal", pitch - 12, length * 0.92, 0.26))
        events.append((at + 32, "metal", pitch - 12, length * 0.92, 0.22))
        events.append((at + 32, "metal", pitch, length * 0.92, 0.18))
        events.append((at + 32, "sino", pitch, length, 0.24))
    compose("music_alaric", 132, 64, events, 0.8)


def tomorrow():
    """Ruínas do Amanhã: colchão grave em dó menor, um relógio cansado e o tema de Valen lembrado devagar, em menor."""
    chords = [(36, 43, 51), (32, 44, 51), (41, 44, 48), (31, 43, 50), (36, 43, 51), (34, 41, 50), (32, 39, 48), (35, 38, 43)]
    # As mesmas subidas da praça de Valen, um tom abaixo e em menor: é a mesma cidade, cem anos depois.
    memory = [(1, 75, 3), (5, 74, 1.5), (7, 72, 3), (13, 71, 2), (17, 72, 1.5), (19, 75, 1.5), (21, 79, 4), (27, 77, 1.5), (29, 74, 3)]
    events = []
    for bar in range(16):
        chord = chords[bar % 8]
        for pitch in chord:
            events.append((bar * 4, "sombra", pitch, 4, 0.2))
        events.append((bar * 4, "coro", chord[2] + 12, 4, 0.1))
        for k, volume in ((0, 0.4), (0.75, 0.16), (2.5, 0.24)):
            events.append((bar * 4 + k, "pulso", chord[0], 0.6, volume))
        # O relógio falha: a cada quatro compassos ele perde um tique.
        for k in range(4):
            if not (bar % 4 == 3 and k == 2):
                events.append((bar * 4 + k, "corda", 91 if k % 2 == 0 else 86, 0.1, 0.09))
        events.append((bar * 4, "tambor", 29, 1, 0.5 if bar % 2 == 0 else 0.22))
        if bar % 4 == 3:
            events.append((bar * 4 + 3, "tambor", 31, 0.6, 0.34))
    for at, pitch, length in memory:
        events.append((at, "sino", pitch, length, 0.26))
        events.append((at + 32, "sino", pitch - 12, length, 0.24))
        events.append((at + 32.5, "coro", pitch - 12, length, 0.12))
    events += [(30, "metal", 38, 3, 0.1), (62, "metal", 43, 1.8, 0.12)]
    compose("music_tomorrow", 60, 64, events, 0.7)


def skirmish():
    """Combate da resistência: pulso elétrico, tambores de guerra e um toque de alarme em dó menor."""
    roots = [36, 36, 39, 34, 36, 41, 44, 43]
    theme = [(0, 60, 1), (1.5, 63, 0.5), (2, 67, 1.5), (4, 65, 1), (5, 63, 1), (6, 62, 1.5), (8, 63, 1), (9.5, 67, 0.5), (10, 70, 1.5), (12, 68, 1), (13, 67, 1), (14, 65, 1.5),
             (16, 72, 1), (17.5, 70, 0.5), (18, 67, 1.5), (20, 68, 1), (21, 67, 1), (22, 65, 1.5), (24, 63, 1), (25, 65, 1), (26, 67, 1.5), (28, 62, 1), (29, 65, 1), (30, 71, 1.5)]
    events = []
    for bar in range(16):
        root = roots[bar % 8]
        for k in range(16):
            events.append((bar * 4 + k / 4, "pulso", root + (12 if k % 8 in (3, 6) else 0), 0.2, 0.42 if k % 4 == 0 else 0.26))
        for at, volume in ((0, 1.0), (0.75, 0.5), (1.5, 0.7), (2, 0.95), (2.75, 0.5), (3.25, 0.55), (3.5, 0.75)):
            events.append((bar * 4 + at, "tambor", 34 if at in (0, 2) else 42, 0.4, volume))
        for pitch in (root + 24, root + 31):
            events.append((bar * 4, "sombra", pitch, 4, 0.1))
        if bar % 4 == 0:
            events.append((bar * 4, "sino", 84, 1, 0.24))
            events.append((bar * 4 + 0.5, "sino", 79, 1, 0.2))
    for at, pitch, length in theme:
        events.append((at, "metal", pitch - 12, length * 0.9, 0.22))
        events.append((at + 32, "metal", pitch, length * 0.9, 0.2))
        events.append((at + 32, "metal", pitch - 12, length * 0.9, 0.18))
    compose("music_skirmish", 140, 64, events, 0.8)


def hands():
    """Luta com os Três Ponteiros: compasso de sete tempos, como um relógio que pula um segundo, em fá menor."""
    roots = [41, 41, 37, 39, 41, 44, 46, 40]
    theme = [(0, 72, 1.5), (2, 68, 0.5), (2.5, 65, 1), (3.5, 67, 1), (5, 68, 1.5), (7, 72, 1), (8.5, 75, 1), (10, 73, 1.5), (12, 72, 1.5),
             (14, 77, 1.5), (16, 75, 0.5), (16.5, 73, 1), (17.5, 72, 1), (19, 70, 1.5), (21, 68, 1), (22.5, 67, 1), (24, 64, 1.5), (26, 67, 1.5)]
    events = []
    for bar in range(16):
        root = roots[bar % 8]
        start = bar * 3.5
        for k in range(7):
            events.append((start + k / 2, "pulso", root + (12 if k in (2, 5) else 0), 0.3, 0.5))
            events.append((start + k / 2, "corda", 89 if k in (0, 2, 4) else 84, 0.1, 0.15))
        for at, volume in ((0, 1.0), (1, 0.75), (2, 0.85), (2.5, 0.5), (3, 0.6)):
            events.append((start + at, "tambor", 34 if at in (0, 2) else 43, 0.4, volume))
        for pitch in (root + 24, root + 27, root + 31):
            events.append((start, "coro", pitch, 3.5, 0.12))
    for at, pitch, length in theme:
        events.append((at, "metal", pitch - 12, length * 0.9, 0.24))
        events.append((at + 28, "metal", pitch - 12, length * 0.9, 0.2))
        events.append((at + 28, "sino", pitch, length, 0.24))
    compose("music_hands", 126, 56, events, 0.8)


def ringer():
    """Luta com o Sineiro: sinos enormes sobre um tambor de procissão, em si bemol menor."""
    roots = [34, 34, 30, 32, 34, 39, 37, 33]
    theme = [(0, 70, 2), (2, 73, 2), (4, 77, 3), (7, 75, 1), (8, 73, 2), (10, 70, 2), (12, 72, 4), (16, 77, 2), (18, 78, 1), (19, 77, 1), (20, 75, 2), (22, 73, 2), (24, 70, 2), (26, 69, 2), (28, 65, 4)]
    events = []
    for bar in range(16):
        root = roots[bar % 8]
        for k in range(8):
            events.append((bar * 4 + k / 2, "baixo", root + (12 if k in (3, 6, 7) else 0), 0.35, 0.5))
        for at, volume in ((0, 1.0), (0.5, 0.4), (1.5, 0.65), (2, 0.95), (3, 0.6), (3.33, 0.5), (3.66, 0.6)):
            events.append((bar * 4 + at, "tambor", 31 if at in (0, 2) else 40, 0.5, volume))
        events.append((bar * 4, "sino", root + 12, 3, 0.42))
        events.append((bar * 4 + 2, "sino", root + 19, 2, 0.26))
        for pitch in (root + 24, root + 27, root + 31):
            events.append((bar * 4, "coro", pitch, 4, 0.14))
    for at, pitch, length in theme:
        events.append((at, "metal", pitch - 12, length * 0.92, 0.24))
        events.append((at + 32, "metal", pitch - 12, length * 0.92, 0.2))
        events.append((at + 32, "sino", pitch, length, 0.26))
    compose("music_ringer", 120, 64, events, 0.8)


def meridian():
    """Luta final: o tema de Valen em marcha, disputado entre metais e sinos, de dó menor até ré maior no último compasso."""
    chords = [(36, 43, 51), (32, 44, 48), (39, 43, 46), (34, 41, 50), (36, 43, 51), (41, 44, 48), (32, 39, 48), (31, 43, 47),
              (36, 43, 51), (32, 44, 48), (39, 43, 46), (34, 41, 50), (41, 44, 48), (32, 39, 48), (43, 47, 50), (38, 45, 54)]
    theme = [(0, 75, 1.5), (1.5, 74, 0.5), (2, 72, 2), (4, 71, 1), (5, 72, 1), (6, 75, 2), (8, 74, 1), (9, 70, 1), (10, 74, 2), (12, 70, 2), (14, 74, 2),
             (16, 72, 1.5), (17.5, 75, 0.5), (18, 79, 2), (20, 77, 1), (21, 75, 1), (22, 72, 2), (24, 75, 1.5), (25.5, 74, 0.5), (26, 72, 2), (28, 74, 1), (29, 71, 1), (30, 78, 2)]
    events = []
    for bar in range(16):
        chord = chords[bar]
        root = chord[0]
        for k in range(16):
            events.append((bar * 4 + k / 4, "pulso", root + (12 if k in (3, 6, 11, 14) else 0), 0.2, 0.44 if k % 4 == 0 else 0.24))
        for k in range(8):
            events.append((bar * 4 + k / 2, "corda", 90 if k % 2 == 0 else 85, 0.1, 0.12))
        for at, volume in ((0, 1.0), (0.75, 0.55), (1.5, 0.6), (2, 1.0), (2.5, 0.45), (3, 0.7), (3.25, 0.5), (3.5, 0.75), (3.75, 0.6)):
            events.append((bar * 4 + at, "tambor", 33 if at in (0, 2) else 42, 0.4, volume))
        for pitch in chord:
            events.append((bar * 4, "coro", pitch + 12, 4, 0.16))
        events.append((bar * 4, "sino", root + 24, 2, 0.2))
    for at, pitch, length in theme:
        events.append((at, "metal", pitch - 12, length * 0.92, 0.26))
        events.append((at + 32, "metal", pitch - 12, length * 0.92, 0.22))
        events.append((at + 32, "metal", pitch, length * 0.92, 0.18))
        events.append((at + 32, "sino", pitch, length, 0.26))
        events.append((at, "coro", pitch, length, 0.1))
    compose("music_meridian", 136, 64, events, 0.8)


# O reino tem uma canção só, de duas vozes: Altacopa canta em maior o que os Semluz lembram em menor.
LULLABY = [(0, 74, 2), (2, 78, 1), (3, 76, 3), (6, 73, 2), (8, 74, 1), (9, 71, 3), (12, 69, 4), (18, 71, 1), (19, 73, 1), (20, 74, 2), (22, 78, 2),
           (24, 81, 3), (27, 79, 1), (28, 78, 2), (30, 76, 2), (32, 74, 2), (34, 78, 1), (35, 76, 3), (38, 81, 2), (40, 83, 3), (43, 81, 1), (44, 78, 4)]


def ysmerel():
    """Altacopa: harpa em três tempos, flauta de sinos e coro claro, em ré maior com a quarta aumentada."""
    chords = [(50, 57, 66), (52, 56, 62), (47, 54, 62), (45, 57, 61), (43, 55, 62), (50, 57, 66), (52, 56, 64), (45, 57, 61)]
    events = []
    for bar in range(32):
        chord = chords[bar // 2 % 8]
        for k, index in enumerate((0, 1, 2, 1, 2, 1)):
            events.append((bar * 3 + k / 2, "corda", chord[index] + (12 if k in (2, 4) else 0), 0.6, 0.42 if k else 0.55))
        if bar % 2 == 0:
            for pitch in chord:
                events.append((bar * 3, "coro", pitch + 12, 6, 0.1))
        if bar >= 16:
            events.append((bar * 3, "tambor", 38, 0.6, 0.16))
            events.append((bar * 3 + 2, "tambor", 45, 0.4, 0.08))
    for at, pitch, length in LULLABY:
        events.append((at, "sino", pitch, length, 0.3))
        events.append((at + 48, "coro", pitch, length, 0.16))
        events.append((at + 48.5, "corda", pitch + 12, length, 0.22))
    for at, pitch in ((5, 90), (17, 93), (29, 88), (41, 86), (53, 90), (65, 95), (77, 93), (89, 90)):
        events.append((at, "sino", pitch, 1, 0.12))
    compose("music_ysmerel", 96, 96, events, 0.7)


def semluz():
    """O sul: a mesma canção, meio tempo mais lenta e em menor, sobre um colchão grave."""
    minor = {78: 77, 73: 72, 71: 70, 83: 82, 66: 65}
    chords = [(38, 45, 53), (34, 46, 53), (43, 46, 50), (33, 45, 52)]
    events = []
    for bar in range(16):
        chord = chords[bar // 2 % 4]
        for pitch in chord:
            events.append((bar * 3, "sombra", pitch, 3, 0.18))
        events.append((bar * 3, "tambor", 29, 1, 0.42 if bar % 2 == 0 else 0.0))
        events.append((bar * 3 + 2.5, "tambor", 31, 0.6, 0.16))
        events.append((bar * 3 + 1.5, "corda", chord[2] + 24, 1, 0.12))
    for at, pitch, length in LULLABY:
        events.append((at, "coro", minor.get(pitch, pitch) - 12, length, 0.16))
        if at % 3 == 0:
            events.append((at + 0.5, "sino", minor.get(pitch, pitch), 1, 0.13))
    compose("music_semluz", 54, 48, events, 0.7)


def ithravel():
    """O castelo caído: um baile para ninguém. Valsa quebrada em sol menor, com caixinha de música."""
    chords = [(43, 50, 58), (39, 51, 58), (36, 48, 55), (38, 50, 54), (43, 50, 58), (41, 48, 57), (39, 46, 55), (38, 45, 54)]
    waltz = [(0, 82, 1.5), (1.5, 81, 0.5), (2, 79, 1), (3, 74, 3), (6, 75, 1.5), (7.5, 77, 0.5), (8, 79, 1), (9, 78, 3), (12, 82, 1.5), (13.5, 84, 0.5), (14, 86, 1), (15, 81, 3), (18, 79, 2), (20, 75, 1), (21, 74, 3)]
    events = []
    for bar in range(24):
        chord = chords[bar % 8]
        for pitch in chord:
            events.append((bar * 3, "sombra", pitch - (12 if pitch > 50 else 0), 3, 0.12))
        events.append((bar * 3, "baixo", chord[0], 0.9, 0.3))
        # Um dos tempos da valsa falta de vez em quando, como par que não veio.
        for k in (1, 2):
            if (bar * 2 + k) % 7 != 3:
                events += [(bar * 3 + k, "corda", chord[1] + 12, 0.5, 0.2), (bar * 3 + k, "corda", chord[2] + 12, 0.5, 0.2)]
        if bar % 4 == 0:
            events.append((bar * 3, "tambor", 28, 1, 0.5))
    for at, pitch, length in waltz:
        events.append((at, "sino", pitch, length, 0.26))
        events.append((at + 24, "coro", pitch - 12, length, 0.13))
        events.append((at + 48, "sino", pitch, length, 0.2))
        events.append((at + 48.25, "sino", pitch - 12, length, 0.12))
    compose("music_ithravel", 84, 72, events, 0.7)


def dusk():
    """Luta com Othrael e com o Castelão: caçada em cinco tempos, tambores de couro e metais em ré menor."""
    roots = [38, 38, 34, 36, 38, 41, 43, 37]
    theme = [(0, 74, 1.5), (1.5, 77, 1), (2.5, 81, 2), (5, 79, 1.5), (6.5, 77, 1), (7.5, 74, 2), (10, 70, 1.5), (11.5, 74, 1), (12.5, 77, 2), (15, 76, 1.5), (16.5, 73, 1), (17.5, 69, 2),
             (20, 74, 1.5), (21.5, 77, 1), (22.5, 82, 2), (25, 81, 1.5), (26.5, 77, 1), (27.5, 74, 2), (30, 79, 1.5), (31.5, 78, 1), (32.5, 74, 2), (35, 73, 1.5), (36.5, 76, 1), (37.5, 73, 2)]
    events = []
    for bar in range(16):
        root, start = roots[bar % 8], bar * 5
        for k in range(10):
            events.append((start + k / 2, "baixo", root + (12 if k in (3, 7, 9) else 0), 0.32, 0.48))
        for at, volume in ((0, 1.0), (1, 0.45), (1.5, 0.7), (2.5, 0.95), (3.5, 0.6), (4, 0.5), (4.5, 0.7)):
            events.append((start + at, "tambor", 33 if at in (0, 2.5) else 42, 0.4, volume))
        for pitch in (root + 24, root + 27, root + 31):
            events.append((start, "coro", pitch, 5, 0.12))
    for at, pitch, length in theme:
        events.append((at, "metal", pitch - 12, length * 0.9, 0.24))
        events.append((at + 40, "metal", pitch - 12, length * 0.9, 0.2))
        events.append((at + 40, "corda", pitch + 12, length, 0.3))
    compose("music_dusk", 148, 80, events, 0.8)


def naevra():
    """Luta com a rainha: a canção do reino a galope, em menor, que se abre em maior nas últimas frases."""
    minor = {78: 77, 73: 72, 71: 70, 83: 82}
    chords = [(38, 45, 53), (34, 46, 53), (43, 46, 50), (33, 45, 49), (38, 45, 53), (41, 45, 48), (34, 41, 50), (33, 45, 49)]
    events = []
    for bar in range(32):
        chord = chords[bar // 2 % 8] if bar < 28 else ((43, 47, 50) if bar < 30 else (38, 45, 54))
        root = chord[0]
        for k in range(6):
            events.append((bar * 3 + k / 2, "baixo", root + (12 if k in (2, 5) else 0), 0.3, 0.5))
            events.append((bar * 3 + k / 2, "corda", chord[k % 3] + 24, 0.3, 0.16))
        for at, volume in ((0, 1.0), (1, 0.5), (1.5, 0.75), (2, 0.6), (2.5, 0.7)):
            events.append((bar * 3 + at, "tambor", 32 if at in (0, 1.5) else 41, 0.4, volume))
        for pitch in chord:
            events.append((bar * 3, "coro", pitch + 12, 3, 0.14))
    for at, pitch, length in LULLABY:
        dark = minor.get(pitch, pitch)
        events.append((at, "metal", dark - 12, length * 0.92, 0.24))
        events.append((at, "coro", dark, length, 0.12))
        bright = pitch if at >= 36 else dark
        events.append((at + 48, "metal", bright - 12, length * 0.92, 0.2))
        events.append((at + 48, "metal", bright, length * 0.92, 0.16))
        events.append((at + 48, "sino", bright, length, 0.28))
    compose("music_naevra", 164, 96, events, 0.8)


if __name__ == "__main__":
    themes = {"valen": valen, "sylvara": sylvara, "frostspire": frostspire, "crypt": crypt, "ignis": ignis, "tower": tower, "hiberna": hiberna, "alaric": alaric, "tomorrow": tomorrow,
              "skirmish": skirmish, "hands": hands, "ringer": ringer, "meridian": meridian,
              "ysmerel": ysmerel, "semluz": semluz, "ithravel": ithravel, "dusk": dusk, "naevra": naevra}
    for name in sys.argv[1:] or themes:
        themes[name]()
