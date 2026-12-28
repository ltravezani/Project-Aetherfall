#!/usr/bin/env python3
"""Prepara os efeitos do Effekseer usados nos golpes dos chefes (godot_project/assets/effects).

Uso: python3 scripts/preparar_effekseer.py <pasta do Effekseer 1.80 para Linux>

Lê os exemplos CC0 que vêm com o programa, tira os sons, pinta cada um com as cores dos chefes e exporta pelo próprio
Effekseer. Os .efkefc que saem daqui também abrem no editor dele.
"""
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path
from xml.sax.saxutils import escape

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "godot_project/assets/effects"
# Troca dos canais de cor (vermelho, verde, azul de onde vêm) e ajuste do verde (soma, multiplica).
SWAPS = {
    "igual": ("RGB", 0, 1.0),
    "gelo": ("BGR", 0, 1.0),
    "noite": ("GBR", 0, 1.0),
    "seiva": ("BRG", 0, 1.0),
    "mais_ouro": ("RGB", 110, 0.57),
    "mais_fogo": ("RGB", 0, 0.55),
}
# Figuras que já vêm coloridas e trocam de canal junto com o efeito, nestas variantes.
REPAINTED = {"raio_ouro": ["Texture/Thunder10.png", "Texture/Burst01.png"]}
# nome: (exemplo, {cor: troca})
EFFECTS = {
    "golpe": ("02_Tktk03/ToonHit.efkefc", {"fogo": "igual", "ouro": "mais_ouro", "gelo": "gelo", "noite": "noite", "seiva": "seiva"}),
    "pilar": ("02_Tktk03/Light.efkefc", {"fogo": "mais_fogo", "ouro": "igual", "gelo": "gelo", "noite": "noite", "seiva": "seiva"}),
    "agua": ("02_Tktk03/ToonWater.efkefc", {"gelo": "igual"}),
    "coluna": ("01_NextSoft01/MagicFire1.efkproj", {"fogo": "igual", "noite": "noite", "seiva": "seiva"}),
    "raio": ("01_NextSoft01/MagicThunder.efkproj", {"noite": "igual", "ouro": "gelo"}),
}


def edit_data(path: Path) -> bytes:
    data = path.read_bytes()
    at = 8
    while at < len(data):
        size = struct.unpack_from("<i", data, at + 4)[0]
        if data[at:at + 4] == b"EDIT":
            return zlib.decompress(data[at + 8:at + 8 + size])
        at += 8 + size
    raise ValueError(f"{path} não tem os dados do editor")


def read_project(path: Path) -> str:
    """O projeto em XML. O .efkefc guarda o mesmo XML em tabelas de nomes e de valores."""
    if path.suffix == ".efkproj":
        return path.read_text(encoding="utf-8-sig")
    data = edit_data(path)
    at = 0

    def number(form: str) -> int:
        nonlocal at
        value = struct.unpack_from(form, data, at)[0]
        at += struct.calcsize(form)
        return value

    def table() -> dict:
        nonlocal at
        words = {}
        for _ in range(number("<H")):
            size = number("<H")
            word = data[at:at + size].decode("utf-8")
            at += size
            words[number("<H")] = word
        return words

    names, values = table(), table()

    def nodes() -> str:
        text = ""
        for _ in range(number("<H")):
            name = names[number("<H")]
            value = escape(values[number("<H")]) if number("<i") else ""
            inside = nodes() if number("<i") else ""
            text += f"<{name}>{value}{inside}</{name}>\n"
        return text

    return '<?xml version="1.0" encoding="utf-8"?>\n' + nodes()


def without_sound(xml: str) -> str:
    # O plugin fecha o jogo quando um efeito pede um som que não existe; quem toca os sons é o jogo.
    xml = re.sub(r"(<SoundValues>\s*<Type>)\s*\d+\s*(</Type>)", r"\g<1>0\2", xml)
    return re.sub(r"<Wave>[^<]*</Wave>", "<Wave></Wave>", xml)


def painted(xml: str, swap: str) -> str:
    source, add, times = SWAPS[swap]
    if times != 1.0:
        def green(match: re.Match) -> str:
            def shift(value: re.Match) -> str:
                return f"{value[1]}{min(255, round(float(value[2]) * times + add))}{value[3]}"
            block = match[0]
            if re.fullmatch(r"<G>\s*[\d.]+\s*</G>", block):
                return re.sub(r"(<G>\s*)([\d.]+)(\s*</G>)", shift, block)
            return re.sub(r"(<(?:Center|Max|Min|Value|LeftY|RightY)>\s*)(-?[\d.]+)(\s*</)", shift, block)
        xml = re.sub(r"<G>.*?</G>", green, xml, flags=re.S)
    if source == "RGB":
        return xml
    goes_to = {old: new for new, old in zip("RGB", source)}
    return re.sub(r"<(/?)([RGB])>", lambda tag: f"<{tag[1]}{goes_to[tag[2]]}>", xml)


def repaint(home: Path, picture: str, color: str, swap: str) -> str:
    """Copia a figura com os canais trocados e devolve o nome novo."""
    renamed = picture.replace(".png", f"_{color}.png")
    channels = dict(zip("RGBA", Image.open(home / picture).convert("RGBA").split()))
    red, green, blue = (channels[source] for source in SWAPS[swap][0])
    # Sem isto, o azul do raio viraria rosa em vez de dourado.
    Image.merge("RGBA", (red, Image.blend(green, red, 0.6), blue, channels["A"])).save(home / renamed)
    return renamed


def parts_of(path: Path) -> set:
    words = re.finditer(rb"(?:[\x20-\x7e]\x00){5,}", path.read_bytes())
    found = {word.group().decode("utf-16le") for word in words}
    return {word for word in found if re.fullmatch(r"[\w ./-]+\.(png|efkmat|efkmodel)", word)}


def main() -> None:
    program = Path(sys.argv[1]).resolve()
    tool = program / "Tool/Effekseer"
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=Path.home() / ".cache") as work:
        for name, (sample, colors) in EFFECTS.items():
            home = program / "Sample" / Path(sample).parent
            stage = Path(work) / Path(sample).parent.name
            if not stage.exists():
                shutil.copytree(home, stage)
            xml = without_sound(read_project(program / "Sample" / sample))
            for color, swap in colors.items():
                project = stage / f"{name}_{color}.efkproj"
                result = project.with_suffix(".efkefc")
                colored = painted(xml, swap)
                for picture in REPAINTED.get(project.stem, []):
                    colored = colored.replace(picture, repaint(stage, picture, color, swap))
                project.write_text(colored, encoding="utf-8")
                subprocess.run([tool, "-cui", "-in", project, "-o", result], check=True, stdout=subprocess.DEVNULL)
                shutil.copyfile(result, OUT / result.name)
                waiting = [(result, Path())]
                while waiting:
                    origin, folder = waiting.pop()
                    for part in parts_of(origin):
                        inner = folder / part
                        if (stage / inner).is_file() and inner.suffix != ".efkefc":
                            (OUT / inner).parent.mkdir(parents=True, exist_ok=True)
                            shutil.copyfile(stage / inner, OUT / inner)
                            if inner.suffix == ".efkmat":
                                waiting.append((stage / inner, inner.parent))
                print(result.name, result.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
