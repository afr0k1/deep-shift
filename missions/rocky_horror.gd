extends RefCounted

const FIELD_NOTE:=" Секции можно тянуть цепочкой от здания: оставляйте между ними не более одной свободной клетки по прямой. Сначала дождитесь доставки предыдущей секции."
# Author-made eastern reserve: the ten former single wall crystals now lie on
# the cavern floor. Neither the quantity in the mine nor the initial bank changes.
const FLOOR_CACHE:=[{"cell":Vector2i(26,6),"crystal":2},{"cell":Vector2i(28,7),"crystal":3},{"cell":Vector2i(30,8),"crystal":2},{"cell":Vector2i(32,6),"crystal":3}]
# Original PC reports a patrol in the discovered crystal cavern. These
# positions belong to this authored cave, not a reconstruction of its map.
const PATROL_DENS:=[Vector2i(25,4),Vector2i(27,9),Vector2i(30,2),Vector2i(31,5),Vector2i(32,10)]
static func patrol_visible(cells:Dictionary,seen:Dictionary)->bool:
	return PATROL_DENS.all(func(den):return cells.get(den) in ["floor","rubble"] and seen.has(den)) and [Vector2i(23,7),Vector2i(23,14)].any(func(p):return cells.get(p) in ["floor","rubble"])
static func valid_patrol(state:Dictionary)->bool:
	if not state.get("monsters") is Array or not state.get("resource_priority") is Dictionary or not state.get("revealed") is Dictionary or not state.get("cells") is Dictionary:return false
	var found=state.resource_priority.get("finale_cavern_patrol")
	var locals:Array=state.monsters.filter(func(m):return m is Dictionary and m.get("den") in PATROL_DENS)
	if not state.resource_priority.has("finale_cavern_patrol"):return locals.is_empty()
	if not found is bool or not is_same(state.resource_priority.get("finale_crew_port"),true) or not state.fog_enabled or found!=patrol_visible(state.cells,state.revealed) or locals.size()!=(PATROL_DENS.size() if found else 0):return false
	if found:
		for den in PATROL_DENS:
			if locals.filter(func(m):return m.get("den")==den and m.get("kind")=="rock" and not m.has("emerge_wall")).size()!=1:return false
	return true

static func visible_cache_stock(sim)->int:
	var count:=0
	for pile in FLOOR_CACHE:
		if not sim.fog_enabled or sim.revealed.has(pile.cell):count+=int(sim.piles.get(pile.cell,{}).get("crystal",0))
	return count

const DATA := {
	"field_building_return": true,
	"initial_piles":FLOOR_CACHE, "finale_cavern_patrol":true,
	"vehicle_parking":true, "finale_truck_fleet":true, "reinforcements_enabled":true, "finale_crew_port":true,
	"field_fence_kit": true, "fence_spans":true,
	"strict_tools": true, "auto_field_tools": true, "field_belt": true,
	"defense_alert_enabled": true, "field_defense": true, "field_pusher": true, "field_guard_duty": true, "field_light_guard":true,
	"objective": "Накопите на складе 50 энергокристаллов.",
	"goal": 50, "stored_crystal_goal": true, "collect_piles": true, "fog": true, "ore": 10, "crystals": 4, "monster_delay": 24.0, "classic_rock_meal": true, "rock_wall_emergence": true, "classic_road_stamp": true, "classic_all_rock_stamps": true,
	"briefing": "Каменные монстры уносят открытые кристаллы. Запитанная ограда в северном проходе защитит добычу. Укрепление стен перекрывает выход новых монстров. Каменные монстры разбивают обычные энерготропы. Ставьте ограду до первого набега; после набега стройте дорожки, когда враги отступят за северный проход. Если потеряете много кристаллов, запаса может не хватить. Для победы нужно 50 на складе. Отгонять всех монстров необязательно."+FIELD_NOTE,
	"rows": [
		"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
		"SS.....S...S...........S..........S",
		"SS.MMM.S...S...........S.#........S",
		"SS.....SC..S.C.C..C.C..S...#.#....S",
		"SSSS.SSS...S.*..*....C.S..........S",
		"S.OC.CCCC..S..C.C.C.*..S..#.#.....S",
		"S..*.*O....#........HC.S......#...S",
		"S.C...CC.C.S...C..C....H.#........S",
		"S..W...WC..S.C.........S....#.....S",
		"S...BW.O.CCS..O..O...C.SO.....#...S",
		"S.C.W.C....S..C.C......S..#.......S",
		"S..W.W.....S.......C.H.S#####.....S",
		"S........##S#.######..#S#...O.*.C.S",
		"S..C.C.C.##S#.........#S#..H......S",
		"S....O.....#..C..C.....#.C...C.**.S",
		"S....C..C..S........C..S###...O...S",
		"S........##S#.........#S#..C...C.HS",
		"S.####C..##S#......C..#S#C....C...S",
		"S..........S...........S..........S",
		"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
	],
}
