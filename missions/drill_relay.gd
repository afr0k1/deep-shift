extends RefCounted
## Original-inspired Dirt relay; authored layout and separately calibrated vehicle timings.
const ID := "drill-relay"
const BASE := Vector2i(1,5)
const START := Vector2i(2,5)
const FACES := [Vector2i(4,5),Vector2i(8,5),Vector2i(12,5)]
const VEHICLES := ["small_digger","granite_grinder","chrome_crusher"]
const GRINDER := Vector2i(6,5)
const CRUSHER := Vector2i(10,5)
const EXIT := Vector2i(13,5)
const CRYSTAL := Vector2i(15,5)
const ROWS := [
	"SSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSS",
	"S...S...S...S...S",
	"S...S...S...S...S",
	"SBW.D...D...D...S",
	"S...S...S...S...S",
	"S...S...S...S...S",
	"SSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSS",
]
const DATA := {
	"drill_relay": true, "rows": ROWS, "goal": 1, "fog": true, "collect_piles": true, "auto_collect": false,
	"allowed_modes": ["dig","collect"],
	"starting_vehicle": "small_digger",
	"parked_vehicles": [{"cell":GRINDER,"kind":"granite_grinder"},{"cell":CRUSHER,"kind":"chrome_crusher"}],
	"initial_piles": [{"cell":CRYSTAL,"crystal":1}],
	"objective": "Пробурите три стены разными машинами и доставьте кристалл на склад.",
	"briefing": "Один водитель, три грунтовые стены. Пробурите первую на Small Digger, выйдите и пересядьте в Granite Grinder. За второй стеной ждёт Chrome Crusher.",
}

const CLASSIC_HAND_FACE := Vector2i(4,5)
const CLASSIC_FACES := [Vector2i(8,5),Vector2i(12,5),Vector2i(16,5)]
const CLASSIC_DIGGER := Vector2i(6,5)
const CLASSIC_GRINDER := Vector2i(10,5)
const CLASSIC_CRUSHER := Vector2i(14,5)
const CLASSIC_EXIT := Vector2i(17,5)
const CLASSIC_CRYSTAL := Vector2i(19,5)
const CLASSIC_ROWS := [
	"SSSSSSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSSSSSS",
	"S...S...S...S...S...S",
	"S...S...S...S...S...S",
	"SBW.D...D...D...D...S",
	"S...S...S...S...S...S",
	"S...S...S...S...S...S",
	"SSSSSSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSSSSSS",
	"SSSSSSSSSSSSSSSSSSSSS",
]
const CLASSIC_DATA := {
	"drill_relay": true, "classic_drill_relay": true, "rows": CLASSIC_ROWS,
	"goal": 1, "fog": true, "collect_piles": true, "auto_collect": false,
	"allowed_modes": ["dig","collect"],
	"parked_vehicles": [{"cell":CLASSIC_DIGGER,"kind":"small_digger"},{"cell":CLASSIC_GRINDER,"kind":"granite_grinder"},{"cell":CLASSIC_CRUSHER,"kind":"chrome_crusher"}],
	"initial_piles": [{"cell":CLASSIC_CRYSTAL,"crystal":1}],
	"objective": "Сравните ручной бур и три машины. После последней стены доставьте кристалл.",
	"briefing": "Одного шахтёра отправьте бурить грунт вручную. За первой стеной его ждёт Small Digger, дальше Granite Grinder и Chrome Crusher. Технику покупать не нужно.",
}

static func valid_state(state: Dictionary, classic := false) -> bool:
	var rows:Array=CLASSIC_ROWS if classic else ROWS
	if state.width != rows[0].length() or state.height != rows.size() or state.base != BASE \
			or state.workers.size() != 1 or state.allowed_modes != ["dig","collect"] \
			or not state.fog_enabled or not state.vehicle_parking or not state.collect_piles or state.goal != 1:
		return false
	for y in rows.size():
		for x in rows[y].length():
			var c := Vector2i(x,y)
			match rows[y][x]:
				"S": if state.cells.get(c) != "solid_rock": return false
				"B": if state.cells.get(c) != "base": return false
				"D": if state.cells.get(c) not in ["dirt","floor","rubble"]: return false
				_: if state.cells.get(c) != "floor": return false
	var pilot = state.workers[0]
	if not pilot is Dictionary or not ["","small_digger","granite_grinder","chrome_crusher"].has(pilot.get("vehicle")) or ((not classic or not pilot.vehicle.is_empty()) and pilot.get("driver")!=true):
		return false
	for kind in VEHICLES:
		var aboard: int = int(pilot.vehicle == kind)
		for p in state.parked_vehicles:
			var rig = state.parked_vehicles[p]
			if rig is Dictionary and rig.get("kind") == kind:
				if rig.get("upgraded") or rig.has("vehicle_paid_crystals"):
					return false
				aboard += 1
		if aboard != 1:
			return false
	return state.parked_vehicles.size() == (3 if pilot.vehicle.is_empty() else 2)

static func chrome_parked_cell(point:Vector2i,cells:Dictionary,classic:=false)->bool:
	var spawn:=CLASSIC_CRUSHER if classic else CRUSHER
	var exit:=CLASSIC_EXIT if classic else EXIT
	var wall:Vector2i=CLASSIC_FACES[2] if classic else FACES[2]
	return (point==spawn and cells.get(point)=="floor") or (point==exit and cells.get(point)=="floor" and cells.get(wall)!="dirt")
