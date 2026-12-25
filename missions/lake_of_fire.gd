extends RefCounted

# Paired crossings on this authored map; the interface can only identify a
# surveyed northern alternative once its matching southern crossing is gone.
const STORE := Vector2i(4, 9)
const NORTH := [Vector2i(11, 5), Vector2i(22, 6)]
const SOUTH := [Vector2i(11, 12), Vector2i(22, 13)]

const DATA := {
	"strict_tools": true, "auto_field_tools": true, "field_belt": true,
	"objective": "Накопите на складе 40 кристаллов до исчерпания воздуха. Лавовое озеро расширяется.",
	"goal": 40, "stored_crystal_goal": true, "collect_piles": true, "oxygen_seconds": 165.0, "fog": true,
	"ore": 10, "crystals": 3, "erosion_seconds": 7.0, "erosion_road_bonus": 4.0,
	"briefing": "Южные перемычки исчезнут под лавой. Для долгой добычи запитайте станцию воздуха и пробурите две северные перемычки. Энергопути помогут выиграть время на размываемом полу, но не остановят лаву.",
	"rows": [
		"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
		"S..........L..........L.........S",
		"S..####....L..........L.C.......S",
		"S.C.C.C.C..L.C.C.C.C..L....C.C..S",
		"S..........L........C.L.........S",
		"S.OC.C.C...#..C.C.C...L...C.C...S",
		"S.....O....L.......HC.#.......C.S",
		"S.....CHC..L...C..C...L.C.......S",
		"S..WW......L.C........L....C....S",
		"S...BW.O.C.L..O..O..C.L.O....C..S",
		"S.C.W.C....L..C.C.....L...C.....S",
		"S..W.W.....L......C.H.L.LLLLL...S",
		"S........EEEEELLLLLL..L.....O.C.S",
		"S..C.C.C.LLLL.......EEEEE.H.....S",
		"S....O...LLLL.C..C...LL..C...C..S",
		"S....C..CLLLL......C.LL####...O.S",
		"S..######..L..........L....C...HS",
		"S..........L..........L.........S",
		"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
	],
}
