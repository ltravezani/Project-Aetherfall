#!/usr/bin/env python3
"""Prepara os modelos usados do Brackeys 3D Game Assets (CC0, a maioria do KayKit): deixa no
esqueleto mago só as animações que o jogo toca e troca as cores vivas dos objetos por madeira
escura, ferro, latão e brasa.

Uso: python3 scripts/preparar_pacote_brackeys.py <pasta brackeys_3d_game_assets>
Requer o Pillow.
"""

import json
import struct
import sys
from pathlib import Path

from PIL import Image

SOURCE = Path(sys.argv[1])
ASSETS = Path(__file__).resolve().parent.parent / "godot_project" / "assets"
PROPS = ["chest_gold", "coin_stack", "crates_stacked", "keg_decorated", "table_medium", "table_small", "chair",
         "plate_food", "candles", "keyring", "sword_shield"]
ANIMATIONS = {"Idle_Combat", "Walking_D_Skeletons", "Running_C", "Spellcast_Shoot", "Spellcast_Raise",
              "Death_C_Skeletons", "Hit_B"}
# A textura é uma grade de 8 x 4 degradês. Cada um passa a ir da cor escura à clara.
RAMPS = {
    "iron": ("#1b1c22", "#565a66"), "brass": ("#5a3514", "#c98f45"), "wood": ("#24150e", "#6b4029"),
    "dark": ("#0c0b0e", "#2a2a30"), "stone": ("#2b2729", "#6f676a"), "ember": ("#7a2408", "#ff9a3c"),
    "bone": ("#4f4435", "#a08c68"), "cloth": ("#2c0c12", "#7d2a26"), "leather": ("#3a2416", "#94663c"),
    "gold": ("#7a4a10", "#ffcf5a"), "potion": ("#0f3a3c", "#5fd0c0"), "violet": ("#1c1030", "#5a3a86"),
    "moss": ("#1c2414", "#5a6a36"),
}
GRID = [
    ["iron", "brass", "wood", "dark", "wood", "stone", "ember", "stone"],
    ["bone", "leather", "iron", "violet", "cloth", "potion", "moss", "ember"],
    ["potion", "moss", "cloth", "cloth", "gold", "gold", "potion", "ember"],
    ["bone", "gold", "violet", "potion", "moss", "iron", "iron", "iron"],
]


def rgb(color: str) -> list[int]:
    return [int(color[i:i + 2], 16) for i in (1, 3, 5)]


def recolor(path: Path) -> Image.Image:
    image = Image.open(path).convert("RGB").resize((256, 256), Image.BOX)
    side = 256 // 8
    height = 256 // 4
    for row in range(4):
        for column in range(8):
            box = (column * side, row * height, (column + 1) * side, (row + 1) * height)
            cell = image.crop(box)
            grays = cell.convert("L")
            low, high = grays.getextrema()
            dark, light = (rgb(color) for color in RAMPS[GRID[row][column]])
            part = lambda value: (value - low) / max(1, high - low)
            bands = [grays.point([round(a + (b - a) * min(1.0, max(0.0, part(v)))) for v in range(256)]) for a, b in zip(dark, light)]
            image.paste(Image.merge("RGB", bands), box)
    return image


def read_glb(path: Path) -> tuple[dict, bytes]:
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + size]), data[28 + size:]


def write_glb(path: Path, scene: dict, blob: bytes) -> None:
    text = json.dumps(scene, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    total = 28 + len(text) + len(blob)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def strip_animations(scene: dict, blob: bytes) -> tuple[dict, bytes]:
    """Guarda só ANIMATIONS e refaz o arquivo com os dados que sobraram."""
    scene["animations"] = [entry for entry in scene["animations"] if entry["name"] in ANIMATIONS]
    slots: list[tuple[dict, str]] = []
    for mesh in scene["meshes"]:
        for part in mesh["primitives"]:
            slots += [(part["attributes"], key) for key in part["attributes"]] + [(part, "indices")]
    slots += [(skin, "inverseBindMatrices") for skin in scene["skins"]]
    for entry in scene["animations"]:
        slots += [(sampler, key) for sampler in entry["samplers"] for key in ("input", "output")]
    old_accessors, old_views = scene["accessors"], scene["bufferViews"]
    accessors: dict[int, int] = {}
    views: dict[int, int] = {}
    packed = bytearray()
    scene["accessors"], scene["bufferViews"] = [], []

    def keep_view(index: int) -> int:
        if index not in views:
            view = dict(old_views[index])
            start = view.get("byteOffset", 0)
            packed.extend(b"\0" * (-len(packed) % 4))
            view["byteOffset"] = len(packed)
            packed.extend(blob[start:start + view["byteLength"]])
            views[index] = len(scene["bufferViews"])
            scene["bufferViews"].append(view)
        return views[index]

    for holder, key in slots:
        index = holder[key]
        if index not in accessors:
            accessor = dict(old_accessors[index])
            accessor["bufferView"] = keep_view(accessor["bufferView"])
            accessors[index] = len(scene["accessors"])
            scene["accessors"].append(accessor)
        holder[key] = accessors[index]
    for image in scene.get("images", []):
        image["bufferView"] = keep_view(image["bufferView"])
    scene["buffers"] = [{"byteLength": len(packed)}]
    return scene, bytes(packed)


def main() -> None:
    props = ASSETS / "environment" / "salvage"
    props.mkdir(parents=True, exist_ok=True)
    recolor(SOURCE / "dungeon_assets" / "dungeon_albedo.png").save(props / "salvage_colors.png")
    for name in PROPS:
        (props / f"{name}.glb").write_bytes((SOURCE / "dungeon_assets" / "props" / f"{name}.glb").read_bytes())
    target = ASSETS / "monsters" / "skeleton_mage.glb"
    write_glb(target, *strip_animations(*read_glb(SOURCE / "skeleton" / "skeleton_mage.glb")))
    print(f"{len(PROPS)} objetos em {props}; {target.name} com {target.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
