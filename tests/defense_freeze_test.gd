extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
const Campaign = preload("res://missions/campaign.gd")
var freezes := 0

func _initialize() -> void:
	var sim = Sim.new()
	assert(Campaign.PLAYABLE.t08.defense_alert_enabled)
	sim.load_mission({"rows":["BW...M", "SSSSSS"],"goal":99,"monster_goal":1,"ore":4,"crystals":1,
		"defense_alert_enabled":true,"monster_delay":1.5})
	sim.request_tool(0,"freezer")
	assert(sim.workers[0].state == "fetching_tool")
	sim.advance(1.0)
	assert(sim.workers[0].tools == ["freezer"] and not sim.defense_alert_active)
	assert(sim.toggle_defense_alert())
	sim.defense_freeze_started.connect(func(_cell): freezes += 1)
	var ticks := 0
	while freezes == 0 and ticks < 250:
		sim.advance(1.0/30.0)
		ticks += 1
	assert(freezes == 1 and sim.monsters[0].has("defense_frozen") and sim.monsters[0].state == "roaming")
	var stopped: Vector2 = sim.monsters[0].pos
	assert(not sim.toggle_defense_alert())
	var file := "user://defense_freeze_test.rrs"
	assert(Save.write_slot("t08",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(0.5)
	assert(sim.monsters[0].pos == stopped and sim.monsters[0].has("defense_frozen"))
	sim.advance(1.2)
	assert(not sim.monsters[0].has("defense_frozen") and sim.monsters[0].pos != stopped)
	assert(sim.monsters_repelled == 0 and not sim.finished and freezes == 1)
	assert(sim.toggle_defense_alert())
	sim.advance(0.5)
	assert(freezes == 1)
	Save.delete_slot(file)
	print("PASS: physical freezer fetch, temporary fictional Rock Monster pause, saved thaw and no objective/instant refreeze")
	quit()
