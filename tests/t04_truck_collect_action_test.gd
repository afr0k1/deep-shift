extends SceneTree
# Original order: claim -> committed resource -> Collect wait -> depart.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
var g
var truck := -1
var hits:Array = []
var dumps:Array = []
func _initialize()->void:call_deferred("_test")
func act(mode:String,c:Vector2i)->void:
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func tick(n:int)->void:
	for i in n:g.sim.advance(g.sim.STEP)
func spend(seconds:float)->void:
	g.sim.advance(seconds)
	g._update_fog()
func _test()->void:
	root.size=Vector2i(1050,650)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("t04")
	for row in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:act(row[0],row[1])
	act("dig",Vector2i(2,1));g.hud._transport_action.pressed.emit();spend(6.5)
	act("vehicle_truck",Vector2i(1,1));spend(7.)
	truck=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
	assert(truck>=0)
	g.sim.resource_handled.connect(func(cue,cell):if cue.begins_with("truck_load_"):hits.append([cue,cell]))
	g.sim.truck_unloaded.connect(func(actor,items,_clock):dumps.append([actor,items.duplicate()]))
	g.hud.priority_requested.emit("prioritize_haul")
	for cell in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:act("dig",cell)
	spend(10.5)
	var before_stock:int=g.sim.piles[Vector2i(9,2)].ore
	g.hud.priority_requested.emit("toggle_auto_collect")
	for i in 3000:
		tick(1)
		if hits.size()==1:break
	var worker:Dictionary=g.sim.workers[truck]
	assert(hits==[["truck_load_ore",Vector2i(9,2)]])
	assert(worker.cargo_units==["ore"] and int(g.sim.piles.get(hits[0][1],{}).get("ore",0))==before_stock-1)
	var at:Vector2=worker.pos
	var start:int=g.sim.elapsed_ticks
	assert(g.sim.truck_loading_remaining(worker)==1.0 and at==Vector2(worker.cell))
	assert(worker.state=="collecting" and not worker.path.is_empty(),"the reserved next route exists before departure")
	tick(4)
	assert(is_equal_approx(g.sim.truck_loading_remaining(worker),8./12.) and worker.pos==at)
	g.hud.time_requested.emit("pause")
	var keep:int=g.sim.elapsed_ticks
	for i in 5:g._process(.05)
	assert(g.sim.elapsed_ticks==keep and is_equal_approx(g.sim.truck_loading_remaining(worker),8./12.) and worker.pos==at)
	g.hud.time_requested.emit("pause")
	# Refuse impossible snapshots; accept old-style zero-progress inventory in transit.
	var good:=Save.capture("t04",g.sim)
	assert(Save._validate(good))
	for invalid in [-.5,1.1]:
		var broken:Dictionary=good.duplicate(true);broken.state.workers[truck].progress=invalid
		assert(not Save._validate(broken))
	var legacy:Dictionary=good.duplicate(true);legacy.state.workers[truck].progress=0.0
	assert(Save._validate(legacy))
	g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	worker=g.sim.workers[truck]
	assert(worker.pos==at and is_equal_approx(g.sim.truck_loading_remaining(worker),8./12.) and hits.size()==1)
	# Cancelling auto-collect releases the NEXT claim, not the mineral already loaded;
	# it still finishes its own contact exactly once before it can return to base.
	g.hud.priority_requested.emit("toggle_auto_collect")
	assert(worker.state=="hauling" and not worker.path.is_empty() and worker.cargo_units==["ore"])
	tick(8)
	assert(g.sim.elapsed_ticks-start==12 and worker.pos==at and g.sim.truck_loading_remaining(worker)==0.0)
	tick(1)
	assert(worker.pos!=at and g.sim.truck_loading_remaining(worker)==0.0)
	var total:int=g.sim.truck_delivered
	for i in 2000:
		if not dumps.is_empty():break
		tick(1)
	assert(dumps==[[truck,["ore"]]] and hits.size()==1 and g.sim.truck_delivered==total+1 and worker.cargo_units.is_empty())
	print("T04_TRUCK_COLLECT_ACTION_OK: debit then 12 parked ticks; 8/12 frozen, restored and cancellation-safe; next tick moved, exact one-unit delivery")
	g.queue_free();await process_frame;await process_frame;quit()
