extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size=Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m11")
	var dock := Vector2i(3,10)
	for seam in [Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8),
			Vector2i(5,9), Vector2i(2,2), Vector2i(4,2), Vector2i(6,2), Vector2i(8,2)]:
		_action(game,"dig",seam)
	# Wait for the actual funded stock, not the old excavation stopwatch.
	for i in 1150:
		if game.sim.crystals == 10 or game.sim.failed:
			break
		_tick(game,1)
	assert(game.sim.crystals == 10 and not game.sim.failed)
	var full_dock:bool="--full-dock" in OS.get_cmdline_user_args() or (DisplayServer.get_name()!="headless" and "--compact" not in OS.get_cmdline_user_args())
	for build in [["power_station",2,8],["support_station",2,7],["teleport_pad",2,9],["road",2,10]]:
		_action(game,build[0],Vector2i(build[1],build[2]))
	if full_dock:
		game.hud.select_mode("docks")
		game.hud.dock_orientation_requested.emit()
		assert(game.world.dock_preview_enabled and game._dock_facing==Vector2i.RIGHT)
		_action(game,"docks",dock)
		assert(game.sim.construction_sites.has(dock),game.sim.message)
		for _i in 1500:
			_tick(game,1)
			if game.sim.structures.has(dock) and game.sim.workers.all(func(w):return w.cell!=dock) and game.sim.workers.any(func(w):return w.state=="idle"):break
	else:
		_action(game,"docks",dock)
	assert(game.sim.structures.get(dock,{}).get("powered",false),game.sim.message)
	var rapid:bool="--rapid" in OS.get_cmdline_user_args()
	var kind: String = "rapid_rider" if rapid else "cargo_carrier"
	var order: String = "vehicle_rider" if rapid else "vehicle_cargo_carrier"
	var cost := 2 if rapid else 4
	assert(game.hud._mode_selectable(order))
	_action(game,"dig",dock)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	_tick(game,160)
	assert(game.sim.workers.any(func(w): return w.get("sailor",false)))
	var before: int = game.sim.crystals
	_action(game,order,dock)
	var sailor: int = game.sim.workers.find_custom(func(w): return w.state == "launching")
	assert(sailor >= 0 and game.sim.crystals == before - cost)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id=="m11" and game.sim.workers[sailor].state=="launching")
	for i in 250:
		if game.sim.workers[sailor].vehicle==kind:break
		_tick(game,1)
	var vessel: Dictionary = game.sim.workers[sailor]
	assert(vessel.vehicle == kind and vessel.sailor and game.sim.cells[vessel.cell] == "water")
	if full_dock:assert(vessel.ferry_home==Vector2i(4,10) and vessel.cell==Vector2i(4,10))
	assert(game.sim.vehicle_return_value(sailor)==cost and game.sim.crystals == before - cost)
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(not game.sim.auto_collect)
	game.world.render(game.sim)
	if not rapid:assert(game.world.fleets[sailor].find_child("DeckCargo",true,false) != null)
	var next := Vector2i(-1,-1)
	var launch: Vector2i = vessel.cell
	for d in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
		var p: Vector2i = launch + d
		if game.sim.cells.get(p,"") == "water" and game.sim.revealed.has(p):
			next = p
			break
	assert(next != Vector2i(-1,-1))
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(sailor)
	if rapid:
		game.hud.rapid_rider_mode_requested.emit()
		assert(game.sim.rapid_rider_manual(sailor),str(vessel))
	game.world.ground_command.emit(next)
	_tick(game,60)
	assert(game.sim.workers[sailor].cell == next and game.sim.crystals == before - cost and not game.sim.finished,str([game.sim.workers[sailor],next,game.sim.crystals,before-cost]))
	game._sync_structure_inspection()
	assert(game.hud._return_action.visible and game.hud._return_action.disabled)
	game.world.ground_command.emit(launch)
	_tick(game,90)
	assert(game.sim.workers[sailor].cell==launch)
	# Toggle power via actual selected dock in HUD.
	_action(game,"dig",dock)
	game.hud.structure_power_requested.emit()
	assert(not game.sim.structures[dock].powered)
	game.world.vehicle_pressed.emit(sailor)
	assert(game.hud._return_action.visible and game.hud._return_action.disabled)
	_action(game,"dig",dock)
	game.hud.structure_power_requested.emit()
	assert(game.sim.structures[dock].powered)
	game.world.vehicle_pressed.emit(sailor)
	if rapid and full_dock:
		game.world.ground_command.emit(dock)
		assert(game._selected_miner==sailor and game.sim.rapid_rider_berth(sailor)==launch)
	game.hud.save_requested.emit()
	assert(Save.read_slot().version==Save.WATER_RETURN_VERSION)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	game.hud.select_mode("dig")
	if rapid and full_dock:game.world.miner_pressed.emit(sailor)
	else:game.world.vehicle_pressed.emit(sailor)
	assert(game.hud._return_action.visible and not game.hud._return_action.disabled,str([game.sim.message,game.sim.workers,game.sim._water_return_site(game.sim.workers[sailor])]))
	var site:Dictionary=game.sim._water_return_site(game.sim.workers[sailor])
	var pile:Vector2i=site.land
	var deposited:int=game.sim.delivered_crystals
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args[-1].ends_with(".png"):
		game._process(0.0)
		var center:=Vector3(3.6,.25,10)
		game.world.cam.position=center+Vector3(3.5,4.7,3.8)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Before.png"))==OK)
	var departures:Array=[]
	game.sim.vehicle_teleported.connect(func(cue,cell):
		if cue=="teleport_depart":departures.append(cell))
	game.hud._return_action.pressed.emit()
	assert(departures==[launch])
	assert(game.sim.workers[sailor].vehicle=="" and not game.sim.workers[sailor].has("water_paid_crystals"))
	assert(game.sim.piles[pile].return_crystal==cost and game._selected_miner==sailor)
	assert(game.sim.crystals==before-cost and game.sim.delivered_crystals==deposited)
	if DisplayServer.get_name()!="headless" and args[-1].ends_with(".png"):
		game._process(0.0)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(not game.sim.request_return_vehicle(sailor) and departures==[launch])
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.piles[pile].return_crystal==cost and not game.sim.request_return_vehicle(sailor))
	_action(game,"collect",pile)
	for i in 1000:
		_tick(game,1)
		if not game.sim.piles.has(pile) and game.sim.crystals==before:break
	assert(game.sim.crystals==before and game.sim.delivered_crystals==deposited and not game.sim.piles.has(pile),str([game.sim.crystals,before,game.sim.delivered_crystals,deposited,game.sim.piles]))
	print("WATER_RETURN_FRONTEND_OK ",kind," full=",full_dock," paid=",cost," actual dock, power, motion, restored receipt, HUD return, physical collection")
	quit(0)

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
