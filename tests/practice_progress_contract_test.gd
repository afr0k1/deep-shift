extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Slots=preload("res://game/campaign_slots.gd")
const Save=preload("res://game/mission_save.gd")
func _initialize():
	call_deferred("run")
func run():
	if not await verify():
		quit(1)
		return
	print("PRACTICE_PROGRESS_CONTRACT_OK legacy unknown, malformed bounded, finished legacy not earned, loss not earned, independent positions")
	quit()
func verify()->bool:
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds175"))
	var cfg:=ConfigFile.new()
	cfg.set_value("campaign","completed",["t01","t06"])
	assert(cfg.save("user://campaign.cfg")==OK)
	assert(Slots.profile(1).practices.is_empty())
	cfg.set_value("campaign","completed_practices",["m01","t06",31,{},null,"nonsense","t10","t10"])
	assert(cfg.save("user://campaign.cfg")==OK)
	assert(Slots.profile(1).practices==["t10"] and Slots.profile(1).completed==["t01","t06"])
	cfg.erase_section_key("campaign","completed_practices")
	assert(cfg.save("user://campaign.cfg")==OK)
	var g=Game.instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	assert(g.completed_practices.is_empty())
	g._start(Campaign.LASER_PRACTICE_ID)
	# Construct a legacy terminal practice payload through the serializer.
	# This fixture checks rehydration only; actual victories are separate native tests.
	g.sim.finished=true
	assert(Save.write_slot(g.current_id,g.sim,g.LASER_PRACTICE_SLOT)==OK)
	var terminal:=Save.read_slot(g.LASER_PRACTICE_SLOT)
	assert(not terminal.is_empty() and terminal.state.finished)
	g._show_menu()
	assert(g._restore_mission_slot(terminal))
	assert(g.sim.finished and not g._record_live_attempt)
	g._process(0.)
	assert(g.completed_practices.is_empty() and Slots.profile(1).practices.is_empty())
	g._show_menu()
	g._start(Campaign.LASER_PRACTICE_ID)
	g.sim.failed=true
	g._process(0.)
	assert(g.completed_practices.is_empty() and Slots.profile(1).practices.is_empty())
	g._show_menu()
	g._select_campaign_slot(2)
	assert(g.active_campaign_slot==2 and g.completed_practices.is_empty() and g._practice_slot(Campaign.LASER_PRACTICE_ID).is_empty())
	g._select_campaign_slot(1)
	assert(g.active_campaign_slot==1 and g.completed==["t01","t06"] and g.completed_practices.is_empty() and g._practice_slot(Campaign.LASER_PRACTICE_ID)==terminal)
	g.queue_free()
	await process_frame
	await process_frame
	return true
