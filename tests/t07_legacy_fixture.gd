extends RefCounted
## Load the pre-classic T07 layout through the same validated Continue path.
const Sim:=preload("res://game/mine_sim.gd")
const Save:=preload("res://game/mission_save.gd")
const Campaign:=preload("res://missions/campaign.gd")

static func start(game:Node)->void:
	var old:=Sim.new()
	old.load_mission(Campaign.LEGACY_T07)
	old.message=Campaign.LEGACY_T07.briefing
	assert(game._restore_mission_slot(Save.capture("t07",old)))
	assert(game.current_id=="t07" and not game.sim.classic_drill_relay())
