#!/usr/bin/env python3
"""Desenha as marcas de chão das skills e reduz os sprites de partículas do Kenney.

Uso: python3 scripts/gerar_marcas.py [pasta do Kenney Particle Pack]
Cada marca é uma imagem com três informações: vermelho = desenho, verde = parte acesa, azul = ruído da erosão.
Requer Pillow. O sorteio é fixo, então o resultado é sempre o mesmo.
"""

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "textures" / "vfx"
SIZE = 256
BIG = 1024
SPRITES = {
    "faisca": "circle_05", "fumaca": "smoke_07", "estrela": "star_06", "brilho": "star_08", "clarao": "muzzle_01",
    "chama": "fire_01", "terra": "dirt_02", "raio": "spark_05", "anel": "light_02",
}


def noise(rng: random.Random) -> Image.Image:
    """Manchas de vários tamanhos, para a marca sumir aos pedaços."""
    total = Image.new("L", (SIZE, SIZE), 0)
    for cells, weight in ((8, 0.5), (20, 0.3), (48, 0.2)):
        small = Image.new("L", (cells, cells))
        small.putdata([rng.randrange(256) for _ in range(cells * cells)])
        layer = small.resize((SIZE, SIZE), Image.Resampling.BICUBIC)
        total = ImageChops.add(total, layer.point(lambda value, w=weight: int(value * w)))
    low, high = total.getextrema()
    return total.point(lambda value: int((value - low) * 255 / (high - low)))


def fade(inner: float, outer: float) -> Image.Image:
    """Disco que se apaga entre os dois raios (de 0 a 1)."""
    disc = Image.new("L", (SIZE, SIZE))
    half = SIZE / 2
    disc.putdata([
        int(255 * min(1.0, max(0.0, (outer - math.hypot(x - half + 0.5, y - half + 0.5) / half) / (outer - inner))))
        for y in range(SIZE) for x in range(SIZE)])
    return disc


def shrink(image: Image.Image, blur: float = 0.0) -> Image.Image:
    small = image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    return small.filter(ImageFilter.GaussianBlur(blur)) if blur else small


def branch(draw: list[ImageDraw.ImageDraw], rng: random.Random, x: float, y: float, angle: float, width: float, reach: float, bend: float, forks: float, core: float) -> None:
    """Linha torta que afina e se divide; a segunda imagem recebe só o miolo."""
    step = reach / 9
    for i in range(9):
        angle += rng.uniform(-bend, bend)
        nx, ny = x + math.cos(angle) * step, y + math.sin(angle) * step
        thick = width * (1 - i / 9) + 2
        draw[0].line((x, y, nx, ny), fill=255, width=int(thick))
        draw[0].ellipse((nx - thick / 2, ny - thick / 2, nx + thick / 2, ny + thick / 2), fill=255)
        if thick * core > 2:
            draw[1].line((x, y, nx, ny), fill=255, width=int(thick * core))
        x, y = nx, ny
        if i in (2, 4, 6) and rng.random() < forks:
            branch(draw, rng, x, y, angle + rng.choice((-1, 1)) * rng.uniform(0.5, 0.95), thick * 0.65, reach * 0.42, bend, forks * 0.5, core)


def lines(rng: random.Random, arms: int, width: float, bend: float, forks: float, core: float) -> tuple[Image.Image, Image.Image]:
    shape, glow = Image.new("L", (BIG, BIG)), Image.new("L", (BIG, BIG))
    draw = [ImageDraw.Draw(shape), ImageDraw.Draw(glow)]
    for i in range(arms):
        angle = math.tau * i / arms + rng.uniform(-0.22, 0.22)
        branch(draw, rng, BIG / 2 + math.cos(angle) * 12, BIG / 2 + math.sin(angle) * 12, angle, width, BIG * rng.uniform(0.36, 0.47), bend, forks, core)
    return shape, glow


def crack(rng: random.Random) -> tuple[Image.Image, Image.Image]:
    shape, glow = lines(rng, 9, 34, 0.42, 0.8, 0.5)
    dirt = ImageChops.multiply(noise(rng), fade(0.1, 0.72)).point(lambda value: int(value * 0.55))
    body = ImageChops.lighter(shrink(shape, 0.6), dirt)
    return body, ImageChops.multiply(shrink(glow, 0.8), fade(0.35, 0.95))


def burn(rng: random.Random) -> tuple[Image.Image, Image.Image]:
    stain = noise(rng).point(lambda value: min(255, int(value * 0.55 + 118)))
    body = ImageChops.multiply(stain, fade(0.42, 0.96))
    veins = shrink(lines(rng, 14, 12, 0.8, 0.9, 0.9)[1], 0.5)
    specks = noise(rng).point(lambda value: 255 if value > 196 else 0).filter(ImageFilter.GaussianBlur(1.2))
    return body, ImageChops.multiply(ImageChops.lighter(veins, specks), fade(0.2, 0.8))


def root(rng: random.Random) -> tuple[Image.Image, Image.Image]:
    shape, glow = lines(rng, 11, 42, 0.62, 0.9, 0.3)
    return shrink(shape, 0.6), shrink(glow, 0.9)


def rune(rng: random.Random) -> tuple[Image.Image, Image.Image]:
    """Círculo arcano com dentes de engrenagem e sinais entre os aros."""
    shape = Image.new("L", (BIG, BIG))
    draw = ImageDraw.Draw(shape)
    half = BIG / 2

    def ring(radius: float, width: int) -> None:
        draw.ellipse((half - radius, half - radius, half + radius, half + radius), outline=255, width=width)

    def at(radius: float, angle: float) -> tuple[float, float]:
        return half + math.cos(angle) * radius, half + math.sin(angle) * radius

    ring(478, 11)
    ring(376, 8)
    ring(196, 8)
    for i in range(24):
        a = math.tau * i / 24
        draw.polygon([at(478, a - 0.045), at(506, a - 0.032), at(506, a + 0.032), at(478, a + 0.045)], fill=255)
    # Dois quadrados cruzados.
    for turn in (0.0, math.pi / 4):
        corners = [at(370, math.tau * i / 4 + turn) for i in range(4)]
        draw.line(corners + [corners[0]], fill=255, width=8)
    for i in range(12):
        a = math.tau * (i + 0.5) / 12
        # Sinal de três traços dentro de uma grade pequena.
        spots = [at(427 + dr, a + da) for dr in (-26, 0, 26) for da in (-0.045, 0.0, 0.045)]
        for _ in range(4):
            draw.line((*rng.choice(spots), *rng.choice(spots)), fill=255, width=9)
    for i in range(8):
        a = math.tau * i / 8
        draw.line((*at(70, a), *at(178, a)), fill=255, width=7)
    ring(62, 9)
    small = shrink(shape, 0.4)
    halo = shape.resize((SIZE, SIZE), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(5)).point(lambda value: int(value * 0.75))
    return ImageChops.lighter(small, halo), small


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for number, (name, make) in enumerate({"rachadura": crack, "queimado": burn, "raizes": root, "runa": rune}.items()):
        rng = random.Random(40 + number)
        body, glow = make(rng)
        Image.merge("RGB", (body, glow, noise(rng))).save(OUT / f"marca_{name}.png", optimize=True)
        print("marca", name)
    if len(sys.argv) > 1:
        for name, source in SPRITES.items():
            sprite = Image.open(Path(sys.argv[1]) / f"{source}.png").convert("RGBA")
            sprite.resize((128, 128), Image.Resampling.LANCZOS).save(OUT / f"{name}.png", optimize=True)
            print("sprite", name)


if __name__ == "__main__":
    main()
