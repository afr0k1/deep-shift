extends RefCounted

const PcTempo := preload("res://game/pc_tempo.gd")

# PC campaign order (tiers are not prerequisites). The maps below are original
# reconstructions for validating rules, not copied layouts or exact ports.
const CAMPAIGN_TIERS = [
	["Driller Night!"],
	["The Path To Power", "Rubble Trouble!"],
	["A Breath Of Fresh Air", "It's A Hold Up", "Explosive Action"],
	["Search 'n' Rescue", "Breathless"],
	["Frozen Frenzy"],
	["Erode Works", "Water Lot Of Fun"],
	["Water Works", "Rock Hard", "Don't Panic!"],
	["Ice Spy", "Split Down The Middle"],
	["Lava Laughter"],
	["Oresome!", "Fire 'n' Water"],
	["Run The Gauntlet", "Air Raiders", "Lake Of Fire"],
	["Back To Basics", "Hot Stuff"],
	["Rocky Horror"],
]
const TRAINING = ["Управление отрядом", "Породы и бурение", "Строительство базы",
	"Перемещение техники", "Взрывные работы", "Продвинутые здания",
	"Механизированное бурение", "Защита базы"]
const PREREQUISITES_BY_TIER := [
	[], ["m01"], ["m02","m03"], ["m04","m05","m06"], ["m07","m08"],
	["m09"], ["m10","m11"], ["m13","m14"], ["m15","m16"], ["m17"],
	["m18","m19"], ["m20","m21","m22"], ["m23"],
]

const PATH_TO_POWER_GATE := Vector2i(13,2)
const PATH_TO_POWER_RESERVE := Vector2i(16,3)

const WATER_LOT_FAR_DOCK := Vector2i(12,5)

const DrillRelay := preload("res://missions/drill_relay.gd")
const LEGACY_T07 := {
		"objective": "Запитайте телеплощадку. Добудьте кристалл за твёрдой стеной на Granite Grinder.",
		"goal": 1, "require_vehicle": true, "required_vehicle_kind": "granite_grinder",
		"crystals": 5, "ore": 11,
		"parked_vehicles": [{"cell": Vector2i(9,13), "kind": "small_digger"}],
		"briefing": "Необязательно: сравните ручной бур и учебный Small Digger на двух одинаковых грунтовых стенах южного штрека. Для основной цели закажите Granite Grinder (8 → запитанная телеплощадка).",
		"rows": ["SSSSSSSSSSSSSSSSSSSS", "SSS###.O##.#S....CSS", "SS.#O.##....S..SSSSS",
				"S#.#........S...C##S", "S..C........S....O.S", "S.S#RR......S.....#S",
				"S.S.R..W..RRHHHCC..S", "S...R.BRRWR.S....C.S", "S##.RRRWRRR.SO.H...S",
				"SLLLLLL.....S..H..#S", "SSLLLLLL#..OS...S#SS", "SSS.#LLL#.##S...#SSS",
				"SSSSSSSSSDSSSSSSSSSS", "SSSSSSSS...SSSSSSSSS", "SSSSSSSSSDSSSSSSSSSS",
				"SSSSSSSS...SSSSSSSSS", "SSSSSSSSSSSSSSSSSSSS"],
	}

const PLAYABLE = {
	"m01": {
		"objective": "Откройте проход к складу и накопите 5 кристаллов.",
		"collect_piles": true, "goal": 5, "stored_crystal_goal": true, "strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"fog": true, "classic_spider_slip": true, "spider_cell": Vector2i(4,3), "reinforcements_enabled": true, "allowed_modes": ["dig", "collect", "request_reinforcement"],
		"briefing": "Склад к северу. Найдите рыхлую породу и пробурите её.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSS",
				"S...B....SSS.......LLS",
				"S..C...O...#...C.....S",
				"SS......C..S......C..S",
				"SSSS#SSSSSSS.O.......S",
				"S..W.W.W...S....C.S..S",
				"S......O...S..LL.OS.CS",
				"S...C...SS.S...L..S..S",
				"S.......LL.SSSSSSSS#SS",
				"S.L.....SL.S...C.....S",
				"S.LLLL.....S.......C.S",
				"S....LL....SS.LL..O..S",
				"SSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m02": {
		"share_builder_with_collection": true, "strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Улучшите склад, проложите путь, постройте и улучшите телеплощадку. Затем подключите электростанцию.",
		"collect_piles": true, "goal": 0, "ore": 30, "classic_building_return": true, "classic_power": true, "staged_build": true, "construction_barrier_delivery": true, "require_building": "power_station", "require_road": true,
		"reinforcements_enabled": true, "allowed_modes": ["dig", "road", "power_station", "teleport_pad", "upgrade", "collect", "request_reinforcement"],
		"fog": true, "survey_seams": [PATH_TO_POWER_GATE], "excavation_deposits":[PATH_TO_POWER_GATE],
		"initial_piles": [{"cell": Vector2i(4,3), "ore": 8}, {"cell": PATH_TO_POWER_RESERVE, "ore": 12, "crystal": 2}],
		"field_intro": "Цель: запитать электростанцию.",
		"briefing": "От склада проложите энергопуть к телеплощадке. Улучшите её и продлите путь к месту для станции. Соберите руду и 2 кристалла. Если не хватит запасов, ищите рыхлую стену на востоке.",
		"rows": ["SSSSSSSSSSSSSSSSSSS", "S..OO.C.O....S...SS", "S............#....S",
				"S.W........#.S....S", "S.BW....C..H.S...LS", "S.W.......#O.S...SS",
				"S.......L....SSSSSS", "S....CO.L...CSSSSSS", "SSSSSSSSSSSSSSSSSSS"],
	},
	"m03": {
		"objective": "Накопите на складе 5 кристаллов.",
		"goal": 5, "stored_crystal_goal": true, "reinforcements_enabled": true, "allowed_modes": ["dig", "reinforce", "request_reinforcement"], "landslide_cell": Vector2i(6,4),
		"landslide_source": Vector2i(6,3), "excavation_rubble": true, "strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"collapse_sources": [{"source": Vector2i(6,3), "target": Vector2i(6,4), "delay": 3.6, "interval": 7.0, "bursts": 2}],
		"briefing": "Коридор осыпается, а щебень замедляет носильщиков. Можно укрепить стену или расчистить завал, но для победы достаточно запаса в пять кристаллов.",
		"rows": ["SSSSSSSSSSSSSSS", "S....SS...C...S", "S.W..SS.O.....S",
				"S.B..S#.C...C.S", "S.W..........CS", "S....SS....O..S",
				"S.W..SS.C.....S", "S..C.SS.......S", "SSSSSSSSSSSSSSS"],
	},
	"m04": {
		"objective": "Подключите станцию жизнеобеспечения, пока не закончился воздух.",
		"goal": 0, "strict_tools": true, "auto_field_tools": true, "field_belt": true, "classic_building_return": true, "collect_piles": true, "oxygen_seconds": 85.0, "oxygen_economy": true, "reinforcements_enabled": true, "voluntary_evacuation": true, "require_building": "support_station", "staged_build": true,
		"ore": 5, "crystals": 2, "briefing": "Постройте электростанцию, затем станцию жизнеобеспечения. Шахтёры доставят материалы со склада. Добыча не нужна. С подкреплением воздух будет убывать быстрее.",
		"rows": ["SSSSSSSSSSSSSS", "S..O...#C....S", "S.W....#..C..S",
				"S.B....#.....S", "S.W....#...C.S", "S......#.....S",
				"S..C...#..O..S", "SSSSSSSSSSSSSS"],
	},
	"m05": {
		"objective": "Доставьте 5 кристаллов. Укрепляйте стены, чтобы остановить осыпи.",
		"goal": 5, "fog": true, "allowed_modes": ["dig", "reinforce"],
		"shield_enabled": true,
		"ceiling_hazards": [{"target": Vector2i(6,7), "support": Vector2i(6,6), "delay": 7.0, "warning": 4.0, "damage": 25}],
		"collapse_sources": [{"source":Vector2i(6,6), "target":Vector2i(5,6), "delay":12.0, "interval":9.0, "bursts":3}],
		"briefing": "Твёрдая стена у штаба осыпается несколько раз, а пыль предупреждает о провале потолка. Укрепите стену заранее или направьте людей в обход. Для добычи вскройте мягкие перемычки к дальним галереям.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSS",
				"S.......S......S......S",
				"S.....O.S......S.LLLLLS",
				"S.......S..C...S.....LS",
				"S.......S......#..C..LS",
				"S.......SSSS#SSS......S",
				"S.....H.S......S....C.S",
				"S.W.....#......S......S",
				"S.BWC...S...C..S......S",
				"S.W.....S......S......S",
				"S.......S..O...SSS#SSSS",
				"S.......#......S......S",
				"S.......S....C.#....C.S",
				"S.......S......S.C....S",
				"S.......S......S......S",
				"SSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m06": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Обучите подрывника и водителя. Верните найденный Small Digger к штабу.",
		"goal": 0, "require_blast": true, "recover_cell": Vector2i(10,3), "recover_to_base": true,
		"strict_explosives_training": true, "strict_driver": true, "collect_piles": true, "staged_build": true,
		"reinforcements_enabled": true, "allowed_modes": ["dig", "dynamite", "collect", "upgrade", "train_explosives", "support_station", "train_driver", "request_reinforcement"], "fog": true,
		"initial_structures": [{"cell": Vector2i(1,3), "kind": "power_station"}],
		"initial_piles": [{"cell": Vector2i(3,3), "ore": 20}, {"cell": Vector2i(2,4), "crystal": 2}],
		"briefing": "У склада лежат материалы, электростанция уже подключена. Улучшите склад (7) и обучите подрывника. Вскройте твёрдую стену (9). Постройте станцию воздуха рядом со складом и обучите водителя: только он отведёт найденный Small Digger к штабу.",
		"rows": ["SSSSSSSSSSSSS", "S...#..S....S", "S.W.#..S....S", "S.B.#..H....S",
				"S.W.#..S...CS", "S...#..S....S", "SSSSSSSSSSSSS"],
	},
	"m07": preload("res://missions/search_n_rescue.gd").DATA,
	"m08": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Вскройте три отсека и найдите троих шахтёров до исчерпания воздуха.",
		"goal": 0, "rescue_goal": 3, "staged_build": true, "oxygen_seconds": 82.0, "fog": true, "ore": 5, "crystals": 2,
		"briefing": "Трое пропавших находятся в разных отсеках. Можно быстро вскрыть проходы либо потратить стартовый запас на электростанцию и жизнеобеспечение.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSS",
				"S......S.......S...LLLL.S",
				"S......S.......S........S",
				"S......S....N..S.....S..S",
				"S......#.......S.....S..S",
				"S......SSS#SSHS#.C...S..S",
				"S......S.......S.....S..S",
				"S..W...S.......SSS#SSSSHS",
				"S..BW..#...C...S.....S..S",
				"S..W...S.......S.....S..S",
				"S......S.......#.....#..S",
				"S......SSSSS#SSS.....S.NS",
				"S......#.......S.....S..S",
				"S......S.......#.....S..S",
				"S......S....N..S...C....S",
				"S......S.......S........S",
				"SSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m09": {
		"objective": "Доберитесь до оставленного Tunnel Transport и подтвердите его обнаружение.",
		"goal": 0, "recover_cell": Vector2i(24,14), "oxygen_seconds": 100.0, "fog": true, "ore": 5, "crystals": 2,
		"collect_piles": true, "classic_ice_drop": true, "classic_ice_meal": true, "monster_kind": "ice", "monster_delay": 5.0,
		"collapse_sources": [{"source": Vector2i(8,12), "target": Vector2i(7,13), "delay": 3.2, "interval": 3.5, "bursts": 3},
			{"source": Vector2i(17,9), "target": Vector2i(16,9), "delay": 3.0, "interval": 4.0, "bursts": 3}],
		"briefing": "По пути к Tunnel Transport трещат стены, а в средней галерее прячется ледяной монстр. Укрепите опасную стену, расчистите щебень или пробейте обход. Сражаться и поднимать транспорт в воздух не нужно: доберитесь до него.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.......S........S........S",
				"S.......S........S........S",
				"S.......S........#........S",
				"S.......#........S........S",
				"S.......S....O...SC.......S",
				"S.......SSSS#SSSSS........S",
				"S.......S........S........S",
				"S.......S........S........S",
				"S.......H........H........S",
				"S.....O.S.M......S........S",
				"S.......S........SSS#SSS#SS",
				"S..W....H........S........S",
				"S..BW...#..C.....S........S",
				"S..W....S........#..O.....S",
				"S.......S........S.L..C...S",
				"S.......S........H.LLLL...S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m10": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Найдите заброшенный склад инструментов и накопите 15 кристаллов.",
		"collect_piles": true, "goal": 15, "stored_crystal_goal": true, "strict_explosives_training": true,
		"hq_cell": Vector2i(25,14), "hq_tool_store": true,
		"erosion_seconds": 5.0, "erosion_road_bonus": 3.0, "ore": 1, "fog": true, "allowed_modes": ["dig", "dynamite", "road", "collect", "upgrade", "train_explosives"],
		"briefing": "Лава наступает на базу. Энергопуть задержит её, но тоже сгорит. Найдите заброшенный склад и накопите 15 кристаллов. Можно бурить мягкие стены в обход. Для короткого прохода через твёрдую породу улучшите склад и обучите взрывника.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.......L........L.....S..S",
				"S.......L........L.....S..S",
				"S.......L........L.....S..S",
				"S.O.O.C.L.C.C....L.....H..S",
				"S.......L........#.C...S..S",
				"S.......L..O..C..L.OO..S..S",
				"S.......#......C.L.....S..S",
				"S..WWC..LSSSS#SSSL.....S..S",
				"S..BEE..L........L.....S..S",
				"S..W.L..L........L.C...S..S",
				"S......ELEC......L.....S..S",
				"S......E#E..C....L.....S.CS",
				"S.....CELE.......#..C.C#..S",
				"S.......L......C.L...C.S..S",
				"S.......L........L.....S..S",
				"S.......L........L.....S..S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m11": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Накопите на складе 15 кристаллов до исчерпания воздуха.",
		"collect_piles": true, "goal": 15, "stored_crystal_goal": true, "oxygen_seconds": 130.0, "fog": true, "ore": 15, "crystals": 0, "strict_sailor": true,
		"initial_structures": [{"cell": WATER_LOT_FAR_DOCK, "kind": "docks"}],
		"briefing": "На ближнем берегу хватит кристаллов. Можно также вскрыть северную перемычку и восстановить энергопуть (2) к уцелевшим докам. Спасение шахтёра с островка на Rapid Rider необязательно.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.........~~.......S.....S",
				"S.C.C.C.C.~~.......S.....S",
				"S..C.C.C.R##R....C.S.....S",
				"S.....O..R~~C...C..#.C...S",
				"S......CCR~~.C.....S.....S",
				"S.C.C.C..R~~...C...S..C..S",
				"S..W.C..CR~~SSS#SSSS.....S",
				"S..BWRCRRR~~.......S.....S",
				"S..W~C...~N~.......S.....S",
				"S...~~~~~~~~..C....S...C.S",
				"S...~~~~C.~~....C..S.....S",
				"S.........~~.....C.#.....S",
				"S.C.C.....##....O..S....CS",
				"S........C~~.......S.....S",
				"S.........~~.......S.....S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m12": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Накопите на складе 20 кристаллов до исчерпания воздуха.",
		"goal": 20, "stored_crystal_goal": true, "oxygen_seconds": 150.0, "fog": true, "ore": 6, "crystals": 4,
		"vehicle_parking": true,
		"briefing": "Сухие перемычки ведут к залежам за рекой. Можно собрать Hover Scout и разведать северную галерею, когда шахтёры вскроют её: машине нужна суша, воду она не пересекает. Разведка и спасение шахтёра необязательны.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S....S....~~......S.......S",
				"S.O..S....~~......S.......S",
				"S....SC...~~.C..C.S..C....S",
				"SSSS#S.C..##...C..#....C..S",
				"S....C....~~C.....S.......S",
				"S........C~~..C...S..C....S",
				"S..W..C...~~....C.S...C...S",
				"S..BW...C.~~.C..C.S.......S",
				"S..W......~~......S.......S",
				"S......O..~~....C.S....C..S",
				"S.........~~.C....S.......S",
				"S.........~~..O...#..C....S",
				"S.........##......S.....C.S",
				"S.........~~..C...S..C.N..S",
				"S.........~~......S.......S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m13": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"defense_alert_enabled": true, "field_defense": true, "field_pusher": true, "field_guard_duty": true,
		"objective": "Накопите на складе 20 кристаллов, пока есть воздух.",
		"goal": 20, "stored_crystal_goal": true, "reinforcements_enabled": true, "oxygen_seconds": 165.0, "fog": true, "ore": 6, "crystals": 2, "collect_piles": true, "monster_delay": 14.0,
		"population_slug_den": Vector2i(7,8),
		"briefing": "Каменному монстру открыт узкий проход с юго-запада. Защитите склад оградой или вывозите добычу быстрее. Через склад или телеплощадку можно пополнить экипаж. При девяти шахтёрах и больше может появиться слизень. Если воздух на исходе, постройте станцию жизнеобеспечения.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.........S........S.......S",
				"S.....C...S........S.......S",
				"S.........S........S.......S",
				"S...C...C.S.C......S.......S",
				"S....C....SCCCCC...H.......S",
				"S......C..S........SC......S",
				"S..W.C..C.#.....C..SCCC....S",
				"S..B.WC...S........S.......S",
				"S..W.....CS...C....S...CC..S",
				"SS.SWO.OO.S.....C..S....CC.S",
				"SS.SW.CC..S.....O..H.......S",
				"SS.S....C.#.....C..S.....C.S",
				"SSMS.LLL..S........S.....C.S",
				"SSSS......S........S......CS",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m14": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Уйдите от наступающей лавы и накопите на складе 20 кристаллов.",
		"goal": 20, "stored_crystal_goal": true, "collect_piles": true, "oxygen_seconds": 145.0, "fog": true, "ore": 5, "crystals": 0, "erosion_seconds": 3.0, "erosion_road_bonus": 3.0, "monster_kind": "lava", "monster_delay": 18.0,
		"briefing": "ЛКМ: рамка. ПКМ: на восток. Выведите пятерых, пока лава не перекрыла короткий выход. Если опоздали, пробейте рыхлую стену справа. Вскройте перемычки к штабу и берегите добычу от лавовых монстров.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.........L........L.......S",
				"S.........L........L.......S",
				"S.........L........L.C.....S",
				"S......C..L........L.......S",
				"S....C....L..C.....L....C..S",
				"S.........L.C.M.C..#.CC....S",
				"S.E...C...#........LC..C.C.S",
				"SLE..C....L.C....C.L....C..S",
				"S.E...C...L..C.C...L..C..C.S",
				"SSESSO.C..L...C....L..O....S",
				"SWWWS...C.L....C..ML....B..S",
				"SWW.#..C.CL.....C..L.......S",
				"S..OS...C.#......C.#.......S",
				"S...S.....L.......CL..C..C.S",
				"SSSSS.....L........L......CS",
				"S.........L........L....C..S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m15": preload("res://missions/ice_spy.gd").DATA,
	"m16": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Соедините две группы шахтёров и накопите на складе 25 кристаллов.",
		"goal": 25, "stored_crystal_goal": true, "fog": true, "collect_piles": true,
		"food_enabled": true, "food_seconds": 210.0, "field_building_return": true, "battery_mode": true, "charge_seconds": 14.0, "recharge_cells": [Vector2i(5,8)], "ore": 29, "crystals": 7,
		"briefing": "По трое шахтёров с каждой стороны завала. Дальняя группа может бурить и откалывать залежи, но не может доставить кристаллы через сплошную породу. Вскройте один из двух проходов в разделительной стене. У штаба есть зарядная жила. На складе есть запас для геологического центра. Подайте питание и улучшите станцию жизнеобеспечения до II уровня: сканер покажет скрытые залежи к северу, не открывая пещеру.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.O.S.....S..S.............S",
				"S...S.....S..S......C......S",
				"S.C.S.C...S..S..C.....CO...S",
				"SSS#SC....#..S.C...C.......S",
				"S......C..S..S...C......C..S",
				"S......OC..C.SC....SSS#SSS.S",
				"S..W.........S..W..........S",
				"S..BW........#..W.......C..S",
				"S..W....C....S..W........C.S",
				"S....S.....C.S.............S",
				"S....S.......S...S..C..C...S",
				"S.C..S..C....#.O.S.........S",
				"S...C#......CS.C.#....C....S",
				"S..C.S...C...S...S...C....CS",
				"S....S.......S...S.........S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m17": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"classic_lava_meal": true,
		"objective": "Накопите 30 кристаллов, пока есть воздух. Берегите запас от лавовых монстров.",
		"goal": 30, "stored_crystal_goal": true, "oxygen_seconds": 200.0, "fog": true, "ore": 7, "crystals": 2, "collect_piles": true, "monster_kind": "lava",
		"stock_lava_ambushes": [
			{"threshold":10, "den":Vector2i(6,8), "warning":2.5},
			{"threshold":20, "den":Vector2i(17,8), "warning":2.5},
		],
		"briefing": "Крупный запас привлекает лавовых монстров. Они пересекают лаву; запитанная ограда в восточном подходе может их отогнать. Чтобы расширить добычу, вскройте перегородку к восточным залежам.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S............S..............S",
				"S.C.C.C.C.C.CS.C.C.C.C.C.C.CS",
				"S............S..............S",
				"S..C.C.C.C.C.S..C.C.C.C.C.C.S",
				"S.****.......#..............S",
				"S.WWW..O...O.S....C.C...C.C.S",
				"S....SSSSSSSSS..............S",
				"S..B..LLLLLLSS...LLLLLLLLL..S",
				"S.WWWSSSSSSSSS....LLLLLLL...S",
				"S...W........#..*.*.*.*.....S",
				"S............S..............S",
				"S....C.C.C.C.S.C.C.C.C.C.C.CS",
				"S............S..............S",
				"S..C..C.C...C#..............S",
				"S............S......O.......S",
				"S............S..............S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m18": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"defense_alert_enabled": true, "field_alarm_only": true,
		"objective": "Накопите на складе 35 кристаллов. При необходимости перерабатывайте руду в строительные блоки.",
		"goal": 35, "stored_crystal_goal": true, "oxygen_seconds": 125.0, "fog": true,
		"ore": 6, "crystals": 2, "collect_piles": true, "monster_kind": "lava", "monster_delay": 16.0,
		"erosion_seconds": 5.0, "erosion_road_bonus": 3.0, "landslide_cell": Vector2i(9,7),
		"excavation_rubble": true, "staged_seams": [Vector2i(1,3)],
		"initial_structures": [
			{"cell":Vector2i(1,6), "kind":"support_station"},
			{"cell":Vector2i(1,7), "kind":"power_station"},
			{"cell":Vector2i(1,8), "kind":"teleport_pad"},
		],
		"initial_rubble": [{"cell":Vector2i(2,8), "depth":2}],
		"initial_piles": [{"cell": Vector2i(2,5), "ore": 15}, {"cell": Vector2i(3,5), "ore": 21}],
		"collapse_sources": [{"source": Vector2i(10,6), "target": Vector2i(9,6), "delay": 12.0, "interval": 10.0, "bursts": 2, "damage": 33}],
		"briefing": "Уцелевший штаб остался без питания. Уберите щебень западнее склада и восстановите энергопуть, чтобы вернуть воздух. Дальше расширяйте добычу, но не стройте у осыпающегося северного прохода.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.........S..........S.......S",
				"S.C.C.C.C.S.C.C.C.C.CS.C.C.C.S",
				"SO........S..........#.......S",
				"S..C.C.C.CSC.C.C.C.C.S.C.C.C.S",
				"S...W.....S..........S.......S",
				"S.WWWO.O..H.C.C.C.C..S.......S",
				"S.W.......#..........SLLLLLLLS",
				"S..BWC.OO.S..........S.C.C.C.S",
				"S..WW.....S.C.C.C.C..S.......S",
				"SS.S.ELLL.SO.........S..O....S",
				"SSLS.EELL.S........C.S..LL...S",
				"SSLS...EEES..........#..C.C.CS",
				"SSLSC....ES.C.C.C.C..S.......S",
				"SSMS......S.........OS.C.C.C.S",
				"SSSSC.C.C.#.C.C.C.C..S.......S",
				"S........CS..........#.C.C.C.S",
				"S....C.C..S..........S.......S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m19": preload("res://missions/fire_n_water.gd").DATA,
	"m20": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"objective": "Доберитесь до скрытого штаба до исчерпания воздуха. Кристаллы собирать не нужно.",
		"goal": 0, "hq_cell": Vector2i(26,14), "oxygen_seconds": 105.0, "fog": true, "allowed_modes": ["dig", "dynamite", "collect"], "collect_piles": true, "monster_kind": "rock", "monster_delay": 16.0,
		"cargo_carrier_cell": Vector2i(23,14),
		"starting_vehicle": "hover_scout", "parked_vehicles": [
			{"cell":Vector2i(9,14), "kind":"small_digger"},
			{"cell":Vector2i(17,15), "kind":"small_truck"},
		],
		"collapse_sources": [{"source": Vector2i(14,13), "target": Vector2i(13,14), "delay": 4.5, "interval": 4.0, "bursts": 3}],
		"briefing": "Высадитесь из Hover Scout и пробурите первую стену. Дальше можно взять Small Digger, найти пустой самосвал или идти пешком. У западного берега выберите малую машину без груза, затем Cargo Carrier и нажмите «Погрузить». Высадите машину на противоположном берегу. Пешком можно открыть мягкую перемычку южного обхода.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S......S......S......S..S...S",
				"S......S......S......S..S...S",
				"S......S......S......S..S...S",
				"S......S....O.#......S..S...S",
				"S......S......S......H..S...S",
				"S......S......S...M..S..S...S",
				"SSSSSSSS......S..SSS.S..S~~~S",
				"S......S..~~~.S....SSS..S...S",
				"S......H..~~~.S......S..S...S",
				"S....O.S..~~~.S......S.~~...S",
				"S......S..~~~.SSSSSS.S.~~...S",
				"S......S......S......S.~~...S",
				"S......S......H....O.S.~~...S",
				"S...W..#......H......#.~~.B.S",
				"S......S......S......S.~~...S",
				"S..SSS.S......S......S.~~...S",
				"S......S......S......S.#....S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m21": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"vehicle_parking": true, # Original land-based Scout parking is now available in the flight mission.
		"objective": "Накопите на складе 40 кристаллов из ледяных галерей.",
		"goal": 40, "stored_crystal_goal": true, "oxygen_seconds": 80.0, "oxygen_economy": true,
		"fog": true, "ore": 13, "crystals": 6, "collect_piles": true, "monster_kind": "ice", "monster_delay": 17.0, "classic_ice_drop": true, "classic_ice_meal": true,
		"erosion_seconds": 5.0, "erosion_road_bonus": 3.0, "landslide_cell": Vector2i(9,6),
		"initial_structures": [
			{"cell":Vector2i(1,7), "kind":"power_station"},
			{"cell":Vector2i(1,8), "kind":"support_station"},
			{"cell":Vector2i(1,9), "kind":"teleport_pad"},
		],
		"initial_rubble": [{"cell":Vector2i(2,8), "depth":2}],
		"briefing": "В штабе уцелели здания, но оборвана энергосеть. Разберите завал между складом и станцией жизнеобеспечения и проложите энергопуть. На улучшенной телеплощадке можно обучить пилота и перелететь над лавой на Tunnel Scout. Самолёт необязателен: цель миссии — 40 кристаллов на складе.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"SSSS......S..........S.......S",
				"SSMSC.C.C.S.C.C.C.C.CS.C.C.C.S",
				"SS.S......S..........#.......S",
				"SS.SC.C.C.SC.C.C.C.C.S.C.C.C.S",
				"SS.S......S..........S.......S",
				"SS.S.C.C..#.C.C.C.C..S.......S",
				"S..WW.....S..........S~~~~~~~S",
				"S..BWC.C..S..........S.C.C.C.S",
				"S.WWW....CS.C.C.C.C..S.......S",
				"S...WOO.C.SO.........S..O....S",
				"S...C.ELLLS........C.S..LL...S",
				"S....EEELLS..........#..C.C.CS",
				"S...C...EES.C.CSSSSSSS.......S",
				"S.....C.C.S.........OS.C.C.C.S",
				"S.........#.C.C.C.C..S.......S",
				"S...C..C.CS..........#.C.C.C.S",
				"S.........S..........S.......S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m22": preload("res://missions/lake_of_fire.gd").DATA,
	"m23": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"defense_alert_enabled": true, "field_defense": true, "field_pusher": true, "field_guard_duty": true,
		"objective": "Накопите на складе 45 энергокристаллов.",
		"goal": 45, "stored_crystal_goal": true, "fog": true, "ore": 8, "crystals": 3, "collect_piles": true, "monster_kind": "rock", "monster_delay": 18.0, "slug_drain_seconds": 5.0,
		"stock_slug_dens": [Vector2i(2,3), Vector2i(11,9), Vector2i(22,13)],
		"briefing": "Каменные монстры идут к складу с юга и поедают открытые кристаллы. Повышение запаса вызывает волны слизней: первая возможна после 10 кристаллов на складе. Они выводят из строя запитанные здания. Воздух не ограничен; уничтожать всех противников для победы не нужно.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S.........S..........S........S",
				"S...C.C.C.S.C.C.C.C.CS.C.C.C..S",
				"S...*.....S..........S........S",
				"S..*C*C.C.SC.C.C.C.C.#.C.C.C..S",
				"S...W.*...S..........S........S",
				"S..WWCOC..#.C.C.C.C..S.SSS#SSSS",
				"S..WW.....S..........S........S",
				"S..BWC.C..S..........S.C.C.C..S",
				"S..WWW...CS*C*C*C*C..S........S",
				"SS.S...OC.S..........S.....O..S",
				"SS.SC.....S...SS#SSCSS........S",
				"SS.S......S..........#..C.C.C.S",
				"SSMSC.....S.C.C.C.C..S*.*.....S",
				"SS.S..C.C.S.........OS.C.C.C..S",
				"SSMS......#.C.C.C.C..S........S",
				"SSSSC..C.CS..........S.C.C.C..S",
				"S.........S........C.#........S",
				"S.....C.C.S....C.....S....C.C.S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m24": {
		"strict_tools": true, "auto_field_tools": true, "field_belt": true,
		"defense_alert_enabled": true, "field_alarm_only": true,
		"classic_grinder_delivery": true,
		"classic_digger_upgrades": true,
		"classic_truck_upgrades": true,
		"classic_hover_upgrades": true,
		"classic_dozer_upgrades": true,
		"classic_dozer_engine": true,
		"classic_dozer_cargo": true,
		"classic_building_return": true,
		"classic_bat_drop": true,
		"classic_bat_panic": true,
		"classic_lava_meal": true,
		"vehicle_parking": true,
		"objective": "Накопите на складе 45 кристаллов до исчерпания воздуха.",
		"goal": 45, "stored_crystal_goal": true, "oxygen_seconds": 235.0, "fog": true, "ore": 31, "crystals": 5, "collect_piles": true, "monster_kind": "lava", "monster_delay": 18.0, "erosion_seconds": 5.0, "erosion_road_bonus": 3.0,
		"strict_repair": true,
		"initial_piles": [{"cell": Vector2i(1,9), "ore": 9}, {"cell": Vector2i(2,10), "ore": 9}, {"cell": Vector2i(16,5), "ore": 20}, {"cell": Vector2i(24,5), "ore": 16}],
		"collapse_sources": [{"source": Vector2i(5,7), "target": Vector2i(4,7), "delay": 23.0, "interval": 12.0, "bursts": 2, "damage": 35}],
		"briefing": "Под южной галереей размывается пол; верхний путь к дальней пещере надёжнее. Летучие мыши пугают перевозчиков, а лавовый монстр приходит по старому восточному ходу. У северной осыпи берегите электросеть: здания ремонтируют инженеры. Щебень можно быстро убрать Loader Dozer, если хватит ресурсов на супертелепорт.",
		"rows": ["SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S............S........S.......S",
				"S.C.C.C.C.C.CS.C.C.C.CS.C.C.C.S",
				"S............S........S.......S",
				"S..C.C.C.C.C.S.C.C.C.CS.C.C.C.S",
				"S.WWW........#........#.......S",
				"S..WW..O..HO.S.C.C.C.CS.C.C.C.S",
				"S....#SSSSSSSS........S.......S",
				"S..B..LLLLLMSS........S.COC.C.S",
				"S.WWWSSSSSSSSS..C.C.C.S.......S",
				"S...W.....Y..#..Y.....S.......S",
				"S....CCC.C.C.S.C.C.C.CS.C.C.C.S",
				"S............S........S.......S",
				"S......EEL...S..C.C.C.S.LLL...S",
				"S..C.C.ELLLC.S.SSS#SSSS.......S",
				"S.......EEEE.#...O....S.C.C.C.S",
				"S...C..C..C..S..C.C.C.#.......S",
				"S............S........S.C..C..S",
				"S.....C..C...S..C.C...S......CS",
				"SSSSSSSSSSSSSSSSSSSSSSSSSSSSSSS"],
	},
	"m25": preload("res://missions/rocky_horror.gd").DATA,
	"t01": {
		"objective": "Отправьте шахтёра к точке сбора и доставьте 1 кристалл на склад.",
		"collect_piles": true, "goal": 1, "fog": true, "move_goal_cell": Vector2i(6,2),
		"field_intro": "ЛКМ: шахтёр → ПКМ: золотая метка.  F4: подробнее.",
		"briefing": "Выберите шахтёра левой кнопкой, затем нажмите правой по золотой метке. После прибытия отметьте зелёную жилу для бурения. Если автосбор выключен, отметьте кристалл командой «Собрать».",
		"rows": ["SSSSSSSSS", "S..WC...S", "S.B.....S", "S..O....S", "SSSSSSSSS"],
	},
	"t02": {
		"objective": "Получите бур, лопату и молоток. Откройте проход и доставьте кристалл.",
		"collect_piles": true, "goal": 1, "fog": true, "strict_tools": true, "starting_tools": [], "required_tools": ["drill", "shovel", "hammer"], "excavation_rubble": true,
		"briefing": "У шахтёра нет инструментов. Выберите его и пошлите на склад за буром: инструмент появится только после прихода. Охристый грунт бурится за 4 секунды, рыхлая каменная стена за 8. Для победы возьмите ещё лопату и молоток и доставьте кристалл. Расчистка и укрепление необязательны. Твёрдой породе нужна техника, сплошная не бурится.",
		"rows": ["SSSSSSSSSSS", "SW..S.....S", "S...#C.H.SS", "S.BDS.....S", "S...S..O..S", "SSSSSSSSSSS"],
	},
	"t03": {
		"objective": "Подключите базу и улучшите электростанцию.",
		"goal": 0, "classic_building_return": true, "collect_piles": true, "require_building": "upgraded_power_station", "require_road": true, "classic_power": true, "staged_build": true, "construction_barrier_delivery": true,
		"allowed_modes": ["dig", "road", "power_station", "teleport_pad", "upgrade", "collect"],
		"staged_seams": [Vector2i(7,3)], "crystals": 2, "ore": 37, "briefing": "Улучшите склад, проложите энергопуть, постройте и улучшите телеплощадку. Только потом ставьте электростанцию. Когда она подаст питание, улучшите её.",
		"rows": ["SSSSSSSSSSS", "S........CS", "S.W.......S", "S.B....O..S", "S..W......S", "SSSSSSSSSSS"],
	},
	"t04": {
		"classic_vehicle_lesson": true,
		"lesson_flight_pace": true,
		"objective": "Освойте самосвал, Rapid Rider и Tunnel Scout.",
		"goal": 0, "collect_piles": true, "auto_collect": false, "truck_delivery_goal": 2, "strict_driver": true,
		"require_vehicle": true, "required_vehicle_kind": "small_truck", "crystals": 5, "ore": 7,
		"training_rider_dock": Vector2i(1,7),
		"initial_structures": [{"cell": Vector2i(1,7), "kind": "docks"}],
		"parked_vehicles": [{"cell": Vector2i(13,3), "kind": "tunnel_scout"}],
		"briefing": "У склада постройте электростанцию, станцию воздуха и телеплощадку. На станции воздуха обучите водителя, затем закажите самосвал на телеплощадке (T). Шахтёры пробурят стену, самосвал заберёт отмеченный груз (G) или соберёт его автоматически, если включить автосбор. После двух доставок обучите моряка в запитанных южных доках, закажите бесплатный Rapid Rider и доведите его до дальнего берега. Обучите пилота на телеплощадке. Выберите его, затем учебный Tunnel Scout на востоке и нажмите «Сесть». Перелетите лаву и достигните сухого восточного берега. Все три задания обязательны; выполнять их можно в любом порядке.",
		"rows": [
			"S...SSSSSSSSSSSSSS",
			"S...........SSS..S",
			"S........OC...L..S",
			"R.BW.....CO...L..S",
			"R..W.....#....L..S",
			"R.W.......O...L..S",
			"R...........SSS..S",
			"R.~~~~~~SSSSSSSSSS",
			"SS~~~~~~SSSSSSSSSS",
			"SS..~~~~SSSSSSSSSS",
			"SSSSSSSSSSSSSSSSSS"
		],
	},
	"t05": {
		"objective": "Улучшите склад, обучите специалиста и откройте проход к кристаллу.",
		"goal": 1, "require_blast": true, "strict_explosives_training": true, "ore": 5, "allowed_modes": ["dig", "dynamite", "upgrade", "train_explosives"],
		"briefing": "Улучшите склад инструментов до II уровня и отправьте туда шахтёра на обучение. Только сертифицированный специалист может принять отмеченную в игре задачу.",
		"rows": ["SSSSSSSSSS", "S...S....S", "S.W.HC...S", "S.B.S.O..S", "SSSSSSSSSS"],
	},
	"t06": {
		"objective": "Постройте энергопуть, электростанцию и подключите жизнеобеспечение до исчерпания воздуха.",
		"goal": 0, "oxygen_seconds": 60.0, "require_road": true, "require_building": "support_station", "staged_build": true, "ore": 5, "crystals": 2, "allowed_modes": ["road", "power_station", "support_station"],
		"briefing": "Назначьте стройки по очереди: рабочие физически подвозят материалы, а питание появляется только после окончания строительства. Стартового запаса хватает на одну цепочку.",
		"rows": ["SSSSSSSSSSSSSSSSSSSS",
				"S..........S.......S",
				"S..........S.......S",
				"S..........S.......S",
				"S..........SSSSSSSSS",
				"S..........S.......S",
				"S...W......#.......S",
				"S...BW.....S.......S",
				"S...W......S.......S",
				"S..........S.......S",
				"S..........#..LLLLLS",
				"S..........S.......S",
				"S..........S.......S",
				"SSSSSSSSSSSSSSSSSSSS"],
	},
	"t07": DrillRelay.CLASSIC_DATA,
	"t08": {
		"classic_store_strike": true,
		"defense_alert_enabled": true,
		"objective": "Запитайте электроограду и отгоните каменного монстра.",
		"goal": 0, "monster_goal": 1, "monster_delay": 12.0, "require_road": true, "require_building": "power_station",
		"ore": 5, "crystals": 1, "allowed_modes": ["road", "power_station", "energy_fence", "dig"],
		"briefing": "Путь (2) справа от склада. От пути: станция (3) вверх, ограда (F) вправо. Доп.: «Взять заморозку» у шахтёра → ПКМ на дорожку → «Тревога».",
		"rows": ["SSSSSSSSSSSSSSSSSS",
				"SSSSSSSSSSSSSSSSSS",
				"SSSSSSSSSSSSSSSSSS",
				"SSSSSSSSSSSSSSSSSS",
				"S.....SSSSSSSSSSSS",
				"S.....SSSSSSSSSSSS",
				"S.W...S.....SSSSSS",
				"S..B..........M..S",
				"S.W...S.....SSSSSS",
				"S.....SSSSSSSSSSSS",
				"SSSSSSSSSSSSSSSSSS",
				"SSSSSSSSSSSSSSSSSS"]
	},
}

# Optional continuation outside the eight original lesson slots.
const SLUG_PRACTICE_ID := "slug-practice"
const SLUG_PRACTICE_SITE := Vector2i(7,4)
const SLUG_PRACTICE := {
	"objective": "Установите отпугиватель на метке и заставьте слизня отступить.",
	"briefing": "Выберите свободного шахтёра. Затем выберите «Отпугнуть слизня» и щёлкните по метке. Шахтёр заберёт устройство на складе и поставит его на пути слизня.",
	"goal": 0, "monster_goal": 1, "monster_delay": 0.65, "slug_drain_seconds": 3.0,
	"allowed_modes": ["dig", "sonic_repellent"],
	"rows": ["SSSSSSSSSSSSS", "SS.........SS", "S...........S", "S..W........S",
		"S..B.R...U..S", "S...........S", "SS.........SS", "SSSSSSSSSSSSS"],
	"initial_structures": [{"cell": Vector2i(4,4), "kind": "power_station", "level": 1}],
}
const POWER_RESERVE_PRACTICE_ID := "power-reserve"
const POWER_RESERVE_PRACTICE := {
	"objective": "Постройте электростанцию и доставьте кристалл на склад.",
	"briefing": "Два кристалла уйдут на постройку станции. Затем принесите отдельный кристалл на склад: оставшийся запас питает сеть и не сгорает по времени.",
	"goal": 0, "require_building": "power_station", "classic_power": true, "staged_build": true,
	"allowed_modes": ["dig", "power_station", "collect"], "ore": 12, "crystals": 2,
	"collect_piles": true, "auto_collect": false,
	"rows": ["SSSSSSSSSSS", "SS.......SS", "S.W.......S", "S.BR......S", "S.W.......S", "S.........S", "SS........S", "SSS.....SSS", "SSSSSSSSSSS"],
	"initial_structures": [{"cell": Vector2i(4,3), "kind": "teleport_pad", "level": 2}],
	"initial_piles": [{"cell": Vector2i(6,4), "crystal": 1}],
}

# Stable private scenario identity and immutable rule anchors. Normal world
# changes (construction, cargo, mined/swept piles) may differ after Continue.
static func is_power_reserve_slot(slot: Dictionary) -> bool:
	if slot.get("mission_id") != POWER_RESERVE_PRACTICE_ID or slot.get("version") != 31 or not slot.get("state") is Dictionary:
		return false
	var state: Dictionary = slot.state
	return (
		state.get("width") == 11 and state.get("height") == 9 and state.get("base") == Vector2i(2,3)
		and state.get("classic_power") == true and state.get("staged_build") == true and state.get("battery_mode") == false
		and state.get("collect_piles") == true and state.get("goal") == 0
		and state.get("require_building") == "power_station" and state.get("allowed_modes") == POWER_RESERVE_PRACTICE.allowed_modes
	)

const POWER_PRACTICE_ID := "power-bay"
const POWER_PRACTICE := {
	"objective": "Постройте электростанцию: жёлтый вход должен смотреть на энергопуть.",
	"briefing": "Откройте «Электростанция» (3), поверните вход кнопкой «Повернуть». Две клетки корпуса должны оставаться свободными. Шахтёры доставят 12 руды и 2 кристалла.",
	"goal": 0, "require_building": "power_station", "classic_power": true, "staged_build": true,
	"allowed_modes": ["dig", "power_station"], "ore": 12, "crystals": 2,
	"rows": ["SSSSSSSSSSSS", "S..........S", "S..W.......S", "S..........S",
		"S.BRRRRRR..S", "S..........S", "S..W.......S", "S..........S", "SSSSSSSSSSSS"],
	"initial_structures": [{"cell": Vector2i(4,5), "kind": "teleport_pad", "level": 2}],
}

const ADVANCED_PRACTICE_ID := "t09"
const ADVANCED_PRACTICE := {
	"objective": "Запитайте базу, улучшите станцию воздуха и постройте работающий супертелепорт.",
	"briefing": "Соберите руду и кристаллы. Выберите электростанцию и подайте кристалл. Постройте и улучшите станцию воздуха, проложите путь и поставьте супертелепорт. Если заряд закончится, снова подайте кристалл.",
	"goal": 0, "require_road": true, "require_building": "super_teleport",
	"battery_mode": true, "charge_seconds": 180.0, "staged_build": true, "collect_piles": true,
	"allowed_modes": ["dig", "collect", "road", "support_station", "upgrade", "super_teleport", "fuel_station", "recharge_crystal"],
	"initial_structures": [{"cell": Vector2i(3,3), "kind": "teleport_pad"}, {"cell": Vector2i(4,3), "kind": "power_station"}],
	"initial_piles": [{"cell": Vector2i(2,2), "ore": 20}, {"cell": Vector2i(5,2), "ore": 15}, {"cell": Vector2i(6,3), "crystal": 7}],
	"recharge_cells": [Vector2i(6,2)],
	"rows": ["SSSSSSSSSSSS", "S..........S", "S..........S", "S.B........S",
			"S.W........S", "S.W........S", "S.W......O.S", "S..........S", "SSSSSSSSSSSS"],
}

# Authored range; it is not part of the original eight lesson checkmarks.
const LASER_PRACTICE_ID := "t10"
const LASER_PRACTICE_STATION := Vector2i(5,3)
const LASER_PRACTICE_SEAM := Vector2i(8,3)
const LASER_PRACTICE := {
	"objective": "Горным лазером откройте проход и доставьте один кристалл на склад.",
	"briefing": "Выберите запитанный лазер и нажмите «Резать породу». Стреляйте по прямой: сначала в твёрдую стену справа от установки, затем в жилу за ней. Один кристалл питает два импульса. Обычный бур не возьмёт твёрдую стену. Улучшение лазера даёт четыре импульса; для упражнения оно не нужно.",
	"goal": 1, "require_building": "mining_laser", "collect_piles": true, "fog": true,
	"ore": 5, "crystals": 1, "allowed_modes": ["dig", "collect", "upgrade"],
	"initial_structures": [
		{"cell": Vector2i(3,3), "kind": "teleport_pad"},
		{"cell": Vector2i(4,3), "kind": "power_station"},
		{"cell": Vector2i(4,4), "kind": "support_station", "level": 2},
		{"cell": LASER_PRACTICE_STATION, "kind": "mining_laser"},
	],
	"rows": ["SSSSSSSSSSSS", "S......SSSSS", "S......SSSSS", "S.B....HC..S",
		"S.W....SSSSS", "S.W....SSSSS", "S......SSSSS", "SSSSSSSSSSSS"],
}

const BELT_PRACTICE_ID := "t11"
const BELT_PRACTICE := {
	"objective": "Расширьте пояс для третьего инструмента и доставьте кристалл.",
	"briefing": "Бур и лопата уже на поясе. Выберите шахтёра: на поясе нет места для молотка. Отправьте шахтёра на склад улучшить пояс и дождитесь тренировки. Затем возьмите молоток, откройте проход и доставьте кристалл.",
	"goal": 1, "strict_tools": true, "tool_belt_practice": true, "collect_piles": true, "fog": true,
	"starting_tools": ["drill", "shovel"], "required_tools": ["drill", "shovel", "hammer"],
	"allowed_modes": ["dig", "collect", "reinforce"],
	"rows": ["SSSSSSSSSSS", "S...S....SS", "S.B.W#C...S", "S....S....S", "SSSSSSSSSSS"],
}

# Authored two-face practice; the Granite Grinder lesson remains independent.
const DRILL_RELAY_PRACTICE_ID := DrillRelay.ID
const DRILL_RELAY_FACES := DrillRelay.FACES
const DRILL_RELAY_GRINDER := DrillRelay.GRINDER
const DRILL_RELAY_CRUSHER := DrillRelay.CRUSHER
const DRILL_RELAY_EXIT := DrillRelay.EXIT
const DRILL_RELAY_CRYSTAL := DrillRelay.CRYSTAL

const CRUSHER_PRACTICE_ID := "t12"
const CRUSHER_PRACTICE_PAD := Vector2i(4,3)
const CRUSHER_PRACTICE_DRILL_FACE := Vector2i(7,3)
const CRUSHER_PRACTICE_BEAM_FACE := Vector2i(10,3)
const CRUSHER_PRACTICE := {
	"objective": "Сравните бур и лазер Chrome Crusher на твёрдой породе. Доставьте кристалл.",
	"briefing": "Улучшите супертелепорт до II уровня. Обучите водителя на станции воздуха и закажите Chrome Crusher. Первую твёрдую стену пробурите обычной командой. Правой кнопкой подведите машину по прямой ко второй стене и выберите «Разрезать породу». Бур не расходует заряд, первый импульс покупает четыре за один кристалл.",
	"goal": 1, "require_vehicle": true, "required_vehicle_kind": "chrome_crusher",
	"collect_piles": true, "fog": true, "strict_driver": true, "ore": 5, "crystals": 6,
	"allowed_modes": ["dig", "collect", "upgrade", "train_driver", "vehicle_chrome_crusher", "crusher_beam"],
	"initial_structures": [
		{"cell": Vector2i(3,3), "kind": "power_station"},
		{"cell": Vector2i(3,4), "kind": "support_station"},
		{"cell": CRUSHER_PRACTICE_PAD, "kind": "super_teleport"},
	],
	"rows": ["SSSSSSSSSSSSSSSS", "S......SSSSSSSSS", "S.W....SSSSSSSSS",
		"S.B....H..HC...S", "S.W....SSSSSSSSS", "S......SSSSSSSSS", "SSSSSSSSSSSSSSSS"],
}


# Authored logistics exercise, separate from the eight retail training entries.
const CARRIER_PRACTICE_ID := "t13"
const CARRIER_PRACTICE_EXIT := Vector2i(14,5)
const CARRIER_PRACTICE_SUPPORT := Vector2i(5,4)
const CARRIER_PRACTICE_SUPER := Vector2i(7,4)
const CARRIER_PRACTICE_DOCK := Vector2i(9,5)
const CARRIER_PRACTICE := {
	"objective": "Переправьте шахтёра на Cargo Carrier и доведите его до метки на дальнем берегу.",
	"briefing": "Соберите руду и кристаллы. Постройте и улучшите станцию воздуха и супертелепорт. Постройте доки у воды, закажите пустой Cargo Carrier за четыре кристалла и назначьте моряка. Выберите шахтёра на соседнем берегу, затем паром и «Погрузить». ПКМ — переправа и высадка. Можно перевезти также малую машину без груза.",
	"goal": 0, "move_goal_cell": CARRIER_PRACTICE_EXIT,
	"collect_piles": true, "auto_collect": false, "fog": true, "strict_driver": true, "strict_sailor": true,
	"vehicle_parking": true, "docks_footprint_enabled": true, "ore": 12, "crystals": 10,
	"allowed_modes": ["dig", "collect", "road", "support_station", "upgrade", "super_teleport", "docks", "vehicle_empty_carrier", "train_sailor", "vehicle_empty_truck", "vehicle_truck", "train_driver", "power_station", "teleport_pad"],
	"initial_structures": [
		{"cell": Vector2i(2,5), "kind": "power_station"},
		{"cell": Vector2i(4,4), "kind": "teleport_pad"},
	],
	"initial_piles": [{"cell": Vector2i(2,3), "ore": 30}, {"cell": Vector2i(5,3), "ore": 15}, {"cell": Vector2i(6,2), "crystal": 4}],
	"rows": ["SSSSSSSSSSSSSSSSS",
		"S.........~~~...S",
		"S.........~~~...S",
		"S.........~~~...S",
		"S..W......~~~...S",
		"S..BRRRRR.~~~...S",
		"S..W.W....~~~...S",
		"S.W.......~~~...S",
		"S.........~~~...S",
		"S.........~~~...S",
		"SSSSSSSSSSSSSSSSS"],
}

static func catalog(completed: Array) -> Array:
	var entries: Array = []
	var titles: Array = []
	for row in CAMPAIGN_TIERS:
		titles.append_array(row)
	var n := 0
	for tier in range(CAMPAIGN_TIERS.size()):
		for title in CAMPAIGN_TIERS[tier]:
			n += 1
			var id := "m%02d" % n
			var ready := PLAYABLE.has(id)
			var prerequisites: Array = ["m20"] if id in ["m21","m22"] else PREREQUISITES_BY_TIER[tier]
			var unlocked := prerequisites.is_empty() or completed.has(id) or _completed_any(completed, prerequisites)
			var item := _entry(id, title, "mission", tier + 1, ready, unlocked)
			item["unlock_ids"] = prerequisites.duplicate()
			item["unlock_titles"] = prerequisites.map(func(parent): return titles[int(parent.substr(1)) - 1])
			entries.append(item)
	for t in range(TRAINING.size()):
		var id := "t%02d" % (t + 1)
		var ready := PLAYABLE.has(id)
		entries.append(_entry(id, TRAINING[t], "training", t + 1, ready, ready))
	return entries

static func _completed_any(completed: Array, ids: Array) -> bool:
	return ids.any(func(id): return completed.has(id))

static func _entry(id: String, title: String, kind: String, tier: int, ready: bool, unlocked: bool) -> Dictionary:
	return {
		"id": id, "title": title, "kind": kind, "tier": tier, "ready": ready, "unlocked": unlocked,
		"objective": PLAYABLE.get(id, {}).get("objective", "Эта миссия пока не реализована."),
		"briefing": PLAYABLE.get(id, {}).get("briefing", ""),
	}

static func tempo_for_mission(id: String) -> int:
	if id in [DRILL_RELAY_PRACTICE_ID,CRUSHER_PRACTICE_ID,"t07"]:
		return PcTempo.VEHICLE_TRAINING
	# Early campaign and timed scenarios validated individually.
	if id in ["m01","m02","m03","m04","m05","m06","m07","m08","m09","t01","t02","t03","t05","t06",BELT_PRACTICE_ID]:
		return PcTempo.STANDARD
	if id == "m18":
		return PcTempo.SEAMS_AND_LOOSE_ROCK
	if id == "m11":
		return PcTempo.VEHICLES_AND_AUTHORED_DRILLING
	if id in ["m10", "m12", "m13", "m15", "m16", "m17"]:
		return PcTempo.AUTHORED_DRILLING_ONLY
	if id=="m24":return PcTempo.HOT_STUFF_HEAVY
	if id in ["m20","m21","m22","m23","m25"]:
		return PcTempo.LOOSE_WALL_ONLY
	if id == "m19":
		return PcTempo.VEHICLES_AND_LOOSE_WALL
	if id in ["t04", CARRIER_PRACTICE_ID]:
		return PcTempo.VEHICLES_ONLY
	return PcTempo.LEGACY

static func mission(id: String) -> Dictionary:
	var practice: Dictionary = {SLUG_PRACTICE_ID: SLUG_PRACTICE, DRILL_RELAY_PRACTICE_ID: DrillRelay.DATA, POWER_RESERVE_PRACTICE_ID: POWER_RESERVE_PRACTICE, POWER_PRACTICE_ID: POWER_PRACTICE, ADVANCED_PRACTICE_ID: ADVANCED_PRACTICE, LASER_PRACTICE_ID: LASER_PRACTICE, BELT_PRACTICE_ID: BELT_PRACTICE, CRUSHER_PRACTICE_ID: CRUSHER_PRACTICE, CARRIER_PRACTICE_ID: CARRIER_PRACTICE}.get(id, {})
	var data: Dictionary = (practice if not practice.is_empty() else PLAYABLE.get(id, {})).duplicate(true)
	if not data.is_empty():
		data["work_tempo"] = tempo_for_mission(id)
	return data

static func entry(id: String, completed: Array) -> Dictionary:
	if id == CARRIER_PRACTICE_ID:
		return {"id": id, "title": "Практика: грузовой паром", "kind": "practice", "tier": 0, "ready": true, "unlocked": true, "objective": CARRIER_PRACTICE.objective, "briefing": CARRIER_PRACTICE.briefing}
	if id == SLUG_PRACTICE_ID:
		return {"id":id, "title":"Практика: слизни", "kind":"practice", "tier":0, "ready":true, "unlocked":true,
			"objective":SLUG_PRACTICE.objective, "briefing":SLUG_PRACTICE.briefing}
	if id == DRILL_RELAY_PRACTICE_ID:
		return {"id":id, "title":"Практика: эстафета буров", "kind":"practice", "tier":0, "ready":true, "unlocked":true,
			"objective":DrillRelay.DATA.objective, "briefing":DrillRelay.DATA.briefing}
	if id == POWER_RESERVE_PRACTICE_ID:
		return {"id": id, "title": "Практика: запас кристаллов", "kind": "practice", "tier": 0, "ready": true,
			"unlocked": true, "objective": POWER_RESERVE_PRACTICE.objective, "briefing": POWER_RESERVE_PRACTICE.briefing}
	if id == POWER_PRACTICE_ID:
		return {"id": id, "title": "Практика: электростанция", "kind": "practice", "tier": 0, "ready": true,
			"unlocked": true, "objective": POWER_PRACTICE.objective, "briefing": POWER_PRACTICE.briefing}
	if id == ADVANCED_PRACTICE_ID:
		return {"id": id, "title": "Практика: супертелепорт", "kind": "practice", "tier": 0, "ready": true,
			"unlocked": true, "objective": ADVANCED_PRACTICE.objective, "briefing": ADVANCED_PRACTICE.briefing}
	if id == LASER_PRACTICE_ID:
		return {"id": id, "title": "Практика: горный лазер", "kind": "practice", "tier": 0, "ready": true,
			"unlocked": true, "objective": LASER_PRACTICE.objective, "briefing": LASER_PRACTICE.briefing}
	if id == BELT_PRACTICE_ID:
		return {"id": id, "title": "Практика: пояс", "kind": "practice", "tier": 0, "ready": true,
			"unlocked": true, "objective": BELT_PRACTICE.objective, "briefing": BELT_PRACTICE.briefing}
	if id == CRUSHER_PRACTICE_ID:
		return {"id": id, "title": "Практика: Chrome Crusher", "kind": "practice", "tier": 0, "ready": true,
			"unlocked": true, "objective": CRUSHER_PRACTICE.objective, "briefing": CRUSHER_PRACTICE.briefing}
	for item in catalog(completed):
		if item.id == id:
			return item
	return {}
