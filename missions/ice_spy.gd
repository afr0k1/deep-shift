extends RefCounted

const DATA := {
	"field_building_return": true,
	"strict_tools": true, "auto_field_tools": true, "field_belt": true,
	"oxygen_economy": true, "reinforcements_enabled": true, "air_reference_crew": 3,
	"defense_alert_enabled": true, "field_alarm_only": true,
	"objective": "Накопите на складе 25 кристаллов. Следите за воздухом, обвалом и ледяным монстром.",
	"goal": 25, "stored_crystal_goal": true, "collect_piles": true, "classic_ice_drop": true, "classic_ice_meal": true, "oxygen_seconds": 140.0, "fog": true,
	"ore": 13, "crystals": 4, "monster_kind": "ice", "monster_delay": 24.0, "landslide_cell": Vector2i(9,7), "landslide_source": Vector2i(9,6),
	"excavation_rubble": true,
	"collapse_sources": [
		{"source": Vector2i(9,6), "target": Vector2i(9,7), "delay": 13.0, "interval": 9.0, "bursts": 2, "damage": 35},
	],
	"briefing": "Стена на севере центрального прохода осыпается. Укрепите стену (H): обвалы могут повредить соседние здания.",
	"rows": [
		"SSSSSSSSSSSSSSSSSSSSSSSSSSS",
		"S........S.......S........S",
		"S.....C..S.####..S........S",
		"S.C.C....SCC.....S........S",
		"S...OC.CHS...CC..#...O....S",
		"SO...O...S.....C.S.CC.....S",
		"S..WC..C.#..C....S...C....S",
		"S..B.......O...C.H....C...S",
		"S.W.W....S......CSO....C..S",
		"S........SH...O..S..####C.S",
		"S.C.C..O.SC..M...S..H.....S",
		"S.....C..S.C..H..S........S",
		"S.O....C#S...C.CCS..C.HC.HS",
		"S.......CS.......S..###...S",
		"S........S.......S........S",
		"SSSSSSSSSSSSSSSSSSSSSSSSSSS",
	],
}
