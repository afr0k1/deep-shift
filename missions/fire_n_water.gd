extends RefCounted

const SHORE_PRIMARY_NOTE := " Когда перевозки закончены, выберите построенный склад на новом берегу и назначьте его главным. Старый склад уйдёт без материалов; люди и общий запас останутся в шахте."
const SHORE_DOCK_RETURN := " Оплаченные доки тоже можно разобрать, но не пока за ними числится катер. Сначала верните судно у свободного причала; его кристаллы и материалы доков забираются с разных мест."
const SHORE_CREW_RETURN := " Свободных шахтёров со старого берега можно по одному вернуть на корабль. Это не перенос на другой берег: пополнение там отдельно вызывает новый склад. Моряк у своего катера остаётся на месте."
const SHORE_AIR_RETURN := " Построив и запитав станцию воздуха на новом берегу, можно вернуть старую станцию на корабль. Соберите оставшиеся материалы: после доставки в склад они доступны и на другом берегу."
const SHORE_GRADE_NOTE := " Не каждый участок у воды годится под фундамент: на неровном берегу поищите рядом ровный пол."
const SHORE_AIR_SUPPLY := " На отрезанном берегу станция воздуха заработает, только когда люди принесут все материалы из местного склада или с пола."
const PATCH_NOTE := " Для ремонта трещин шахтёры возьмут две единицы руды в достижимом складе, в том числе на новом берегу."
const SHORE_CREW_NOTE := " Чтобы вызвать пополнение именно на новый берег, выберите построенный там склад и освободите его вход. Больше людей расходуют больше воздуха."

const DATA := {
	"field_building_return": true,
	"reinforcements_enabled": true, "shore_port": true, "oxygen_economy": true, "air_reference_crew": 6,
	"field_site_supply": true, "paid_air_salvage": true, "voluntary_evacuation":true, "shore_dock_return":true, "primary_relocation":true, "erosion_patch": true, "shore_patch_supply": true, "shore_road_material": true, "uneven_shore": true, "shore_field_store": true, "strict_tools": true, "auto_field_tools": true, "field_belt": true,
	"objective": "Накопите на складе 35 кристаллов, пока есть воздух. Найдите сухие обходы воды и лавы.",
	"goal": 35, "stored_crystal_goal": true, "collect_piles": true, "oxygen_seconds": 180.0, "fog": true,
	"docks_footprint_enabled": true, "ore": 14, "crystals": 4, "erosion_seconds": 6.0, "erosion_road_bonus": 4.0,
	"briefing": "Вода и лава делят пещеру на три части. Южную лавовую перемычку размывает, поэтому пробейте северные переходы. Можно спустить катер из доков, вручную высадить моряка и поставить бесплатный склад на другом берегу. Если оставить катер в автоматическом режиме, моряк займётся спасением. Для победы нужны 35 кристаллов на складе."+SHORE_CREW_NOTE+PATCH_NOTE+SHORE_AIR_SUPPLY+SHORE_AIR_RETURN+SHORE_CREW_RETURN+SHORE_DOCK_RETURN+SHORE_PRIMARY_NOTE+SHORE_GRADE_NOTE,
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
