extends "res://tests/support/screen_player.gd"
const WALL:=Vector2i(6,3)
const RUBBLE:=Vector2i(6,4)
const Save=preload("res://game/mission_save.gd")
func fetching(tool:String)->Array:
	return g.sim.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")==tool)
func equipped(tool:String)->Array:
	return g.sim.workers.filter(func(w):return w.get("tools",[]).has(tool))
func watch_pickup(tool:String,model_name:String)->void:
	var seen:=false
	var start:float=g.sim.elapsed_active_seconds()
	for frame in 1000:
		g._process(1./30.)
		for i in g.sim.workers.size():
			var w:Dictionary=g.sim.workers[i]
			if w.state=="fetching_tool" and w.get("tool_pending")==tool and w.cell==g.sim.base and w.path.is_empty() and w.progress>=.42:
				assert(not w.get("tools",[]).has(tool))
				var mesh:Node3D=g.world.miners[i].get_node_or_null("Suit/ArmRight/GripRight/"+model_name)
				if mesh!=null and mesh.visible:seen=true
		if equipped(tool).size()==1:
			assert(seen and equipped(tool)[0].cell==g.sim.base)
			print("M03_FIELD_TOOL_PICKUP_ART_OK ",tool," active seconds=",g.sim.elapsed_active_seconds()-start)
			return
	assert(false,"physical pickup missing "+tool)
func setup()->void:
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "read" in args or "legacy-read" in args or "shovel-read" in args or "cancel-read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03")
	else:
		g.completed=["m01"];g._show_menu();await process_frame
		await launch_row(2);g.set_process(false);g._process(0.)
		assert(g.current_id=="m03")
	if "legacy" in args:
		assert(not g.sim.strict_tools and equipped("hammer").is_empty())
		cell(WALL,KEY_H)
		g._process(.05)
		assert(fetching("hammer").is_empty() and g.sim.workers.any(func(w):return w.state=="reinforcing"))
		key(KEY_F5)
		print("M03_LEGACY_TOOLS absent, brace directly, actual slot saved")
		quit();return
	if "legacy-read" in args:
		assert(not g.sim.strict_tools and equipped("hammer").is_empty() and fetching("hammer").is_empty())
		clock_until("legacy brace",func():return g.sim.reinforced_walls.has(WALL),45.)
		assert(equipped("hammer").is_empty())
		print("M03_LEGACY_TOOLS_CONTINUE_OK immediate old work retained")
		quit();return
	assert(g.sim.strict_tools and g.sim.automatic_field_tools())
	if "cancel-read" in args:
		assert(equipped("hammer").size()==1 and equipped("shovel").size()==1 and g.sim.pending_wall_braces().is_empty() and not RUBBLE in g.sim.queued and not g.sim.reinforced_walls.has(WALL) and g.sim.rubble_depth[RUBBLE]==2)
		cell(RUBBLE,KEY_1)
		g._process(.05)
		assert(fetching("shovel").is_empty())
		clock_until("equipped worker clears after new order",func():return g.sim.cells[RUBBLE]=="floor",60.)
		print("M03_FIELD_TOOL_CANCEL_COLD_OK no cancelled work revived, equipped worker clears only a new order")
		quit();return
	if "cancel" in args:
		key(KEY_F6);await process_frame
		input_click(g.hud._service_jobs_button.get_global_rect().get_center());await process_frame
		assert(g.sim.service_jobs_enabled())
		var b:Button=g.hud._job_rows["brace"][0]
		input_click(b.get_global_rect().get_center());await process_frame
		assert(not g.sim.job_enabled("brace"))
		cell(WALL,KEY_H)
		for i in 12:g._process(.05)
		assert(WALL in g.sim.pending_wall_braces() and fetching("hammer").is_empty())
		input_click(b.get_global_rect().get_center());await process_frame;g._process(.05)
		assert(g.sim.job_enabled("brace") and fetching("hammer").size()==1)
		cell(WALL,KEY_H)
		assert(g.sim.pending_wall_braces().is_empty())
		clock_until("hammer collected even after cancelling wall work",func():return equipped("hammer").size()==1,30.)
		clock_until("real two falls",func():return g.sim.rubble_depth.get(RUBBLE,0)==2,40.)
		assert(not g.sim.reinforced_walls.has(WALL))
		cell(RUBBLE,KEY_1);g._process(.05)
		assert(fetching("shovel").size()==1)
		cell(RUBBLE,KEY_1)
		assert(not RUBBLE in g.sim.queued)
		clock_until("shovel collected even after cancelling clear work",func():return equipped("shovel").size()==1,30.)
		for i in 120:g._process(.05)
		assert(g.sim.rubble_depth[RUBBLE]==2 and not g.sim.reinforced_walls.has(WALL) and fetching("hammer").is_empty() and fetching("shovel").is_empty())
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("M03_FIELD_TOOL_CANCEL_SAVED priority held, two original falls, pending trips complete without reviving cancelled jobs")
		quit();return
	if "write" in args:
		assert(equipped("drill").size()==3 and equipped("hammer").is_empty() and equipped("shovel").is_empty())
		cell(Vector2i(3,7),KEY_1)
		cell(WALL,KEY_H)
		g._process(.05)
		assert(WALL in g.sim.pending_wall_braces() and fetching("hammer").size()==1)
		assert(not fetching("hammer")[0].path.is_empty() and equipped("hammer").is_empty())
		var w:Dictionary=fetching("hammer")[0]
		assert(w.target==g.sim.base and w.cell!=g.sim.base)
		for i in 4:g._process(.05)
		assert(fetching("hammer").size()==1 and equipped("hammer").is_empty())
		key(KEY_F5)
		var slot:Dictionary=Save.read_slot()
		assert(not slot.is_empty() and slot.state.resource_priority.auto_field_tools==true)
		for invalid in ["false","type","strict","lesson"]:
			var bad:Dictionary=slot.duplicate(true)
			match invalid:
				"false":bad.state.resource_priority.auto_field_tools=false
				"type":bad.state.resource_priority.auto_field_tools="true"
				"strict":bad.state.strict_tools=false
				"lesson":bad.mission_id="t02"
			assert(Save._prepare(bad).is_empty())
		print("M03_FIELD_HAMMER_SAVED actual depot route, pending wall, no pre-owned hammer; malformed feature flags rejected")
		quit();return
	if "read" in args:
		assert(WALL in g.sim.pending_wall_braces() and fetching("hammer").size()==1 and equipped("hammer").is_empty())
		watch_pickup("hammer","HammerTool")
		assert(equipped("hammer")[0].cell==g.sim.base)
		clock_until("physical brace",func():return g.sim.reinforced_walls.has(WALL),45.)
		assert(equipped("hammer").size()==1 and g.sim.pending_wall_braces().is_empty())
		assert(g.sim.rubble_depth.get(RUBBLE,0)>0 and g.sim.collapse_sources[WALL].bursts>0)
		print("M03_FIELD_HAMMER_COLD_OK remaining landslides=",g.sim.collapse_sources[WALL].bursts," stock=",g.sim.crystals)
		# A paused category can mark work but cannot dispatch a tool pickup.
		key(KEY_F6);await process_frame
		var b:Button=g.hud._job_rows["clear"][0]
		input_click(b.get_global_rect().get_center());await process_frame
		assert(not g.sim.job_enabled("clear"))
		cell(RUBBLE,KEY_1)
		for i in 30:g._process(.05)
		assert(RUBBLE in g.sim.queued and fetching("shovel").is_empty() and equipped("shovel").is_empty())
		input_click(b.get_global_rect().get_center());await process_frame;g._process(.05)
		assert(g.sim.job_enabled("clear") and fetching("shovel").size()==1 and equipped("shovel").is_empty())
		key(KEY_F5)
		assert(not Save.read_slot().is_empty())
		print("M03_FIELD_SHOVEL_SAVED paused category held pickup, resumed actual depot order")
		quit();return
	if "shovel-read" in args:
		assert(fetching("shovel").size()==1 and equipped("shovel").is_empty() and RUBBLE in g.sim.queued)
		watch_pickup("shovel","ShovelTool")
		assert(equipped("shovel")[0].cell==g.sim.base)
		clock_until("actual rubble removed",func():return g.sim.cells[RUBBLE]=="floor",60.)
		assert(equipped("shovel").size()==1 and not g.sim.rubble_depth.has(RUBBLE))
		print("M03_FIELD_SHOVEL_COLD_OK cleared original layers; no duplicate pickup")
		for c in [Vector2i(10,1),Vector2i(8,3),Vector2i(12,3),Vector2i(13,4)]:cell(c,KEY_1)
		clock_until("five crystals",func():return g.sim.finished,180.)
		assert(g.sim.crystals==5)
		print("M03_FIELD_TOOLS_VICTORY_OK 5/5")
		quit();return
	assert(false,"expected test mode")
