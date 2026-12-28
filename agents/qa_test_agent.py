"""Agente 4: Análise, Validação Estrutural e Testes Automatizados de Qualidade (QA)."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


class QATestAgent(BaseAgent):
    agent_id = "qa_test_agent"
    display_name = "Agente de Análise e Testes (QA)"
    strategy_domain = "validation_integrity_and_qa"
    depends_on = (
        "map_agent",
        "quest_agent",
        "character_gear_agent",
        "combat_skill_agent",
        "economy_balance_agent",
        "narrative_lore_agent",
        "art_audio_agent",
        "progression_agent",
        "village_life_agent",
    )

    def run(self, context: AgentContext) -> AgentResult:
        checks: list[dict[str, Any]] = []
        errors: list[str] = []
        warnings: list[str] = []

        maps = context.get("maps", [])
        quests = context.get("quests", [])
        cg = context.get("characters_and_gear", {})
        combat = context.get("combat_and_monsters", {})
        lore = context.get("lore_and_dialogues", {})
        economy = context.get("economy_and_balance", {})

        map_ids = {m["id"] for m in maps}
        npc_ids = {n["id"] for m in maps for n in m["npcs"]}
        poi_ids = {p["id"] for m in maps for p in m["pois"]}
        monster_ids = {mon["id"] for mon in combat.get("monsters", [])}
        item_ids = {it["id"] for it in cg.get("equipment", [])}
        class_ids = {c["id"] for c in cg.get("classes", [])}
        quest_ids = {q["id"] for q in quests}

        def record(name: str, passed: bool, detail: str, severity: str = "error") -> None:
            checks.append({"check": name, "passed": passed, "severity": severity, "detail": detail})
            if not passed:
                if severity == "error":
                    errors.append(f"{name}: {detail}")
                else:
                    warnings.append(f"{name}: {detail}")

        # 1. Densidade anti-vazio nos mapas
        for m in maps:
            rule = m["density_rule"]
            record(
                f"map_density_pois:{m['id']}",
                len(m["pois"]) >= rule["min_pois"],
                f"{len(m['pois'])} POIs (mínimo exigido: {rule['min_pois']})",
            )
            record(
                f"map_density_npcs:{m['id']}",
                len(m["npcs"]) >= rule["min_npcs"],
                f"{len(m['npcs'])} NPCs (mínimo exigido: {rule['min_npcs']})",
            )
            record(
                f"map_empty_radius:{m['id']}",
                rule["max_empty_radius_meters"] <= 25,
                f"Raio máximo sem detalhe = {rule['max_empty_radius_meters']}m (meta <= 25m)",
                severity="warning",
            )

        # 2. Integridade dos portais
        for m in maps:
            for portal in m["portals"]:
                record(
                    f"portal_target:{m['id']}->{portal['to_map']}",
                    portal["to_map"] in map_ids,
                    f"Destino '{portal['to_map']}' existe no catálogo de mapas",
                )

        # 3. Integridade referencial das missões
        for q in quests:
            record(f"quest_map:{q['id']}", q["map_id"] in map_ids, f"map_id={q['map_id']}")
            record(f"quest_giver:{q['id']}", q["giver_npc_id"] in npc_ids, f"giver={q['giver_npc_id']}")
            record(f"quest_turnin:{q['id']}", q["turnin_npc_id"] in npc_ids, f"turnin={q['turnin_npc_id']}")
            prereq = q.get("prerequisite_quest_id")
            if prereq is not None:
                record(f"quest_prereq:{q['id']}", prereq in quest_ids, f"prereq={prereq}")
            for obj in q["objectives"]:
                if obj["kind"] == "kill":
                    record(f"quest_obj_monster:{q['id']}:{obj['target_id']}", obj["target_id"] in monster_ids, f"monstro={obj['target_id']}")
                elif obj["kind"] == "talk":
                    record(f"quest_obj_npc:{q['id']}:{obj['target_id']}", obj["target_id"] in npc_ids, f"npc={obj['target_id']}")
                elif obj["kind"] == "echo":
                    record(f"quest_obj_echo:{q['id']}", obj["target_id"] in combat.get("echoes", {}).get("places", {}), f"eco={obj['target_id']}")
                elif obj["kind"] == "skirmish":
                    grades = {"any"} | {grade["id"] for grade in combat.get("skirmish", {}).get("grades", [])}
                    record(f"quest_obj_skirmish:{q['id']}", obj["target_id"] in grades, f"dificuldade={obj['target_id']}")
                elif obj["kind"] == "escort":
                    record(f"quest_obj_escort:{q['id']}:{obj['target_id']}", obj["target_id"] in {e["id"] for m in maps for e in m.get("escorts", [])}, f"escolta={obj['target_id']}")
                elif obj["kind"] == "pastime":
                    record(f"quest_obj_pastime:{q['id']}", obj["count"] <= sum(len(m.get("pastimes", [])) for m in maps), f"{obj['count']} passatempos")
                elif obj["kind"] == "visit_poi":
                    record(f"quest_obj_poi:{q['id']}:{obj['target_id']}", obj["target_id"] in poi_ids, f"poi={obj['target_id']}")
            for material_id in q["rewards"].get("materials", {}):
                record(f"quest_reward_material:{q['id']}:{material_id}", material_id in {m["id"] for m in economy.get("materials", [])}, f"material={material_id}")
            for item_id in q["rewards"].get("items", []):
                record(f"quest_reward_item:{q['id']}:{item_id}", item_id in item_ids, f"item={item_id}")

        # 4. Integridade de classes, armas iniciais, asas e skills
        for c in cg.get("classes", []):
            record(f"class_weapon:{c['id']}", c["starting_weapon"] in item_ids, f"arma={c['starting_weapon']}")
            record(f"class_wings:{c['id']}", c["signature_wings"] in item_ids, f"asas={c['signature_wings']}")
            class_skills = [s for s in combat.get("skills", []) if s["class_id"] == c["id"]]
            record(f"class_skills_count:{c['id']}", len(class_skills) == 4, f"{len(class_skills)} skills cadastradas (esperado 4)")
            own_passives = [p for p in combat.get("passives", []) if p["class_id"] == c["id"]]
            record(f"class_passive:{c['id']}", len(own_passives) == 1 and all(len(p["values"]) == len(p["levels"]) == len(p["notes"]) for p in own_passives), "Uma passiva, com um valor por grau")

        for s in combat.get("skills", []):
            record(f"skill_class_valid:{s['id']}", s["class_id"] in class_ids, f"class_id={s['class_id']}")

        # Itens únicos e conjuntos precisam apontar para uma skill da própria classe.
        skill_class = {s["id"]: s["class_id"] for s in combat.get("skills", [])}
        linked = [(it["id"], it["unique"]["skill"], it["class_id"]) for it in cg.get("equipment", []) if "unique" in it]
        linked += [(group["id"], group["four"]["skill"], group["class_id"]) for group in cg.get("sets", [])]
        wrong_links = [owner for owner, skill, class_id in linked if skill_class.get(skill) != class_id]
        record(
            "gear_skill_links",
            bool(linked) and not wrong_links,
            f"{len(linked)} itens únicos e conjuntos mudam uma skill da própria classe" if not wrong_links else f"Skill de outra classe: {wrong_links}",
        )
        slots = {it["slot"] for it in cg.get("equipment", [])}
        lost_slots = [mon["id"] for mon in combat.get("monsters", []) if mon["tier"] != "boss" and mon.get("typical_slot") not in slots]
        record("monster_typical_slots", not lost_slots, "Toda espécie tem a sua peça típica" if not lost_slots else f"Sem peça típica: {lost_slots}")

        # 5. Cobertura de diálogos para todos os NPCs
        dialogues = lore.get("npc_dialogues", {})
        missing_dialogues = sorted(npc_ids - set(dialogues.keys()))
        record(
            "lore_npc_dialogue_coverage",
            len(missing_dialogues) == 0,
            "Todos os NPCs possuem diálogo" if not missing_dialogues else f"Faltam diálogos para: {missing_dialogues}",
        )

        orphan_responses = sorted(
            f"{npc_id}:{choice}"
            for npc_id, dialogue in dialogues.items()
            for choice in dialogue.get("responses", {})
            if choice not in dialogue["choices"]
        )
        record(
            "lore_responses_match_choices",
            not orphan_responses,
            "Toda resposta pertence a uma opção" if not orphan_responses else f"Respostas sem opção: {orphan_responses}",
        )

        # 6. Validação da economia
        xp_curve = economy.get("xp_curve", [])
        monotonic = all(xp_curve[i]["xp_to_next"] < xp_curve[i + 1]["xp_to_next"] for i in range(len(xp_curve) - 1))
        record("economy_xp_monotonic", monotonic and len(xp_curve) == int(context.get("progression", {}).get("max_level", 0)), f"Curva estritamente crescente com {len(xp_curve)} níveis")

        material_ids = {m["id"] for m in economy.get("materials", [])}
        used_materials = {i for row in economy.get("upgrade_table", []) for option in row["material_options"] for i in option}
        dropped_materials = {i for table in economy.get("drop_tables", {}).values() for i in table.get("material_chances", {})}
        lost = sorted((used_materials | dropped_materials) - material_ids | (used_materials - dropped_materials))
        progression = context.get("progression", {})
        skill_ids = {sk["id"] for sk in combat.get("skills", [])}
        without_milestone = sorted(skill_ids - set(progression.get("skills", {}).get("list", {})))
        record(
            "progression_skill_milestones",
            bool(skill_ids) and not without_milestone,
            "Toda skill tem um marco" if not without_milestone else f"Skills sem marco: {without_milestone}",
        )
        lost_titles = sorted(t["id"] for t in progression.get("titles", []) if t["kind"] == "kill" and t["target"] not in monster_ids)
        reachable = all(t["count"] <= len(poi_ids) for t in progression.get("titles", []) if t["kind"] == "pois") and all(
            t["count"] <= len(quest_ids) for t in progression.get("titles", []) if t["kind"] == "quests")
        record(
            "progression_titles_reachable",
            bool(progression.get("titles")) and not lost_titles and reachable,
            "Todo título pode ser conquistado" if not lost_titles and reachable else f"Títulos impossíveis: {lost_titles}",
        )
        record(
            "progression_oaths",
            set(progression.get("oaths", {}).get("classes", {})) == class_ids,
            "Cada classe tem os seus juramentos",
        )
        village = context.get("village_life", {})
        sizes = {m["id"]: m["size_meters"] for m in maps}
        astray = []
        for map_id, life in village.items():
            names = {person["name"] for person in life["villagers"]}
            half = max(sizes[map_id].values()) / 2
            for person in life["villagers"]:
                if not person["lines"] or not (person["stops"] or person.get("follows") in names):
                    astray.append(person["name"])
                astray += [person["name"] for stop in person["stops"] if max(map(abs, stop["at"])) > half]
            astray += [group["kind"] for group in life["critters"] if group.get("follows") and group["follows"] not in names]
        record(
            "village_life_routines",
            set(village) == map_ids and not astray,
            "Todo morador tem fala e rotina dentro do mapa" if not astray else f"Rotinas com problema: {astray}",
        )
        record(
            "economy_forge_materials",
            bool(used_materials) and not lost,
            "Todo material da forja existe e cai de algum monstro" if not lost else f"Materiais sem cadastro ou sem origem: {lost}",
        )

        # 7. Validação de spawns
        for m in maps:
            for sp in m["spawn_zones"]:
                record(f"spawn_monster_valid:{m['id']}:{sp['monster_id']}", sp["monster_id"] in monster_ids, f"monstro={sp['monster_id']}")

            for summon in m.get("summons", []):
                record(f"summon_valid:{m['id']}:{summon['monster_id']}", summon["monster_id"] in monster_ids and summon["quest"] in quest_ids, f"chefe={summon['monster_id']}, missão={summon['quest']}")
            for zone in m["spawn_zones"] + m["portals"]:
                if "needs_quest" in zone:
                    target = zone.get("monster_id", zone.get("to_map"))
                    record(f"needs_quest:{m['id']}:{target}", zone["needs_quest"] in quest_ids, f"missão={zone['needs_quest']}")
            for site in m.get("skirmishes", []):
                known = set(site["monsters"] + [site["captain"]]) <= monster_ids and site["poi"] in poi_ids and site["kind"] in ("waves", "hold", "hunt")
                record(f"skirmish_valid:{m['id']}:{site['id']}", known, f"inimigos={site['monsters']}, capitão={site['captain']}")
            for escort in m.get("escorts", []):
                fights = escort["ambushes"]
                known = {monster for fight in fights for monster in fight["monsters"]} <= monster_ids and escort["quest"] in quest_ids
                known = known and all(0 < fight["at"] < len(escort["route"]) for fight in fights) and all(int(step) < len(escort["route"]) for step in escort["lines"])
                record(f"escort_valid:{m['id']}:{escort['id']}", known and escort["npc"] in npc_ids | {""}, f"{len(escort['route'])} pontos e {len(fights)} emboscadas")
            for npc in m["npcs"]:
                gates = {npc[key] for key in ("needs_quest", "until_quest") if key in npc}
                record(f"npc_gate:{m['id']}:{npc['id']}", gates <= quest_ids, f"missões={sorted(gates)}") if gates else None
        skirmish = combat.get("skirmish", {})
        gates = [grade["needs_quest"] for grade in skirmish.get("grades", []) if "needs_quest" in grade]
        record("skirmish_grades", len(skirmish.get("grades", [])) >= 3 and set(gates) <= quest_ids, f"{len(skirmish.get('grades', []))} dificuldades de combate")
        places = combat.get("echoes", {}).get("places", {})
        record("echo_places", set(places) <= map_ids and {place["quest"] for place in places.values()} <= quest_ids, f"Ecos em {sorted(places)}")
        shop = economy.get("hour_shop", [])
        lost_offers = [offer["id"] for offer in shop if offer["kind"] == "material" and offer["target"] not in material_ids]
        record("hour_shop_offers", bool(shop) and not lost_offers and all(offer["cost"] > 0 for offer in shop), f"{len(shop)} trocas por Fragmentos de Hora")

        dew = economy.get("dew_shop", [])
        mounts = {mount["id"] for mount in economy.get("mounts", [])}
        lost_dew = [offer["id"] for offer in dew if offer["kind"] == "material" and offer["target"] not in material_ids or offer["kind"] == "mount" and offer["target"] not in mounts]
        record("dew_shop_offers", bool(dew) and not lost_dew and all(offer["cost"] > 0 for offer in dew), f"{len(dew)} trocas por Gotas do Orvalho")

        # Todo alvo de caça precisa existir em algum lugar.
        found = {zone["monster_id"] for m in maps for zone in m["spawn_zones"] + m.get("summons", []) + m.get("world_bosses", [])}
        nowhere = sorted({obj["target_id"] for q in quests for obj in q["objectives"] if obj["kind"] == "kill"} - found)
        record("quest_targets_on_maps", not nowhere, "Todo alvo de missão aparece em um mapa" if not nowhere else f"Alvos sem lugar: {nowhere}")

        passed_count = sum(1 for c in checks if c["passed"])
        report = {
            "total_checks": len(checks),
            "passed": passed_count,
            "failed_errors": len(errors),
            "failed_warnings": len(warnings),
            "status": "PASS" if len(errors) == 0 else "FAIL",
            "errors": errors,
            "warnings": warnings,
            "checks": checks,
        }

        path = self.save_json(context, "qa_report.json", report)
        context.register("qa_report", report)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="qa_report",
            data=report,
            files_written=[path],
            summary=f"QA {report['status']}: {passed_count}/{len(checks)} verificações aprovadas ({len(errors)} erros, {len(warnings)} avisos).",
            warnings=warnings,
            errors=errors,
        )
