extends SceneTree
# Real Rocky Horror raid, no synthetic monster, then a Save/Continue boundary.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var events:Array[String]=[]
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var game:=Game.instantiate()
	root.add_child(game)
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m25")
	game.set_process(false)
	game.sim.creature_audio_event.connect(func(cue,_cell):events.append(cue))
	game.hud.priority_requested.emit("toggle_auto_collect")
	var before:=stock(game)
	assert(not events.has("monster_crunch"))
	for i in 1200:
		game.sim.advance(.05)
		if stock(game)<before:break
	assert(stock(game)==before-1 and events.count("monster_crunch")==0)
	assert(game.sim.monsters.any(func(m):return m.has("rock_meal_remaining")))
	assert(events.has("monster_roar") and (events.has("rock_monster_step") or events.has("ice_monster_step") or events.has("lava_monster_step")))
	game.hud.save_requested.emit()
	var recorded:=events.duplicate()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(events==recorded and stock(game)==before-1)
	for i in 30:
		game.sim.advance(.05)
		if events.count("monster_crunch")>0:break
	assert(events.count("monster_crunch")==1 and stock(game)==before-1)
	game.hud.save_requested.emit();recorded=events.duplicate()
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(events==recorded and stock(game)==before-1)
	print("CREATURE_EVENTS_OK: actual crystal consumption exactly once and no save/restore replay")
	quit()
func stock(game)->int:
	var count:int=game.sim.crystals
	for pile in game.sim.piles.values():count+=pile.crystal
	return count
