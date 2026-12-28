#!/usr/bin/env python3
"""Exporta os materiais de material_maker/ com o Material Maker e os prepara para o jogo.

Uso: python3 scripts/preparar_materiais.py <programa do Material Maker> [material ...]
     python3 scripts/preparar_materiais.py --so-preparar <pasta já exportada> [material ...]

Requer o Material Maker 1.8 (MIT, https://github.com/RodZill4/material-maker) e o ImageMagick. Sem nomes, prepara todos.
Os "chao_*" viram as quatro texturas do terreno: cor com a altura no canal alfa e relevo com a aspereza no alfa, como o
Terrain3D espera. Os outros viram a cor e o relevo das peças montadas por código (scripts/world/surface.gd).
A cor média de cada textura é mantida em MEAN, para os tons de cada mapa continuarem os mesmos.
"""

import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "material_maker"
GROUND = ROOT / "godot_project" / "assets" / "terrain"
SURFACES = ROOT / "godot_project" / "assets" / "textures" / "superficies"
# Cor média de cada textura, de 0 a 255.
MEAN = {
    "chao_grama": (110, 186, 88), "chao_terra": (192, 154, 102), "chao_calcamento": (196, 180, 148), "chao_rocha": (143, 150, 167),
    "latao": 198, "ferro": 176, "polido": 217, "pedra": 175, "madeira": 156, "placas": 164, "tijolo": 146, "grade": 150, "rocha": 161, "piso": 169,
}


def magick(*parts: str) -> str:
    return subprocess.run(["magick", *parts], check=True, capture_output=True, text=True).stdout


def export(program: Path, names: list[str], out: Path) -> None:
    """O Material Maker não fecha sozinho depois de exportar: espera o último arquivo e o encerra."""
    files = [str(SOURCE / f"{name}.ptex") for name in names]
    process = subprocess.Popen([str(program), "--export-material", "--target", "Godot", "-o", str(out), *files], cwd=program.parent, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    limit = time.time() + 30 + 20 * len(names)
    while time.time() < limit and process.poll() is None and any(not (out / f"{name}.tres").exists() for name in names):
        time.sleep(0.5)
    time.sleep(1.0)
    process.terminate()
    process.wait()
    missing = [name for name in names if not (out / f"{name}.tres").exists()]
    if missing:
        sys.exit(f"O Material Maker não exportou: {', '.join(missing)}")


def mean_of(path: Path) -> list[float]:
    return [float(value) * 255.0 for value in magick(str(path), "-alpha", "off", "-format", "%[fx:mean.r] %[fx:mean.g] %[fx:mean.b]", "info:").split()]


def balance(path: Path, goal: tuple | float) -> list[str]:
    """Multiplica a cor para a média ficar no alvo. Com um número só, a proporção entre as cores não muda."""
    now = mean_of(path)
    if not isinstance(goal, tuple):
        gain = goal / (sum(now) / 3.0)
        return ["-evaluate", "Multiply", f"{gain:.4f}"]
    parts = []
    for channel, value, wanted in zip("RGB", now, goal):
        parts += ["-channel", channel, "-evaluate", "Multiply", f"{wanted / value:.4f}"]
    return [*parts, "+channel"]


def main() -> None:
    arguments = sys.argv[1:]
    only_prepare = arguments[0] == "--so-preparar"
    if only_prepare:
        arguments = arguments[1:]
    place = Path(arguments[0]).expanduser().resolve()
    names = arguments[1:] or sorted(MEAN)
    with tempfile.TemporaryDirectory() as folder:
        out = place if only_prepare else Path(folder)
        if not only_prepare:
            export(place, names, out)
        for name in names:
            def layer(kind: str) -> str:
                return str(out / f"{name}_{kind}.png")

            color = balance(Path(layer("albedo")), MEAN[name])
            if name.startswith("chao_"):
                target = str(GROUND / name.removeprefix("chao_"))
                size = ["-resize", "1024x1024"]
                height = ["(", layer("heightmap"), "-alpha", "off", "-colorspace", "Gray", *size, ")"]
                rough = ["(", layer("orm"), "-channel", "G", "-separate", "+channel", *size, ")"]
                webp = ["-define", "webp:alpha-quality=100", "-define", "webp:exact=true", "-quality", "94"]
                magick("(", layer("albedo"), "-alpha", "off", *size, *color, ")", *height, "-compose", "CopyOpacity", "-composite", *webp, f"{target}_cor.webp")
                magick("(", layer("normal"), "-alpha", "off", *size, ")", *rough, "-compose", "CopyOpacity", "-composite", *webp, f"{target}_relevo.webp")
            else:
                magick(layer("albedo"), "-alpha", "off", "-resize", "512x512", *color, "-quality", "92", str(SURFACES / f"{name}.jpg"))
                magick(layer("normal"), "-alpha", "off", "-resize", "512x512", "-quality", "93", str(SURFACES / f"{name}_relevo.jpg"))
            print(name)


if __name__ == "__main__":
    main()
