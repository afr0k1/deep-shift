extends SceneTree
# Standard M09 starts three walkers; two receive actual movement orders before
# the idle miner is offered a wall and a naturally formed landslide.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const WALL=Vector2i(8,13)
const ROCKS=Vector2i(7,13)
var g
func _initialize():call_deferred("go")
func click(b:Button):
	assert(b.is_visible_in_tree())
	var p:=b.get_global_rect().get_center()
	var m:=InputEventMouseMotion.new();m.position=p;root.push_input(m,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
func order(c:Vector2i):g.hud.select_mode("dig");g.world.tile_pressed.emit(c)
func desk():
	if not g.hud._jobs_open:click(g.hud._job_disclosure)
	assert(g.hud._jobs_open)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.set_process(false)
	for preferred in [false,true]:
		g.menu.mission_selected.emit("m09");g.set_process(false)
		for t in 600:
			g._process(1./30.)
			if g.sim.cells.get(ROCKS)=="rubble":break
		assert(g.sim.cells[ROCKS]=="rubble" and g.sim.workers.size()==3)
		# Save without optional field is the exact historical shape.
		assert(g.sim.job_enabled("clear"))
		g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
		assert(g.current_id=="m09" and not g.sim.resource_priority.has("rubble_mode"))
		for i in 2:
			g.world.miner_pressed.emit(i);g.world.ground_command.emit(Vector2i(5+i,12))
		assert(g.sim.workers.filter(func(w):return w.state=="idle").size()==1)
		g._time_action("pause")
		var at:int=g.sim.elapsed_ticks
		order(WALL);order(ROCKS)
		assert(g.sim.queued==[WALL,ROCKS])
		desk()
		if preferred:click(g.hud._job_rows.clear[1])
		g._process(.5)
		assert(g.sim.elapsed_ticks==at)
		g._time_action("pause");g._process(.15)
		var worker:Dictionary=g.sim.workers[2]
		assert(worker.target==(ROCKS if preferred else WALL),"target "+str(worker.target))
		print("M09 concurrent choice; prefer rubble=",preferred," target=",worker.target," queue=",g.sim.queued)
		if preferred:
			click(g.hud._job_rows.clear[0])
			assert(worker.target==ROCKS and not g.sim.job_enabled("clear"))
			order(ROCKS);order(ROCKS)
			assert(worker.target!=ROCKS and ROCKS in g.sim.queued)
			g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
			assert(not g.sim.job_enabled("clear") and ROCKS in g.sim.queued)
			for t in 60:g._process(1./30.)
			assert(not g.sim.workers.any(func(w):return w.target==ROCKS))
			desk();click(g.hud._job_reset);assert(g.sim.job_enabled("clear"))
			for t in 600:
				g._process(1./30.)
				if g.sim.workers.any(func(w):return w.target==ROCKS):break
			assert(g.sim.workers.any(func(w):return w.target==ROCKS))
		g.hud.menu_requested.emit()
	print("RUBBLE_PRIORITY_OK old saves, pause, active work, cancellation, reload, reset and resumption")
	g.queue_free();await process_frame;await process_frame;quit()
