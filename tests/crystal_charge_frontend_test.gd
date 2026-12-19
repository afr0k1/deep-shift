extends SceneTree
## Real campaign room: powered branch through deliberate depletion, recharge and relight.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const MissionSave := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if FileAccess.file_exists(MissionSave.SLOT):
		push_error("Run this save/continue test with an isolated user data directory.")
		quit(1)
		return
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m16")
	game.set_process(false)
	var audio_check:=OS.get_cmdline_user_args().has("--verify-audio") and DisplayServer.get_name()!="headless"
	var events:Array[String]=[]
	game.sim.mechanism_audio_event.connect(func(cue,_cell):events.append(cue))
	var capture:=AudioEffectCapture.new()
	if audio_check:
		root.size=Vector2i(1280,720)
		capture.buffer_length=8
		AudioServer.add_bus_effect(0,capture)
		game._apply_graphics({"music_volume":0,"sound_volume":75})
	var plant := Vector2i(2,8)
	var support := Vector2i(2,7)
	var seam := Vector2i(5,8)
	assert(game.sim.battery_mode and game.sim.recharge_cells.has(seam))
	assert(game.world._recharge_nodes.has(seam))
	_act(game,"power_station",plant)
	assert(not game.sim.structures[plant].powered)
	_act(game,"dig",plant)
	assert(game._energy_context() == "station")
	var charged: int = game.sim.crystals
	game.hud.energy_requested.emit()
	assert(game.sim.crystals == charged-1 and not game.sim.structures[plant].powered)
	assert(_advance_until(game,func(): return game.sim.structures[plant].powered,180))
	assert(events.count("fuel_insert")==1)
	_act(game,"support_station",support)
	assert(game.sim.structures[support].powered)
	assert(_advance_until(game,func(): return game.sim.workers.any(func(w): return w.state == "spent_return" and w.cargo == "discharged"),410))
	assert(game.sim.discharged_crystals == 0 and not game.sim.structures[support].powered)
	assert(events.count("crystal_depleted")==1)
	_resume_from_menu(game)
	assert(game.sim.workers.any(func(w): return w.state == "spent_return" and w.cargo == "discharged"))
	assert(game.sim.discharged_crystals == 0 and not game.sim.structures[support].powered)
	game._process(0.0)
	assert(game.world.miners.any(func(m): return m.has_node("BatteryCargo") and m.get_node("BatteryCargo").visible))
	assert(_advance_until(game,func(): return game.sim.discharged_crystals == 1,160))
	assert(game.sim.delivered_crystals == 0)
	# Select ordinary floor: no seam action and no resources consumed.
	_act(game,"dig",Vector2i(4,8))
	assert(game._energy_context() == "")
	game.hud.energy_requested.emit()
	assert(game.sim.discharged_crystals == 1)
	# A known seam without a fully surveyed route cannot reserve the crystal.
	var old_fog: bool = game.sim.fog_enabled
	var old_revealed: Dictionary = game.sim.revealed.duplicate()
	game.sim.fog_enabled = true
	game.sim.revealed = {seam:true,game.sim.base:true}
	_act(game,"dig",seam)
	assert(game._energy_context() == "seam")
	game.hud.energy_requested.emit()
	assert(game.sim.discharged_crystals == 1 and not game.sim.workers.any(func(w): return w.state in ["battery_pickup", "recharge_deliver"]))
	# Opening the surveyed path, rather than only knowing the target, enables the same HUD order.
	game.sim.fog_enabled = old_fog
	game.sim.revealed = old_revealed
	_act(game,"dig",seam)
	assert(game._energy_context() == "seam")
	charged = game.sim.crystals
	game.hud.energy_requested.emit()
	assert(game.sim.discharged_crystals == 0)
	assert(_advance_until(game,func(): return game.sim.workers.any(func(w): return w.state == "recharging"),190))
	game._process(0.0)
	assert(game.world._recharge_nodes[seam].get_node("Cradle/ChargingSample").visible)
	assert(events.count("recharge_ready")==0)
	if audio_check:
		var center:=Vector3(seam.x,.35,seam.y)
		game.world.cam.position=center+Vector3(1.7,4.2,3.8)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		game.sim.advance(.12)
		game._sync_mine_foley(.2)
		assert(game._extra_machine_players["recharge_hum_loop"].playing)
		capture.clear_buffer()
		await create_timer(.34).timeout
		var peak:=0.0
		for f in capture.get_buffer(capture.get_frames_available()):peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
		assert(peak>.004 and peak<.5)
		game._open_pause_menu()
		assert(not game._extra_machine_players["recharge_hum_loop"].playing)
		game._close_pause_menu()
		game._sync_mine_foley(.2)
		assert(game._extra_machine_players["recharge_hum_loop"].playing)
		print("RECHARGE_AUDIO_NATIVE_OK active seam hum and pause, peak ",peak)
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args[-1].ends_with(".png"):assert(root.get_texture().get_image().save_png(args[-1])==OK)
	_resume_from_menu(game)
	assert(game.sim.workers.any(func(w): return w.state == "recharging" and w.cargo == "discharged"))
	assert(events.count("recharge_ready")==0)
	assert(game.sim.crystals == charged and not game.sim.structures[support].powered)
	assert(_advance_until(game,func(): return game.sim.crystals == charged+1,190))
	assert(events.count("recharge_ready")==1)
	if audio_check:
		game._sync_mine_foley(.2)
		assert(not game._extra_machine_players["recharge_hum_loop"].playing)
	assert(game.sim.delivered_crystals == 0 and not game.sim.structures[support].powered)
	_act(game,"dig",plant)
	game.hud.energy_requested.emit()
	assert(_advance_until(game,func(): return game.sim.structures[support].powered,180))
	assert(game.sim.crystals == charged and game.sim.discharged_crystals == 0 and game.sim.delivered_crystals == 0)
	assert(events.count("fuel_insert")==2)
	MissionSave.delete_slot()
	print("CRYSTAL_CHARGE_FRONTEND_OK: m16 depot deliveries, plant depletion, visible charging cradle, unseen route refusal, two menu resumes and relit support")
	quit(0)

func _resume_from_menu(game) -> void:
	game.hud.save_requested.emit()
	assert(not MissionSave.read_slot().is_empty())
	game.hud.menu_requested.emit()
	assert(game.menu.visible and not game.world.visible)
	game.menu.continue_requested.emit()
	assert(game.current_id == "m16" and game.world.visible and not game.menu.visible)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _advance_until(game, predicate: Callable, frames: int) -> bool:
	for i in frames:
		if predicate.call(): return true
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
	return predicate.call()
