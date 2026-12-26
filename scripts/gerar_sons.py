"""Gera os efeitos sonoros do jogo em godot_project/assets/audio/ (WAV mono, 22 kHz).

Uso: python3 scripts/gerar_sons.py
"""
import math, random, struct, wave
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


if __name__ == "__main__":
    main()
