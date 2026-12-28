#!/usr/bin/env python3
"""Copia do pacote game-icons.net só as silhuetas usadas no jogo, em PNG de 128 px.

Uso: python3 scripts/preparar_icones.py <pasta "ffffff/transparent/1x1" do pacote>
Requer o ImageMagick (comando magick). A lista de autores fica em assets/CREDITOS.md.
"""

import subprocess
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "icons" / "silhuetas"
ICONS = {
    # Skills, pelo tipo, e os golpes comuns.
    "aoe_melee": "lorc/spinning-blades", "gap_closer": "lorc/pointy-sword", "buff": "lorc/surrounded-shield",
    "aoe_ranged": "lorc/star-swirl", "aoe_ground": "lorc/burning-meteor", "mobility": "lorc/teleport",
    "cone_ranged": "lorc/striking-arrows", "cc_aoe": "lorc/curling-vines", "buff_heal": "lorc/music-spell",
    "mid_range": "lorc/gunshot", "summon": "lorc/tesla-turret", "aoe_dash": "lorc/thunder-blade",
    "line_quake": "lorc/earth-crack", "chain": "lorc/lightning-branches", "arrow_rain": "lorc/arrow-cluster", "pressure_bomb": "lorc/rolling-bomb",
    # Passivas das classes.
    "wounded": "lorc/burning-passion", "echo_charge": "lorc/star-cycle", "marks": "lorc/archery-target", "pressure": "delapouite/steam-blast",
    "sword": "lorc/broadsword", "orb": "lorc/crystal-wand", "arrow": "lorc/high-shot", "dash": "lorc/sprint", "flask": "lorc/standing-potion",
    # Números da ficha do herói e dos itens.
    "attack": "lorc/crossed-swords", "defense": "lorc/bordered-shield", "health": "skoll/hearts", "crit_chance": "skoll/bullseye",
    "crit_damage": "lorc/bright-explosion", "fury_gain": "carl-olsen/flame", "speed": "delapouite/running-shoe", "fire_resist": "lorc/fire-shield",
    "cooldown": "lorc/sands-of-time", "basic_damage": "skoll/gladius", "health_ratio": "zeromancer/heart-plus", "potion_heal": "delapouite/health-potion",
    "str": "delapouite/biceps", "agi": "lorc/wingfoot", "vit": "delapouite/heart-beats", "ene": "lorc/embrassed-energy",
    # Mochila, itens únicos e conjuntos.
    "dismantle": "lorc/anvil-impact", "lock": "lorc/padlock", "unique": "lorc/star-swirl", "set": "lorc/linked-rings",
    # Aparências, montarias, ecos da Cripta, eventos dos mapas e a Torre Perdida.
    "look": "delapouite/clothes", "mount": "lorc/horse-head", "echo": "lorc/crowned-skull", "event": "lorc/ringing-bell", "frost": "lorc/snowflake-1",
}


def main() -> None:
    source = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, icon in ICONS.items():
        subprocess.run(["magick", "-background", "none", str(source / f"{icon}.svg"), "-resize", "120x120", "-gravity", "center",
                        "-extent", "128x128", "-define", "png:color-type=6", str(OUT / f"{name}.png")], check=True)
    print(f"{len(ICONS)} silhuetas em {OUT}")
    print("autores:", ", ".join(sorted({icon.split('/')[0] for icon in ICONS.values()})))


if __name__ == "__main__":
    main()
