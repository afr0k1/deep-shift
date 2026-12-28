extends RefCounted

const DATA := {
	"field_building_return": true,
	"strict_tools": true, "auto_field_tools": true, "field_belt": true,
	"objective": "Найдите пропавшего шахтёра. Доставлять его на базу не нужно.",
	"goal": 0, "rescue_goal": 1, "fog": true, "ore": 8, "crystals": 3, "collect_piles": true,
	"found_scout_pilot": Vector2i(20,6),
	"parked_vehicles": [
		{"cell": Vector2i(20,6), "kind": "tunnel_scout"},
		{"cell": Vector2i(19,10), "kind": "hover_scout"},
	],
	"briefing": "Разведчик потерялся за одним из рукавов подземной реки. В бухте хватит ресурсов на электростанцию, станцию жизнеобеспечения и улучшенную телеплощадку. Обучите пилота и закажите Tunnel Scout, чтобы разведать реку. На дальнем берегу высадитесь и пробурите стену. Можно и пройти пешком: вскройте мягкую перемычку на юге. Найденные машины не заменяют поиски шахтёра.",
	"rows": [
		"SSSSSSSSSSSSSSSSSSSSSSSSS",
		"SSSSSSSSSSSSSSSSSSSSSSSSS",
		"SSSSSSSSSSSSSSSSSSSSSSSSS",
		"SSS~SSSSSSSSSSSSSSSSSSSSS",
		"SSS~SSSSSSSSSSSO.S...~SSS",
		"SSS~SSSSSSS~~~~..#...~~~S",
		"SSS~~~~SSSS~SSS..S...~SSS",
		"SSSSSS~~~~~~SSS..S...~SSS",
		"SSSSSS~SS~SSSSSSSS...~SSS",
		"SSSSSS~SS~SSSSSSSS...SSSS",
		"SOOC..~SS~SSSSSSSS..#...S",
		"SH...C~SSSSSSSSSSS..S.N.S",
		"S.WBW.~SSSSSSSSSSSS.S...S",
		"SC.W..SSSSSSSSSSSSS#SSSSS",
		"S.O.O#SSSSSSSSSSSSS.SSSSS",
		"SSSSS...............SSSSS",
		"SSSSSSSSSSSSSSSSSSSSSSSSS",
	],
}
