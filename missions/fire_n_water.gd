extends RefCounted

const DATA := {
	"objective": "Накопите на складе 35 кристаллов, пока есть воздух. Найдите сухие обходы воды и лавы.",
	"goal": 35, "stored_crystal_goal": true, "collect_piles": true, "oxygen_seconds": 180.0, "fog": true,
	"docks_footprint_enabled": true, "ore": 14, "crystals": 4, "erosion_seconds": 6.0, "erosion_road_bonus": 4.0,
	"briefing": "Вода и лава делят пещеру на три части. Южную лавовую перемычку размывает, поэтому пробейте северные переходы. По желанию спустите катер из доков: вход на дорожке, причал на воде; для победы достаточно 35 кристаллов на складе.",
	"initial_structures": [{"cell":Vector2i(2,8),"kind":"power_station"},{"cell":Vector2i(4,7),"kind":"teleport_pad"}],
	"rows": [
		"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
		"S.........~.........L..........S",
		"S.....C...~.####.H..L..........S",
		"S.C.C.....~.CC......L.CC.......S",
		"S...OC.CH.~...CC....L...C.C.O..S",
		"SO..CO....#......C..#.......C..S",
		"S...W..C..~...C.....L..C.......S",
		"S..W.W....~O.....C..L.O..C.....S",
		"S..BRRRRR.~..H....COL....H..C..S",
		"S.WW......~..C.O....L........C.S",
		"S.C.W..O..~...C.....L..C.......S",
		"S...C.....~.....C.EEEE...C.....S",
		"S.O..C.C..~~~~..C...L...###C...S",
		"S.......C.~~N~###..HL....H..C..S",
		"S.........~~~~...C..L###C.....HS",
		"S...#####.~.........L.....C..C.S",
		"S.........~.........L..........S",
		"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
	],
}
