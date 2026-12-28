extends SceneTree

const Save = preload("res://game/mission_save.gd")
const Sim = preload("res://game/mine_sim.gd")
const Game = preload("res://game/main.tscn")
const FIXTURES = "res://tests/fixtures/"
const DELIVERY = "pre_hold_up_quota_m05_v31.rrs"

func _initialize():
	call_deferred("_test")

func _test():
	var total := 0
	for name in DirAccess.get_files_at(FIXTURES):
		if not name.ends_with(".rrs"): continue
		var loaded := Save.read_slot(FIXTURES+name)
		assert(not loaded.is_empty(), name)
		assert(Save.restore(Sim.new(),loaded), name)
		var restored:=Sim.new()
		assert(Save.restore(restored,loaded) and restored.expedition_walls_opened()==-1,name)
		assert(restored.expedition_areas_discovered()==(-1 if restored.fog_enabled else -2),name)
		assert(restored.expedition_ore_delivered()==-1 and restored.expedition_buildings_completed()==-1,name)
		assert(not restored.light_guard_available() and not restored.workers.any(func(w):return w.get("tools",[]).has("light_guard") or w.has("light_guard_spent") or w.get("tool_pending","")=="light_guard"),name)
		total += 1
	assert(total >= 48)
	var bytes := FileAccess.get_file_as_bytes(FIXTURES+DELIVERY)
	var original = bytes_to_var(bytes.slice(Save.HEADER_BYTES))
	assert(not original.state.has("share_builder_with_collection"))
	assert(not Save._prepare(original).is_empty() and not original.state.has("share_builder_with_collection"))
	for bad in ["missing","extra","type"]:
		var injected = original.duplicate(true)
		match bad:
			"missing": injected.state.erase("workers")
			"extra": injected.state.unrecognized_field = false
			"type": injected.state.share_builder_with_collection = 0
		assert(Save._prepare(injected).is_empty(), bad)

	# Never replace a live slot; frontend run requires its own test profile.
	assert(not FileAccess.file_exists(Save.SLOT) and not FileAccess.file_exists(Save.SLOT+".bak"))
	var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	var damaged := bytes.duplicate()
	damaged[Save.HEADER_BYTES] ^= 1
	file.store_buffer(damaged)
	file.close()
	assert(Save.read_slot().is_empty())
	file = FileAccess.open(Save.SLOT,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(game.menu._continue_available and not game.menu._continue_button.disabled)
	await process_frame
	var point:Vector2=game.menu._continue_button.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	for pressed in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT;click.position=point;click.pressed=pressed
		root.push_input(click,true)
	await process_frame
	assert(game.world.visible and game.current_id == "m05")
	var start: int = game.sim.delivered_crystals
	assert(start == 4 and game.sim.workers.any(func(w): return w.state == "hauling"))
	for i in 7200:
		game._process(1.0/60)
		if game.sim.delivered_crystals > start: break
	assert(game.sim.delivered_crystals == 5)
	assert(Save.write_slot("m05",game.sim) == OK and Save.read_slot().state.delivered_crystals == 5)
	assert(game.sim.expedition_walls_opened()==-1 and Save.read_slot().state.expedition_history.is_empty())
	assert(game.sim.expedition_areas_discovered()==(-1 if game.sim.fog_enabled else -2) and Save.read_slot().state.expedition_area_history.is_empty())
	assert(game.sim.expedition_ore_delivered()==-1 and game.sim.expedition_buildings_completed()==-1 and Save.read_slot().state.expedition_economy_history.is_empty())
	print("ARCHIVED_SLOT_COMPAT_OK: %d files loaded/restored; malformed state and damaged envelope rejected; Continue M05 delivery 4 -> 5, saved again." % total)
	quit()
