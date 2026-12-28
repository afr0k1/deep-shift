extends SceneTree
# Original briefing recommends far-bank infrastructure; its optional reuse
# must neither leak through darkness nor change the 15-stored-crystal objective.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Dock := Campaign.WATER_LOT_FAR_DOCK
const Berth := Vector2i(11,5)
const LegacyStockNear := [Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8), Vector2i(5,9), Vector2i(2,2), Vector2i(4,2), Vector2i(6,2), Vector2i(8,2), Vector2i(3,3), Vector2i(5,3), Vector2i(7,3), Vector2i(7,5), Vector2i(8,5)]
const StockNear := [Vector2i(2,6),Vector2i(4,6),Vector2i(6,6),Vector2i(5,7),Vector2i(6,8),Vector2i(5,9),Vector2i(3,3),Vector2i(5,3),Vector2i(7,3),Vector2i(7,5),Vector2i(8,5),Vector2i(8,7)]
var game

func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Campaign.entry("m11",game.completed).unlocked,"M11 requires an already-earned campaign profile")
	game.menu.mission_selected.emit("m11")
	var export_path := OS.get_environment("RR_WRITE_PRE_M11_DOCK")
	if export_path.is_empty():
		assert(game.sim.structures[Dock].kind=="docks" and not game.sim.structures[Dock].powered)
		assert(not game.sim.revealed.has(Dock) and not game.world.buildings.has(Dock))
		assert(not game.world.roads.has(Vector2i(12,3)))
	assert(game.sim.ore==15 and game.sim.crystals==0 and game.sim.goal==15 and game.sim.water_rescue_goal==0)
	assert(game.hud._objective.text.begins_with("На складе: 0/15 крист.") and not game.hud._objective.text.contains("доки"))
	for cell in StockNear.slice(0,6):
		act("dig",cell)
	assert(until(func(): return game.sim.crystals==6,55))
	for gate in [Vector2i(10,3),Vector2i(11,3)]:
		assert(game.sim.revealed.has(gate))
		act("dig",gate)
		assert(until(func(): return game.sim.cells[gate]=="floor",25))
	assert(game.sim.revealed.has(Dock) and game.sim.revealed.has(Berth))
	if not export_path.is_empty():
		assert(not game.sim.structures.has(Dock) and not game.world.buildings.has(Dock))
		game.hud.save_requested.emit()
		assert(Save.read_slot().state.ore==15)
		assert(FileAccess.open(export_path,FileAccess.WRITE).store_buffer(FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(Save.SLOT))))
		print("M11_PRE_DOCK_V31_WRITTEN")
		quit()
		return
	assert(game.world.buildings.has(Dock) and not game.sim.structures[Dock].powered and not game.sim.finished)
	act("dig",Dock)
	assert(game.sim.message.contains("без питания") and game.hud._transport_action.disabled)
	var crystal_before: int = game.sim.crystals
	act("vehicle_rider",Dock)
	assert(game.sim.crystals==crystal_before and not game.sim.workers.any(func(w): return w.state=="launching"))
	for gap in [Vector2i(4,8),Vector2i(6,8),Vector2i(10,3),Vector2i(11,3)]:
		clear_build_floor(gap)
		act("road",gap)
		assert(game.sim.roads.get(gap,false))
	assert(game.sim.ore==11 and not game.sim.structures[Dock].powered and not game.sim.finished)
	act("dig",Vector2i(12,4))
	clear_build_floor(Vector2i(12,4))
	game.hud.save_requested.emit()
	var partial := Save.read_checkpoint("m11")
	assert(partial.state.structures[Dock].kind=="docks" and not partial.state.structures[Dock].powered)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.buildings.has(Dock) and not game.sim.structures[Dock].powered)
	act("road",Vector2i(12,4))
	assert(game.sim.structures[Dock].powered and game.sim.ore==10 and not game.sim.finished)
	act("dig",Dock)
	assert(game.sim.message.contains("Дальние доки работают") and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	assert(until(func(): return game.sim.workers.any(func(w): return w.get("sailor",false)),35))
	var launch_stock: int = game.sim.crystals
	act("vehicle_rider",Dock)
	assert(game.sim.crystals==launch_stock-2)
	assert(until(func(): return game.sim.workers.any(func(w): return w.vehicle=="rapid_rider" and w.ferry_home==Berth and w.ferry_dock==Dock),35))
	if "--screenshot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		var center := Vector3(11.45,0.0,5.75)
		game.world.cam.position = center + Vector3(-3.9,7.7,-5.7)
		game.world.cam.look_at(center)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]) == OK)
	assert(until(func(): return game.sim.water_rescued==1,35) and not game.sim.finished)
	assert(game._unread_found==1 and game._unread_evacuations==0 and game._last_found_site==Dock and game._last_found_water and game._last_found_worker==game.sim.workers.size()-1)
	assert(game.hud._rescue_notice_badge.visible and (game.hud._rescue_notice_badge.text.contains("Найдено · 1") or game.hud._rescue_notice_badge.text.contains("Связь")))
	_notice_click(game.hud._rescue_notice_badge);await process_frame
	assert(game.hud._rescue_notice_panel.visible)
	for j in 8:
		if game.hud._rescue_notice_detail.text.contains("доставлен катером к докам"):break
		assert(game.hud._rescue_notice_next.visible);_notice_click(game.hud._rescue_notice_next);await process_frame
	assert(game._rescue_notice_kind=="found" and game.hud._rescue_notice_detail.text.contains("доставлен катером к докам"))
	var fog_before:Dictionary=game.sim.revealed.duplicate();var stock_before:int=game.sim.crystals
	_notice_click(game.hud._rescue_notice_focus);await process_frame;game._process(0.)
	var focus:Vector3=game.world.center+game.world.pan
	assert(Vector2i(roundi(focus.x),roundi(focus.z))==Dock and fog_before==game.sim.revealed and stock_before==game.sim.crystals)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit();game._process(0.)
	assert(game.current_id=="m11" and game.sim.water_rescued==1 and game._unread_found==0 and not game.hud._rescue_notice_badge.visible)
	print("M11_FOUND_NOTICE_WATER_OK actual safe dock arrival, camera focus, no duplicate after Continue")
	for cell in StockNear.slice(6):
		act("dig",cell)
	for c in [Vector2i(17,3),Vector2i(16,4),Vector2i(15,6)]:act("dig",c)
	assert(until(func(): return game.sim.crystals==14,65) and game.sim.delivered_crystals==16 and not game.sim.finished)
	act("dig",Vector2i(13,5))
	assert(until(func(): return game.sim.finished,35) and game.sim.crystals==15 and game.sim.oxygen_remaining>10)
	print("M11_FAR_DOCK_OK: ",game.sim.oxygen_remaining," air at 15 in stock; 5 ore for repaired path; rescue stayed optional")
	var old_path := OS.get_environment("RR_READ_PRE_M11_DOCK")
	if old_path.is_empty():
		old_path = "res://tests/fixtures/pre_far_dock_m11_v31.rrs"
	var old := Save.read_slot(old_path)
	assert(old.version == 31 and old.mission_id == "m11" and not old.state.structures.has(Dock))
	assert(game._restore_mission_slot(old))
	assert(not game.sim.structures.has(Dock) and not game.world.buildings.has(Dock) and not game.sim.roads.has(Vector2i(12,3)))
	for cell in LegacyStockNear.slice(6):
		act("dig",cell)
	assert(until(func(): return game.sim.finished,60) and game.sim.crystals == 15 and game.sim.water_rescued == 0)
	print("M11_GENUINE_V31_NO_DOCK_OK")
	quit()

func _notice_click(button:Button)->void:
	assert(button.is_visible_in_tree())
	var p:=button.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new();motion.position=p;root.push_input(motion,true)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;root.push_input(e,true)

func clear_build_floor(cell: Vector2i) -> void:
	assert(until(func(): return game.sim.cells[cell]=="floor" and not game.sim.piles.has(cell),30))
	var i: int = game.sim.workers.find_custom(func(w): return w.cell==cell)
	if i < 0: return
	var target := Vector2i(-1,-1)
	for direction in [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]:
		var neighbor: Vector2i = cell + direction
		if game.sim.cells.get(neighbor,"") == "floor" and game.sim.revealed.has(neighbor):
			target = neighbor
			break
	assert(target != Vector2i(-1,-1))
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(i)
	game.world.ground_command.emit(target)
	assert(until(func(): return game.sim.workers.all(func(w): return w.cell!=cell),20))

func act(action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)

func until(predicate: Callable, period: float) -> bool:
	for i in range(ceili(period * 10)):
		game.sim.advance(0.1)
		game._update_fog()
		if predicate.call():
			game._process(0.0)
			return true
	game._process(0.0)
	return predicate.call()
