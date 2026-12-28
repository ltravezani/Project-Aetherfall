#!/usr/bin/env python3
"""Prepara as peças das Ruínas do Amanhã a partir do Modular Sci-Fi MegaKit do Quaternius (CC0).

Copia só os modelos usados, sem os letreiros do kit, com os materiais renomeados para os que o jogo compartilha
(tools/gerar_materiais_futuro.gd): ferro, aço, latão, escuro, painel, vidro e luz.

Uso: python3 -I scripts/preparar_kit_futuro.py <pasta "Modular SciFi MegaKit[Standard]">
"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent / "godot_project"
DESTINO = RAIZ / "assets" / "environment" / "future"
MODELOS = {
    "Walls": ["WallAstra_Straight", "WallAstra_Straight_Broken", "WallAstra_Straight_Divided", "WallAstra_Straight_Window", "WallBand_Straight",
              "WallBand_Straight_Broken", "WallWindow_Straight", "TopAstra_Straight", "TopCables_Straight", "ShortWall_DarkMetal2_Straight",
              "ShortWall_Triangles_Straight"],
    "Columns": ["Column_Astra", "Column_Hollow", "Column_Large_Straight", "Column_MetalSupport", "Column_Pipes", "Column_Round", "Column_Simple"],
    "Props": ["Prop_AccessPoint", "Prop_Barrel_Large", "Prop_Cable_1", "Prop_Cable_3", "Prop_Chest", "Prop_Computer", "Prop_Crate3", "Prop_Crate4",
              "Prop_Fan_Small", "Prop_ItemHolder", "Prop_Light_Floor", "Prop_Light_Wide", "Prop_PipeHolder", "Prop_Rail_4", "Prop_Vent_Big", "Prop_Vent_Wide"],
    "Platforms": ["Door_DarkMetal", "Door_Metal", "Door_Frame_A", "Door_Frame_SquareTall", "Platform_Round1", "Platform_DarkPlates", "Platform_Squares",
                  "Platform_X", "Platform_Stairs_4Wide"],
}
MATERIAIS = {
    "MI_Trim_01": "ferro", "MI_Trim_01_Floor": "ferro", "MI_Trim_01_Stairs": "ferro", "MI_Trim_02": "aco", "MI_Trim_02_Rails": "aco", "MI_Trim_02_Floor": "aco",
    "MI_Trim_02_Variation": "aco", "MI_Trim_03": "latao", "MI_Trim_03_Dark": "escuro", "MI_Trim_03_Cables": "escuro", "MI_Trim_03_Cables_Blue": "escuro",
    "MI_PaddedWall": "painel", "M_Glass": "vidro", "M_Light": "luz", "M_LightFade_Red": "luz", "M_Black": "escuro", "M_Decal_Screen": "luz",
}
IMPORTACAO = '[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://assets/environment/future/%s"\n\n[params]\n\nimport_script/path="res://tools/pos_importacao_cenario.gd"\n'


def modelo(origem: Path) -> None:
    nome = origem.stem.lower().removeprefix("prop_")
    dados = json.loads(origem.read_text())
    letreiros = {i for i, m in enumerate(dados["materials"]) if "Decal" in m["name"] and m["name"] != "M_Decal_Screen"}
    for malha in dados["meshes"]:
        malha["primitives"] = [p for p in malha["primitives"] if p.get("material") not in letreiros]
        for parte in malha["primitives"]:
            # Tampas e hélices do kit vêm com ossos; aqui tudo fica parado.
            for atributo in [a for a in parte["attributes"] if a.startswith(("JOINTS", "WEIGHTS"))]:
                del parte["attributes"][atributo]
    for no in dados["nodes"]:
        no.pop("skin", None)
    for chave in ("images", "textures", "samplers", "extensionsUsed", "skins", "animations"):
        dados.pop(chave, None)
    dados["materials"] = [{"name": "MI_Futuro_" + MATERIAIS.get(m["name"], "ferro"), "doubleSided": True} for m in dados["materials"]]
    arquivo = dados["buffers"][0]
    shutil.copyfile(origem.parent / arquivo["uri"], DESTINO / f"{nome}.bin")
    arquivo["uri"] = f"{nome}.bin"
    saida = DESTINO / f"{nome}.gltf"
    saida.write_text(json.dumps(dados, separators=(",", ":")))
    importacao = saida.with_name(saida.name + ".import")
    if not importacao.exists():
        importacao.write_text(IMPORTACAO % saida.name)


def magick(*partes: object) -> None:
    subprocess.run(["magick", *map(str, partes)], check=True)


def main() -> None:
    kit = Path(sys.argv[1])
    DESTINO.mkdir(parents=True, exist_ok=True)
    for pasta, nomes in MODELOS.items():
        for nome in nomes:
            modelo(kit / "glTF" / pasta / f"{nome}.gltf")
    texturas = kit / "Textures"
    medio = ["-resize", "1024x1024", "-alpha", "off"]
    for origem, nome in {"T_Trim_01": "ferro", "T_Trim_02": "aco", "T_Trim_03": "latao", "T_PaddedWall": "painel"}.items():
        cor = ["-modulate", "100,55,44"] if nome == "painel" else ["-modulate", "100,20"]
        # O kit é pintado em cinza médio: abre o contraste, para o tom do material aparecer.
        magick(texturas / f"{origem}_BaseColor.png", *medio, *cor, "-auto-level", "-quality", 88, DESTINO / f"{nome}.jpg")
        magick(texturas / f"{origem}_Normal.png", *medio, "-quality", 92, DESTINO / f"{nome}_relevo.jpg")
    # O que acende: as luzes do kit e a faixa colorida, que é o que muda entre as duas versões da mesma textura.
    magick(texturas / "T_Trim_01_BaseColor.png", texturas / "T_Trim_01_BaseColor_Red.png", "-alpha", "off", "-compose", "Difference", "-composite", "-colorspace",
           "Gray", "-threshold", "9%", DESTINO / "_faixa.png")
    magick(texturas / "T_Trim_01_Emissive.png", "-alpha", "off", "-separate", "-evaluate-sequence", "Max", "-threshold", "20%", DESTINO / "_luzes.png")
    magick(DESTINO / "_faixa.png", DESTINO / "_luzes.png", "-compose", "Lighten", "-composite", "-resize", "1024x1024", "-quality", 90, DESTINO / "ferro_luz.jpg")
    magick(texturas / "T_Trim_02_BaseColor.png", *medio, "-fx", "(u.r-u.b>0.35) ? 1 : 0", "-colorspace", "Gray", "-quality", 90, DESTINO / "aco_luz.jpg")
    for sobra in ("_faixa.png", "_luzes.png"):
        (DESTINO / sobra).unlink()
    shutil.copyfile(kit / "License_Standard.txt", DESTINO / "LICENSE_scifi_megakit.txt")


if __name__ == "__main__":
    main()
