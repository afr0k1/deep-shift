extends "res://tests/support/screen_player.gd"
## Six isolated Godot processes: fast, slow, finished, air, cold, malformed.
## The initial M05 slot is genuine historical binary material, not fabricated play.
const Save=preload("res://game/mission_save.gd")
const Legacy="res://tests/fixtures/pre_hold_up_quota_m05_v31.rrs"
const Winner="user://qa_m05_first_victory.rrs"
const Result=preload("res://game/campaign_result.gd")
const CleanProfile="user://qa_clean_result_profile.cfg"
const sizes=[Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]

func press(b:Button):
	assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;await process_frame

func find_button(n:Node,caption:String)->Button:
	if n is Button and n.text==caption:return n
	for child in n.get_children():
		var found:=find_button(child,caption)
		if found!=null:return found
	return null

func file_copy(src:String,dst:String):
	var bytes:=FileAccess.get_file_as_bytes(src);assert(not bytes.is_empty())
	var f:=FileAccess.open(dst,FileAccess.WRITE);assert(f!=null);f.store_buffer(bytes);f.close()

func fixture():
	var cfg:=ConfigFile.new()
	cfg.set_value("campaign","completed",["m01","m02","m03","m05"])
	assert(cfg.save("user://campaign.cfg")==OK)

func record_current(id:String)->Dictionary:
	var s=g.sim;var r:Dictionary=g.last_mission_results.get(id,{})
	assert(not r.is_empty() and s.finished and not s.failed)
	var count:=0
	for c in s.structures:
		if (not s.fog_enabled or s.revealed.has(c)) and s.structures[c].kind in s.BUILDINGS:count+=1
	assert(r.ticks==s.elapsed_ticks and r.crystals==s.crystals and r.delivered==s.delivered_crystals and r.ore==s.ore and r.crew==s.active_worker_count() and r.buildings==count)
	if s.oxygen_remaining<0:
		assert(r.oxygen_kind=="none" and r.oxygen==-1)
	elif s.oxygen_capacity>0:
		assert(r.oxygen_kind=="percent" and r.oxygen==clampi(roundi(100.*s.oxygen_remaining/s.oxygen_capacity),1 if s.oxygen_remaining>0 else 0,100))
	else:assert(r.oxygen_kind=="seconds" and r.oxygen==ceili(s.oxygen_remaining))
	assert(r.walls==s.expedition_walls_opened() and r.areas==s.expedition_areas_discovered() and r.ore_delivered==s.expedition_ore_delivered() and r.built==s.expedition_buildings_completed())
	print("REAL_RESULT_MATCH ",id," ",r)
	return r.duplicate(true)

func m05(slow:bool):
	await press(g.menu._continue_button);g.set_process(false)
	var s=g.sim;assert(g.current_id=="m05" and not s.finished and s.delivered_crystals==4)
	if slow:
		for i in 300:g._process(1./30.)
	for wave in 35:
		if s.finished or s.failed:break
		var choices:Array=[]
		for c in s.revealed:
			if s.cells[c] in ["crystal","wall"] and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(i,j):return (s.cells[i]=="crystal") if s.cells[i]!=s.cells[j] else i.distance_squared_to(s.base)<j.distance_squared_to(s.base))
		for c in choices.slice(0,3):
			g.world.focus_cell(c,8.,-.7);g.world.render(s,0.);cell(c,KEY_1)
		for i in 120:g._process(1./30.)
	assert(s.finished,str([s.delivered_crystals,s.goal,s.revealed.size(),s.failed]))

func disk_results()->Dictionary:
	var cfg:=ConfigFile.new();assert(cfg.load(g._campaign_path(g.SAVE_PATH))==OK)
	return cfg.get_value("campaign","last_mission_results",{})

func result_menu():
	await press(g.hud._report_menu);assert(g.menu.visible)
	if g.menu._page!="home":key(KEY_ESCAPE);await process_frame
	assert(g.menu._page=="home")

func switch_to(position:int):
	assert(g.menu._page=="home");await press(g.menu._campaign_slot_button)
	assert(g.menu._page=="slots")
	await press(g.menu._campaign_slot_rows[position-1]);assert(g.active_campaign_slot==position and g.menu._page=="home")

func damage_test_profile():
	file_copy("user://campaign.cfg",CleanProfile)
	var cfg:=ConfigFile.new();assert(cfg.load("user://campaign.cfg")==OK)
	var results:Dictionary=cfg.get_value("campaign","last_mission_results",{})
	var valid:Dictionary=results.m04.duplicate(true)
	var m05:Dictionary=results.m05.duplicate(true)
	for key in ["ticks","crystals","crew","buildings","walls","areas","ore_delivered","built","oxygen"]:
		var wrong:=valid.duplicate(true);wrong[key]=2147483647
		assert(not Result.valid(wrong),"Oversized "+key)
	for key in valid:
		var missing:=valid.duplicate(true);missing.erase(key)
		assert(not Result.valid(missing),"Missing "+key)
	var wrong_type:=valid.duplicate(true);wrong_type.ticks=float(valid.ticks)
	assert(not Result.valid(wrong_type))
	var no_fog:=valid.duplicate(true);no_fog.areas=-2
	assert(Result.valid(no_fog) and Result.format_record(no_fog).contains("без тумана"))
	var unknown:=valid.duplicate(true);unknown.ticks=-1;unknown.areas=-1;unknown.walls=-1;unknown.built=-1;unknown.ore_delivered=-1
	assert(Result.valid(unknown) and Result.format_record(unknown).contains("не записано"))
	m05.ticks=float(m05.ticks)
	results.m05=m05
	results.m01=valid.duplicate(true);results.m01.crew=257
	results.m02=valid.duplicate(true);results.m02.extra=1
	results.m03=valid.duplicate(true);results.m03.areas=-3
	results.m25=valid.duplicate(true)
	results.t01=valid.duplicate(true)
	results.unknown=valid.duplicate(true)
	var completed:Array=cfg.get_value("campaign","completed",[]);completed.append("t01")
	cfg.set_value("campaign","completed",completed)
	cfg.set_value("campaign","last_mission_results",results)
	assert(cfg.save("user://campaign.cfg")==OK)

func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds164-results"),"disposable profile required")
	var phase:=OS.get_cmdline_user_args()[0]
	if phase=="fast":
		assert(not FileAccess.file_exists("user://campaign.cfg"));fixture();file_copy(Legacy,Save.SLOT)
	elif phase=="slow":file_copy(Legacy,Save.SLOT)
	elif phase=="finished":file_copy(Winner,Save.SLOT)
	elif phase=="malformed":damage_test_profile()
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	match phase:
		"fast":
			assert(g.completed.has("m05") and g.last_mission_results.is_empty() and g.best_mission_ticks.is_empty())
			await m05(false)
			var r:=record_current("m05")
			assert(r.ticks>0 and g.best_mission_ticks.m05==r.ticks and disk_results().m05==r)
			assert(Save.write_slot("m05",g.sim,Winner)==OK)
			await result_menu()
			print("LAST_RESULT_FAST_OK ",r.ticks)
		"slow":
			var prior:Dictionary=g.last_mission_results.m05.duplicate(true)
			var best:int=g.best_mission_ticks.m05
			assert(prior.ticks==best and disk_results().m05==prior)
			var disk_before:=FileAccess.get_sha256(g.SAVE_PATH)
			var blocked:=ProjectSettings.globalize_path(g.SAVE_PATH+".tmp")
			assert(DirAccess.make_dir_absolute(blocked)==OK)
			await m05(true)
			var r:=record_current("m05")
			assert(r.ticks>prior.ticks and g.best_mission_ticks.m05==best and g._profile_unwritten)
			assert(FileAccess.get_sha256(g.SAVE_PATH)==disk_before and disk_results().m05==prior)
			assert(DirAccess.remove_absolute(blocked)==OK)
			await press(g.hud._profile_retry)
			assert(not g._profile_unwritten and disk_results().m05==r)
			await result_menu()
			print("LAST_RESULT_SLOW_RETRY_OK ",[best,r.ticks])
		"finished":
			var before:Dictionary=g.last_mission_results.duplicate(true);var best:Dictionary=g.best_mission_ticks.duplicate(true)
			assert(before.m05.ticks>best.m05 and Save.read_slot().state.finished)
			var hash:=FileAccess.get_sha256(g.SAVE_PATH)
			await press(g.menu._continue_button);g.set_process(false)
			assert(g.sim.finished and g.sim.elapsed_ticks==best.m05)
			g._process(1./30.)
			assert(before==g.last_mission_results and best==g.best_mission_ticks and FileAccess.get_sha256(g.SAVE_PATH)==hash)
			print("LAST_RESULT_ALREADY_FINISHED_F5_OK")
		"air":
			await launch_row(3,true);g.set_process(false);g._process(0.)
			assert(g.current_id=="m04" and not g.sim.finished)
			cell(Vector2i(1,3),KEY_3)
			clock_until("generator powered",func():return g.sim.structures.get(Vector2i(1,3),{}).get("powered",false),50.)
			cell(Vector2i(1,2),KEY_5)
			clock_until("air support operational",func():return g.sim.finished,70.)
			var r:=record_current("m04")
			assert(r.ticks>0 and disk_results().m04==r)
			var hash:=FileAccess.get_sha256(g.SAVE_PATH)
			await press(g.hud._report_replay);g.set_process(false)
			assert(not g.sim.finished and not g.sim.failed)
			clock_until("oxygen exhausted after successful prior M04",func():return g.sim.failed,160.)
			assert(not g.sim.finished and g.sim.oxygen_remaining==0. and g.last_mission_results.m04==r and disk_results().m04==r and FileAccess.get_sha256(g.SAVE_PATH)==hash)
			print("LAST_RESULT_ACTUAL_LOSS_PRESERVES_OK ",r)
		"cold":
			var before:Dictionary=g.last_mission_results.duplicate(true);var best:Dictionary=g.best_mission_ticks.duplicate(true)
			assert(before.has("m04") and before.has("m05") and before.m05.ticks>best.m05)
			var digest:=FileAccess.get_sha256(g.SAVE_PATH)
			await switch_to(2)
			assert(g.last_mission_results.is_empty() and g.best_mission_ticks.is_empty())
			await switch_to(1)
			assert(g.last_mission_results==before and g.best_mission_ticks==best and FileAccess.get_sha256(g.SAVE_PATH)==digest)
			assert(await check_map())
			print("LAST_RESULT_COLD_SLOT_AND_UI_OK")
		"malformed":
			assert(g.completed.has("t01") and g.last_mission_results.keys()==["m04"])
			var original:=ConfigFile.new();assert(original.load(CleanProfile)==OK)
			assert(g.last_mission_results.m04==original.get_value("campaign","last_mission_results",{}).m04)
			file_copy(CleanProfile,"user://campaign.cfg")
			print("LAST_RESULT_MALFORMED_AND_BOUNDS_OK")
		_:assert(false,"Unknown phase")
	quit()

func check_map()->bool:
	assert(g.menu._page=="home")
	await press(find_button(g.menu._content,"Кампания"))
	var map_button:Button
	for n in g.menu._content.get_children():
		if n is Button and n.text.contains("Карта"):map_button=n
	await press(map_button);assert(g.menu._page=="map")
	await press(g.menu._rows[4])
	# Native access to saved outcome; compare rendered text to actual snapshot.
	var expected:Dictionary=g.last_mission_results.m05
	await press(g.menu._last_result_button)
	assert(g.menu._showing_result and g.menu._result_mission.id=="m05")
	assert(g.menu._last_result_body.text==preload("res://game/campaign_result.gd").format_record(expected))
	assert(g.menu._last_result_body.is_visible_in_tree())
	for size in sizes:
		root.size=size;await process_frame;await process_frame
		var pane:Rect2=g.menu._brief.get_global_rect()
		assert(root.get_visible_rect().encloses(pane))
		var button:Rect2=g.menu._last_result_button.get_global_rect()
		var scroll:Rect2=g.menu._last_result_scroll.get_global_rect()
		assert(root.get_visible_rect().encloses(button) and not button.intersects(pane))
		assert(is_equal_approx(button.position.x,pane.position.x) and is_equal_approx(button.size.x,pane.size.x))
		assert(pane.encloses(scroll),str([size,scroll,pane]))
	root.size=Vector2i(1280,720);await process_frame
	return true
