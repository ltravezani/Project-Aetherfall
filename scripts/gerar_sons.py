"""Gera os efeitos sonoros do jogo em godot_project/assets/audio/ (WAV mono, 22 kHz).

Uso: python3 scripts/gerar_sons.py [ruinas | ysmerel]
Com "ruinas", refaz só os sons de ambiente das Ruínas do Amanhã; com "ysmerel", só os do reino élfico.
"""
import math, random, struct, sys, wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "audio"
random.seed(7)


def tone(freq, t):
    return math.sin(2 * math.pi * freq * t)


def render(name, seconds, sample, fade=88):
    values = [sample(i / RATE) for i in range(int(seconds * RATE))]
    peak = max(abs(v) for v in values) or 1.0
    data = bytearray()
    for i, value in enumerate(values):
        edge = min(1.0, i / fade, (len(values) - 1 - i) / fade)
        data += struct.pack("<h", int(value / peak * edge * 26000))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(bytes(data))


def render_loop(name, seconds, sample):
    """Laço sem emenda: o fim se mistura com o começo."""
    total, blend = int(seconds * RATE), int(0.6 * RATE)
    values = [sample(i / RATE) for i in range(total + blend)]
    for i in range(blend):
        k = i / blend
        values[i] = values[i] * math.sqrt(k) + values[total + i] * math.sqrt(1 - k)
    values = values[:total]
    render(name, seconds, lambda t: values[min(total - 1, round(t * RATE))], fade=1)


def smooth_noise(cutoff):
    state = 0.0

    def step():
        nonlocal state
        state += (random.uniform(-1, 1) - state) * cutoff
        return state
    return step


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    air, thud, burst = smooth_noise(0.35), smooth_noise(0.12), smooth_noise(0.06)
    render("swing", 0.22, lambda t: air() * math.sin(math.pi * t / 0.22) ** 2)
    render("hit", 0.18, lambda t: (thud() * 2 + tone(150 - 400 * t, t)) * math.exp(-t * 26))
    render("hurt", 0.24, lambda t: (thud() + tone(210 - 380 * t, t)) * math.exp(-t * 16))
    render("slime", 0.3, lambda t: tone(260 + 420 * math.sin(t * 22) * math.exp(-t * 9), t) * math.exp(-t * 11))
    render("impact", 0.55, lambda t: (burst() * 5 + tone(72 - 40 * t, t)) * math.exp(-t * 8))
    render("shield", 0.6, lambda t: (tone(392, t) + tone(588, t) * 0.7 + tone(784, t) * 0.4) * math.exp(-t * 5) * min(1, t * 14))
    render("pickup", 0.2, lambda t: tone(880 if t < 0.07 else 1318, t) * math.exp(-t * 13))
    # Cristal: parciais inarmônicas, como um sino pequeno.
    render("crystal", 1.3, lambda t: sum(a * tone(f, t) * math.exp(-t * d) for f, a, d in (
        (1568, 1.0, 3.2), (2349, 0.7, 4.0), (3136, 0.5, 5.0), (4310, 0.35, 7.0), (5270, 0.2, 9.0))))
    render("level_up", 0.95, lambda t: sum(tone(f, t - s) * math.exp(-(t - s) * 5) for f, s in (
        (523, 0.0), (659, 0.12), (784, 0.24), (1047, 0.36)) if t >= s))

    # Forja: martelo na bigorna e refino que não deu certo.
    render("anvil", 0.7, lambda t: sum(a * tone(f, t) * math.exp(-t * d) for f, a, d in (
        (1180, 1.0, 7.0), (1873, 0.8, 9.0), (2960, 0.6, 12.0), (410, 0.7, 20.0))))
    render("forge_fail", 0.7, lambda t: (burst() * 3 + tone(220 - 130 * t, t) + tone(207 - 130 * t, t)) * math.exp(-t * 5))
    # Cripta: bola de fogo, barril quebrado e o rugido de Ignis.
    render("fire", 0.6, lambda t: (burst() * 4 + air() * 0.8) * math.exp(-t * 6) * min(1, t * 30))
    render("break", 0.35, lambda t: (air() * 1.4 + thud() * 2) * (math.exp(-t * 22) + 0.5 * math.exp(-abs(t - 0.09) * 60)))
    render("roar", 1.4, lambda t: (burst() * 3 + tone(70 + 12 * math.sin(t * 40), t) + 0.6 * tone(141, t)) * min(1, t * 6) * math.exp(-t * 2.2))

    # Movimento: passo na pedra e impulso do dash.
    render("step", 0.11, lambda t: (thud() * 1.5 + air() * 0.5) * math.exp(-t * 48))
    render("dash", 0.32, lambda t: (air() + thud() * 0.8) * math.sin(math.pi * min(1, t / 0.32)) * math.exp(-t * 5))

    # Clima: laços de chuva, vento e noite, trovão e tremor de terra.
    rain, drops, low = smooth_noise(0.55), smooth_noise(0.9), smooth_noise(0.02)
    render_loop("ambient_rain", 5.0, lambda t: rain() * 0.8 + drops() * (1.4 if random.random() < 0.006 else 0.12) + low() * 2)
    wind = [smooth_noise(0.05), smooth_noise(0.03)]
    render_loop("ambient_wind", 7.0, lambda t: (wind[0]() + wind[1]() * 1.6) * (0.55 + 0.3 * math.sin(t * 2 * math.pi / 7) + 0.15 * math.sin(t * 6 * math.pi / 7)))
    hush = smooth_noise(0.04)
    render_loop("ambient_night", 6.0, lambda t: hush() * 0.7 + 0.05 * sum(
        tone(f, t) * max(0.0, math.sin(2 * math.pi * r * t)) ** 6 * (1 if (t * k) % 1 < 0.5 else 0) for f, r, k in ((3900, 14, 0.5), (4350, 17, 1 / 3))))
    crack, roll = smooth_noise(0.5), smooth_noise(0.018)
    render("thunder", 3.4, lambda t: crack() * 0.5 * math.exp(-t * 9) + roll() * 6 * min(1, t * 5) * math.exp(-t * 1.3) * (0.7 + 0.3 * math.sin(t * 9)))
    quake = smooth_noise(0.012)
    render("rumble", 2.6, lambda t: (quake() * 6 + tone(38, t) * 0.3) * math.sin(math.pi * t / 2.6))
    click = smooth_noise(0.6)
    render("tick", 0.16, lambda t: click() * math.exp(-t * 160) + 0.8 * tone(1180, t) * math.exp(-t * 70) + 0.5 * tone(420, t) * math.exp(-t * 45), 20)
    render("bell", 3.2, lambda t: sum(a * tone(f, t) * math.exp(-t * d) for f, a, d in (
        (131, 1.0, 1.1), (262, 0.7, 1.4), (311, 0.5, 1.9), (393, 0.35, 2.4), (524, 0.3, 3.2), (786, 0.16, 4.5))))

    # Acerto crítico: a pancada comum, mais grave, com o fio do metal por cima.
    crash, scrape = smooth_noise(0.14), smooth_noise(0.7)
    render("critical", 0.42, lambda t: (crash() * 2.4 + 1.3 * tone(118 - 190 * t, t)) * math.exp(-t * 17)
        + (0.45 * tone(2480, t) + 0.3 * tone(3710, t)) * math.exp(-t * 15) + scrape() * 0.5 * math.exp(-t * 60))
    # Poção: três goles que sobem e um brilho no fim.
    render("potion", 0.75, lambda t: sum(tone(230 + 90 * i + 900 * (t - s), t - s) * math.exp(-(t - s) * 26)
        for i, s in enumerate((0.0, 0.13, 0.26)) if t >= s)
        + (0.45 * (tone(1047, t - 0.36) + 0.6 * tone(1568, t - 0.36)) * math.exp(-(t - 0.36) * 8) if t >= 0.36 else 0))


def ring(t, start, freq, decay, gain=1.0):
    """Um toque de metal ou vidro que começa em "start": parciais fora da série, como num sino de verdade."""
    if t < start:
        return 0.0
    u = t - start
    return gain * min(1, u * 300) * sum(a * tone(freq * k, u) * math.exp(-u * decay * (0.7 + 0.5 * k)) for k, a in ((1, 1.0), (2.76, 0.5), (5.4, 0.22)))


def ruinas():
    """Quatro ambientes escuros: a cidade morta, a fornalha, o jardim de vidro e o arquivo."""
    # Zumbido que bate devagar, vento longe e uma viga que range uma vez por volta.
    wind, far = smooth_noise(0.02), smooth_noise(0.006)
    def ruins(t):
        drone = tone(55, t) + 0.8 * tone(55.25, t) + 0.5 * tone(82.5, t) * (0.6 + 0.4 * tone(1 / 14, t)) + 0.25 * tone(116.5, t) * max(0, tone(1 / 7, t))
        groan = 0.0
        for start, freq in ((3.2, 148), (9.4, 122)):
            u = t - start
            if 0 < u < 1.8:
                groan += math.sin(math.pi * u / 1.8) ** 2 * tone(freq + 9 * math.sin(u * 5), u) * (0.5 + 0.5 * tone(31, u))
        return 0.3 * drone + wind() * 3.4 * (0.6 + 0.4 * tone(1 / 14, t)) + far() * 5 + 0.3 * groan + ring(t, 6.6, 196, 0.9, 0.12)
    render_loop("ambient_ruins", 14.0, ruins)

    # Prensa a cada dois segundos, caldeira roncando e vapor que escapa.
    boil, steam, thump = smooth_noise(0.025), smooth_noise(0.75), smooth_noise(0.08)
    def foundry(t):
        beat = t % 2.0
        press = (thump() * 5 + tone(48 - 10 * beat, beat)) * math.exp(-beat * 9)
        clang = ring(beat, 0.05, 620, 7, 0.22) + (ring(t % 6.0, 3.1, 910, 5, 0.12))
        hiss = steam() * max(0.0, tone(1 / 6, t - 1.2)) ** 6 * 0.7
        return boil() * 4.5 * (0.8 + 0.2 * tone(3, t)) + 0.35 * tone(41, t) + 0.8 * press + clang + hiss
    render_loop("ambient_foundry", 12.0, foundry)

    # Vidro que canta com o vento, gotas e um acorde muito grave por baixo.
    breeze = smooth_noise(0.03)
    order = random.Random(5)
    chimes = [(order.uniform(0.2, 12.0), order.choice((1318, 1568, 1760, 2093, 2349)), order.uniform(1.6, 3.0), order.uniform(0.05, 0.16)) for _ in range(17)]
    drips = [order.uniform(0.2, 12.0) for _ in range(9)]
    def garden(t):
        glass = sum(ring(t, start, freq, decay, gain) for start, freq, decay, gain in chimes)
        drip = sum(0.16 * tone(720 + 900 * (t - at), t - at) * math.exp(-(t - at) * 34) for at in drips if 0 <= t - at < 0.4)
        return breeze() * 2.4 + 0.2 * (tone(65.4, t) + 0.7 * tone(98, t) + 0.4 * tone(65.7, t)) * (0.7 + 0.3 * tone(1 / 6.5, t)) + glass + drip
    render_loop("ambient_garden", 13.0, garden)

    # Centenas de relógios quase parados e vozes que não chegam a dizer nada.
    breath, tick_noise = smooth_noise(0.32), smooth_noise(0.6)
    order = random.Random(9)
    ticks = [(order.uniform(0.1, 11.6), order.choice((900, 1180, 1420, 640)), order.uniform(0.08, 0.24)) for _ in range(34)]
    def archive(t):
        voices = breath() * (max(0, tone(0.41, t)) ** 3 * (0.6 + 0.4 * tone(5.3, t)) + max(0, tone(0.29, t + 1)) ** 4 * (0.6 + 0.4 * tone(4.1, t))) * 0.5
        clocks = sum(gain * (tone(freq, t - at) + tick_noise() * 0.6) * math.exp(-(t - at) * 95) for at, freq, gain in ticks if 0 <= t - at < 0.12)
        hum = 0.24 * (tone(49, t) + 0.6 * tone(73.5, t) + 0.5 * tone(49.3, t))
        return voices + clocks + hum * (0.75 + 0.25 * tone(1 / 12, t)) + ring(t, 7.8, 440, 0.8, 0.08) + ring(t, 1.9, 415, 0.9, 0.06)
    render_loop("ambient_archive", 12.0, archive)


def pluck(t, start, midi, gain=1.0, decay=2.4):
    """Uma corda de harpa que começa em "start"."""
    if t < start:
        return 0.0
    u, freq = t - start, 440.0 * 2 ** ((midi - 69) / 12)
    return gain * min(1, u * 260) * (tone(freq, u) + 0.5 * tone(freq * 2, u) * math.exp(-u * 3) + 0.22 * tone(freq * 3, u) * math.exp(-u * 6)) * math.exp(-u * decay)


def ysmerel():
    """O reino élfico: a manhã que não passa, a noite que não anda, e os sons dos passatempos."""
    # Manhã: riacho, brisa e passarinhos que respondem uns aos outros.
    brook, breeze = smooth_noise(0.3), smooth_noise(0.02)
    order = random.Random(21)
    birds = []
    for i in range(13):
        at, base, notes = order.uniform(0.3, 13.0), order.choice((2300, 2750, 3200, 3700)), order.randint(2, 5)
        birds += [(at + k * order.uniform(0.09, 0.15), base * order.uniform(0.9, 1.16), order.uniform(-1900, 2600), order.uniform(0.04, 0.12)) for k in range(notes)]
    def dawn(t):
        song = 0.0
        for at, freq, slide, gain in birds:
            u = t - at
            if 0 <= u < 0.1:
                song += gain * math.sin(math.pi * u / 0.1) ** 2 * math.sin(2 * math.pi * (freq * u + slide * u * u * 5))
        water = brook() * (0.3 + 0.12 * tone(0.9, t) + 0.08 * tone(2.3, t))
        return water * 0.6 + breeze() * 2.0 * (0.7 + 0.3 * tone(1 / 7, t)) + song * 1.5 + ring(t, 5.2, 1568, 1.6, 0.03) + ring(t, 10.9, 2093, 1.8, 0.025)
    render_loop("ambient_dawn", 14.0, dawn)

    # Noite: vento baixo, madeira que estala, vidro que tilinta e uma voz que canta longe, sem palavras.
    low, leaves = smooth_noise(0.012), smooth_noise(0.12)
    order = random.Random(22)
    cracks = [(order.uniform(0.4, 15.0), order.uniform(300, 700)) for _ in range(6)]
    glass = [(order.uniform(0.4, 14.0), order.choice((1244, 1480, 1864, 2217)), order.uniform(0.02, 0.06)) for _ in range(9)]
    verse = [(2.0, 57, 1.8), (3.8, 60, 1.2), (5.0, 59, 2.6), (9.6, 57, 1.4), (11.0, 55, 1.2), (12.2, 52, 3.0)]
    def dusk(t):
        voice = 0.0
        for at, midi, length in verse:
            u = t - at
            if 0 <= u < length:
                freq = 440.0 * 2 ** ((midi - 69) / 12)
                shape = math.sin(math.pi * u / length) ** 0.7
                voice += shape * (tone(freq, u + 0.0016 * math.sin(u * 32)) + 0.35 * tone(freq * 2, u) + 0.12 * tone(freq * 3, u))
        snap = sum(leaves() * 6 * math.exp(-(t - at) * 60) + 0.4 * tone(freq, t - at) * math.exp(-(t - at) * 80) for at, freq in cracks if 0 <= t - at < 0.2)
        chimes = sum(ring(t, at, freq, 1.6, gain) for at, freq, gain in glass)
        return low() * 7 * (0.7 + 0.3 * tone(1 / 8, t)) + leaves() * 0.35 * (0.5 + 0.5 * tone(1 / 5.3, t)) + 0.16 * (tone(55, t) + tone(55.3, t)) + 0.11 * voice + 0.4 * snap + chimes
    render_loop("ambient_dusk", 16.0, dusk)

    # O portal que floresce: uma subida de harpa por baixo de folhas que se abrem.
    rustle = smooth_noise(0.5)
    render("bloom", 4.2, lambda t: sum(pluck(t, 0.2 * i, note, 0.5) for i, note in enumerate((50, 57, 62, 66, 69, 74, 78, 81, 86, 90)))
           + rustle() * 0.5 * math.sin(math.pi * min(1, t / 3.0)) ** 2 * (0.5 + 0.5 * tone(6, t)) + ring(t, 2.1, 1568, 1.4, 0.4) + ring(t, 2.4, 2349, 1.6, 0.25))
    # A harpa do vento: três frases curtas.
    phrase = [(0.0, 62), (0.3, 66), (0.6, 69), (0.9, 74), (1.5, 73), (1.8, 69), (2.1, 66), (2.7, 67), (3.0, 71), (3.3, 74), (3.9, 78), (4.0, 50)]
    render("harp", 5.6, lambda t: sum(pluck(t, at, note, 0.6, 1.7) for at, note in phrase))
    render("harp_note", 1.1, lambda t: pluck(t, 0.0, 78, 1.0, 3.6) + pluck(t, 0.06, 85, 0.5, 4.0))
    # A roda de dança: flauta, palmas e tambor de mão, em três tempos.
    tune = [(0, 74, 1), (1, 78, 1), (2, 81, 1), (3, 79, 1.5), (4.5, 78, 0.5), (5, 76, 1), (6, 78, 1), (7, 76, 1), (8, 74, 1), (9, 71, 2), (11, 73, 1),
            (12, 74, 1), (13, 78, 1), (14, 81, 1), (15, 83, 1.5), (16.5, 81, 0.5), (17, 79, 1), (18, 78, 1), (19, 76, 1), (20, 73, 1), (21, 74, 3)]
    clap, breath = smooth_noise(0.7), smooth_noise(0.4)
    beat = 8.0 / 24
    def dance(t):
        flute = 0.0
        for at, midi, length in tune:
            u, long = t - at * beat, length * beat
            if 0 <= u < long:
                freq = 440.0 * 2 ** ((midi - 69) / 12)
                flute += min(1, u * 40) * min(1, (long - u) * 25) * (tone(freq, u + 0.0004 * math.sin(u * 36)) + 0.25 * tone(freq * 2, u) + breath() * 0.12)
        step = t % (beat * 3)
        drum = tone(110 - 90 * step, step) * math.exp(-step * 16) + sum(clap() * 0.5 * math.exp(-(step - k * beat) * 45) for k in (1, 2) if step >= k * beat)
        chord = (50, 57, 62) if int(t / (beat * 3)) % 4 in (0, 3) else (43, 55, 59) if int(t / (beat * 3)) % 4 == 1 else (45, 57, 61)
        strum = sum(pluck(step, k * beat, chord[k], 0.3, 3.0) for k in range(3))
        return 0.42 * flute + 0.8 * drum + strum
    render("dance", 8.4, lambda t: dance(t) if t < 8.0 else 0.0)


if __name__ == "__main__":
    wanted = sys.argv[1:]
    if not wanted:
        main()
    if not wanted or "ruinas" in wanted:
        ruinas()
    if not wanted or "ysmerel" in wanted:
        ysmerel()
