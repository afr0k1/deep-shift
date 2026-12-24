extends SceneTree
## Actual m18 optional west seam versus the ordinary campaign quarry.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	game.set_process(false)
	var seam := Vector2i(1,3)
	assert(game.sim.staged_seam_remaining(seam) == 4 and game.sim.goal == 35)
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(not game.sim.auto_collect)
	var generic_impacts:Array[String]=[]
	var yield_counts:Array[int]=[]
	game.sim.excavation_sound.connect(func(cue:String,cell:Vector2i):
		if cell==seam:generic_impacts.append(cue))
	game.sim.staged_seam_yielded.connect(func(cell:Vector2i,foot:Vector2i,left:int):
		if cell==seam:
			assert((foot-cell).length_squared()==1)
			yield_counts.append(left))
	var old_piles := _ore_on_floor(game.sim)
	var old_stock: int = game.sim.ore
	_move(game,0,Vector2i(1,4))
	_order(game,seam)
	assert(_to(game,func(): return game.sim.staged_seam_remaining(seam) == 2,380),game.sim.message)
	assert(game.sim.cells[seam] == "ore" and _ore_on_floor(game.sim) == old_piles+2 and game.sim.ore == old_stock)
	assert(game.world._collapse_bursts.any(func(event): return event.node.name == "SeamMaterialChips"))
	_order(game,seam)
	assert(not game.sim.queued.has(seam))
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.staged_seams[seam] == 2)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.staged_seam_remaining(seam) == 2 and not game.sim.queued.has(seam))
	_order(game,seam)
	assert(_to(game,func(): return game.sim.staged_seam_remaining(seam) == 0,380))
	assert(game.sim.cells[seam] == "rubble" and _ore_on_floor(game.sim) == old_piles+4 and game.sim.ore == old_stock)
	assert(generic_impacts.is_empty() and yield_counts==[3,2,1,0],
		"Each real yield has one located material event, with no second generic hit or replay on Continue.")
	assert(not game.sim.finished)
	print("STAGED_SEAM_FRONTEND_OK: two actual yields before wall breaks, optional, stopped and continued, four total")
	quit(0)

func _ore_on_floor(sim) -> int:
	var total := 0
	for pile in sim.piles.values():
		total += int(pile.get("ore",0))
	return total

func _move(game, miner: int, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(miner)
	game.world.ground_command.emit(cell)
	assert(_to(game,func(): return game.sim.workers[miner].cell == cell,280),game.sim.message)

func _order(game, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(cell)

func _to(game, condition: Callable, frames: int) -> bool:
	for i in frames:
		if condition.call(): return true
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
	return condition.call()
