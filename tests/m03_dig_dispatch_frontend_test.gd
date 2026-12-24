extends SceneTree

# Same unmodified M03 mission, plain 1× wall order, both roster permutations.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const WEST := Vector2i(4,4)
const EAST := Vector2i(12,4)
const WALL := Vector2i(8,3)
const DT := 1.0/60.0
var g

func _initialize() -> void: call_deferred("_test")

func _move(index:int, cell:Vector2i) -> void:
	g.hud.select_mode("dig"); g.world.miner_pressed.emit(index); g.world.ground_command.emit(cell)
	for frame in 1400:
		g._process(DT)
		if g.sim.workers[index].cell == cell and g.sim.workers[index].state == "idle": return
	assert(false,"Staging order failed: %s" % cell)

func _test() -> void:
	var elapsed := []
	for arrangement in [[WEST,EAST,1],[EAST,WEST,0],[EAST,EAST,0]]:
		g=Game.instantiate(); root.add_child(g); await process_frame; g.set_process(false)
		g.completed=Campaign.PLAYABLE.keys(); g.menu.mission_selected.emit("m03")
		_move(2,Vector2i(1,7)); _move(0,arrangement[0]); _move(1,arrangement[1]);
		assert(g.sim.rubble_depth[Vector2i(6,4)] == 2 and g.sim.cells[WALL] == "crystal")
		g.hud.select_mode("dig");g.world.tile_pressed.emit(WALL)
		var frames := 0
		for i in 1000:
			g._process(DT)
			var selected:int=g.sim.workers.find_custom(func(w): return w.target==WALL)
			if selected < 0: continue
			assert(selected==arrangement[2],"Choose clean approach; preserve roster order on equal ETA")
			var w:Dictionary=g.sim.workers[selected]
			if w.state=="digging" and w.progress>0:
				assert(w.cell==Vector2i(8,4));frames=i+1;break
		assert(frames>0 and frames<430,"Stock terrain approach should beat the 502-frame rubble route")
		elapsed.append(frames);g.queue_free();await process_frame;await process_frame
	assert(absi(elapsed[0]-elapsed[1])<=2)
	print("M03_DIG_DISPATCH_OK frames (west/east, east/west, tie): ",elapsed);quit()
