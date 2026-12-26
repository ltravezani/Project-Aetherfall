"""Agente Extra 4: Direção de Arte Semi-Anime, Shaders, Paletas e Áudio."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


class ArtAudioAgent(BaseAgent):
    agent_id = "art_audio_agent"
    display_name = "Agente de Direção de Arte e Áudio"
    strategy_domain = "visual_style_shaders_and_audio"
    depends_on = ("map_agent",)

    def run(self, context: AgentContext) -> AgentResult:
        style_guide: dict[str, Any] = {
            "visual_pillar": "Semi-Anime Stylized Fantasy (entre Aura Kingdom e Torchlight II, sem chibi exagerado e sem hiper-realismo)",
            "shader_recipe": {
                "characters": "Flexible Toon Shader (3 bandas suaves de sombra + rim light sutil + outline inverted-hull 0.008–0.015)",
                "environments": "StandardMaterial3D / hand-painted estilizado sem outline preto pesado (mantém foco nos personagens)",
                "vfx_upgrades": "Shader aditivo fresnel + GPUParticles3D escalonando com +7/+9/+11/+13/+15",
                "post_processing": "ACES Filmic Tonemap, Glow suave (threshold 0.92), Adjustment leve de saturação (1.08)",
            },
            "biome_palettes": {
                "golden_meadows_castle": {
                    "primary": "#6BBF59",
                    "secondary": "#E8D2A6",
                    "accent": "#F5A623",
                    "shadow_tint": "#3B4A6B",
                    "audio_mood": "Orquestra leve com flauta, harpa e brisa de campo",
                },
                "luminous_emerald_forest": {
                    "primary": "#2D8A68",
                    "secondary": "#7CE0C3",
                    "accent": "#FFD166",
                    "shadow_tint": "#1D3557",
                    "audio_mood": "Harpa élfica, sinos suaves e riacho ao fundo",
                },
                "azure_snow_mountains": {
                    "primary": "#DCEEFF",
                    "secondary": "#6FA8DC",
                    "accent": "#FF7F3F",
                    "shadow_tint": "#2B3A67",
                    "audio_mood": "Coral etéreo, vento gelado e crepitar dos braseiros",
                },
                "obsidian_volcanic_ruins": {
                    "primary": "#2D2936",
                    "secondary": "#8E44AD",
                    "accent": "#FF5722",
                    "shadow_tint": "#15111C",
                    "audio_mood": "Percussão épica grave, correntes e brasas",
                },
            },
            "recommended_asset_sources": [
                {"name": "Quaternius (CC0)", "use": "Vilarejos, props medievais, natureza estilizada, personagens base", "url": "https://quaternius.com"},
                {"name": "KayKit (CC0)", "use": "Dungeon modular, armas, aventureiros, animações base", "url": "https://kaylousberg.itch.io"},
                {"name": "VRoid Studio (Grátis)", "use": "Personagens principais/NPCs semi-anime exportados em .vrm", "url": "https://vroid.com/en/studio"},
                {"name": "Mixamo (Grátis)", "use": "Auto-rigging e animações de combate/corrida/magia", "url": "https://www.mixamo.com"},
                {"name": "Game-Icons.net (CC BY 3.0)", "use": "Ícones vetoriais SVG de skills, armas, poções e armaduras", "url": "https://game-icons.net"},
                {"name": "Kenney UI & Audio (CC0)", "use": "Painéis de UI, botões, cliques e SFX básicos", "url": "https://kenney.nl/assets"},
                {"name": "GodotShaders.com", "use": "Shaders toon/anime, água estilizada, aura e outline", "url": "https://godotshaders.com"},
            ],
        }

        path = self.save_json(context, "art_and_audio_guide.json", style_guide)
        context.register("art_and_audio_guide", style_guide)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="art_and_audio_guide",
            data=style_guide,
            files_written=[path],
            summary=f"Guia visual semi-anime com {len(style_guide['biome_palettes'])} paletas de bioma e {len(style_guide['recommended_asset_sources'])} fontes verificadas.",
        )
