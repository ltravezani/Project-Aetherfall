#!/usr/bin/env python3
"""Prepara os autômatos das Ruínas do Amanhã a partir do Sci-Fi Essentials Kit do Quaternius (CC0).

Os modelos saem sem as texturas do arquivo original: o jogo aplica as daqui, escurecidas, com o laranja do kit
trocado por uma máscara que cada monstro acende na própria cor.

Uso: python3 -I scripts/preparar_robos.py <pasta do kit>
"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

DESTINO = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "monsters" / "robos"
MODELOS = {"Enemy_EyeDrone": "vigia", "Enemy_QuadShell": "besouro", "Enemy_Trilobite": "trilobita"}
TEXTURAS = {"T_Enemies": "robo", "T_Enemies_Large": "robo_grande"}


def modelo(origem: Path, nome: str) -> None:
    dados = json.loads(origem.read_text())
    for chave in ("images", "textures", "samplers"):
        dados.pop(chave, None)
    for material in dados["materials"]:
        material.pop("normalTexture", None)
        material["pbrMetallicRoughness"] = {}
    for i, arquivo in enumerate(dados["buffers"]):
        novo = f"{nome}{i or ''}.bin"
        shutil.copyfile(origem.parent / Path(arquivo["uri"]).name, DESTINO / novo)
        arquivo["uri"] = novo
    (DESTINO / f"{nome}.gltf").write_text(json.dumps(dados, separators=(",", ":")))


def magick(*partes: object) -> None:
    subprocess.run(["magick", *map(str, partes)], check=True)


def main() -> None:
    kit = Path(sys.argv[1])
    DESTINO.mkdir(parents=True, exist_ok=True)
    for original, nome in MODELOS.items():
        modelo(kit / "glTF" / f"{original}.gltf", nome)
    for original, nome in TEXTURAS.items():
        base = kit / "Textures" / f"{original}_BaseColor.png"
        # O laranja puro do kit marca o que acende; a ferrugem, mais escura, fica como está.
        laranja = "(u.r>0.8 && u.b<0.3) ? 1 : 0"
        magick(base, "-resize", "1024x1024", "-alpha", "off", "-fx", laranja, "-colorspace", "Gray", DESTINO / "_a.png")
        magick(kit / "Textures" / f"{original}_Emissive.png", "-resize", "1024x1024", "-alpha", "off", "-colorspace", "Gray", DESTINO / "_b.png")
        magick(DESTINO / "_a.png", DESTINO / "_b.png", "-compose", "Lighten", "-composite", "-resize", "512x512", "-quality", 90, DESTINO / f"{nome}_luz.jpg")
        magick(base, "-resize", "1024x1024", "-alpha", "off", "-modulate", "100,70", "-quality", 88, DESTINO / f"{nome}.jpg")
        magick(kit / "Textures" / f"{original}_Normal.png", "-resize", "512x512", "-alpha", "off", "-quality", 92, DESTINO / f"{nome}_relevo.jpg")
        for sobra in ("_a.png", "_b.png"):
            (DESTINO / sobra).unlink()
    shutil.copyfile(kit / "License_Standard.txt", DESTINO / "LICENSE_scifi_essentials.txt")


if __name__ == "__main__":
    main()
