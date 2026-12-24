extends SceneTree

const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size=Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	if not _expect(game.current_id == "m02" and game.sim.classic_power, "start Path to Power from unlocked mission menu"):
		return
	_click(game,"upgrade",game.sim.base)
	for i in game.sim.workers.size():
		var w=game.sim.workers[i]
		if w.cell==Vector2i(2,5):game.sim.request_move(i,Vector2i(3,3))
	for j in 400:game.sim.advance(1./30.)
	for road in [Vector2i(2,5),Vector2i(2,6),Vector2i(3,6)]:
		_click(game,"road",road)
		assert(game.sim.construction_sites.has(road))
		for k in 2000:
			game.sim.advance(1./30.)
			if game.sim.roads.has(road):break
		assert(game.sim.roads.has(road))
	var s=game.sim
	var target=Vector2i(4,6)
	var stock_before:int=s.ore
	_click(game,"road",target)
	assert(s.construction_sites.has(target))
	assert(_until(game,func():return s.workers.any(func(w):return w.supply_site==target and w.state=="supply_deliver"),20))
	_click(game,"road",target) # cancel after cargo is actually reserved
	assert(not s.construction_sites.has(target) and s.workers.all(func(w):return w.supply_site!=target))
	assert(s.ore==stock_before)
	_click(game,"road",target)
	assert(s.construction_sites.has(target))
	var carrier=-1
	var tick=0
	var actual=[]
	var started=-1
	var arrived=-1
	var path=[]
	var saved=false
	for k in 3000:
		s.advance(s.STEP);tick+=1
		if carrier<0:
			for id in s.workers.size():
				var w=s.workers[id]
				if w.supply_site==target and w.state=="supply_deliver":
					carrier=id;started=tick;path=w.path.duplicate();break
		if carrier>=0:
			if not saved and s.workers[carrier].cell==Vector2i(2,5):
				var open_path:Array=s.workers[carrier].path.duplicate()
				var stock=Vector2i(s.ore,s.crystals)
				game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
				s=game.sim
				assert(s.workers[carrier].supply_site==target and s.workers[carrier].cargo=="ore" and s.workers[carrier].path==open_path)
				assert(Vector2i(s.ore,s.crystals)==stock);saved=true
			var worker=s.workers[carrier]
			if worker.cell!=s.base and (actual.is_empty() or actual.back()!=worker.cell):actual.append(worker.cell)
			if arrived<0 and worker.cell==target:arrived=tick
		if s.roads.has(target):break
	assert(s.ore==stock_before-2 and not s.construction_sites.has(target))
	assert(saved and path==[Vector2i(2,5),Vector2i(2,6),Vector2i(3,6),target])
	assert(carrier>=0 and s.roads.has(target) and arrived>started and actual==path)
	assert(arrived-started==185,"Fixed tick cargo travel over three built roads")
	print("M02_DELIVERY route=",path," feet=",actual," travel ticks=",arrived-started," site finished at=",tick," stock=",s.ore)
	quit()
func _click(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _until(game, phase: Callable, cap_seconds: float) -> bool:
	for i in ceili(cap_seconds/0.05):
		if phase.call(): return true
		if game.sim.failed: return false
		game.sim.advance(0.05)
	return phase.call()

func _expect(condition: bool, label: String) -> bool:
	if not condition:
		push_error(label)
		quit(1)
	return condition
