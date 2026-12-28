extends "res://tests/m05_standard_camera_hold_up.gd"
const Save=preload("res://game/mission_save.gd")
var events:Array=[]
var watches:Array=[]
var target:Vector2i

func listen():
	g.sim.excavation_sound.connect(func(cue,p):
		if cue=="shovel_release" and p==target:events.append(g.sim.elapsed_ticks))
func observe_step(_phase:String,_frames:int):
	if g.sim.rubble_depth.get(target,0)>watches.size():watches.append(g.sim.elapsed_ticks)
func brief(physical:bool):
	var t:int=g.sim.elapsed_ticks;key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("лопату со склада")==physical)
	key(KEY_F4);assert(g.sim.elapsed_ticks==t)
func plot_order(c:Vector2i):
	# A three-layer mound directly west of the M09 wall can need more
	# than the shared 12 slow camera taps; rotate using the real controls.
	for i in 200:
		if screen_cell(c).is_finite():
			cell(c,KEY_1);assert(c in g.sim.queued);return
		if i%30==0:
			var at:Vector2=g.world.cam.unproject_position(Vector3(c.x,.2,c.y))
			print("RUBBLE_PICK_VIEW ",i," pixel=",at," ray=",g.world._pick(at)," kind=",g.world.kinds.get(c)," camera=",g.world.cam.global_position," center=",g.world.center+g.world.pan)
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"ordinary full-orbit camera did not reveal the mound")
func expect_clean_work():
	var idx:int=g.sim.workers.find_custom(func(w):return w.target==target and w.state in ["moving","digging"])
	assert(idx>=0 and g.sim.workers[idx].tools.has("shovel"));return idx
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args();var frozen:bool="m09" in a;var id:="m09" if frozen else "m05";var old:bool="old" in a
	target=Vector2i(7,13) if frozen else Landing
	if "begin" in a:
		assert(Campaign.entry(id,g.completed).unlocked);await launch_row(8 if frozen else 4,true);g.set_process(false);g._process(0.);listen()
		assert(g.current_id==id and not g.sim.strict_tools and g.sim.rubble_depth.get(target,0)==0);brief(not old)
		if "manual" in a:
			assert(not frozen and not old)
			var ix:=2;assert(click_worker_pixel(ix))
			var grab:Button=g.hud._miner_buttons["shovel"][0];assert(grab.is_visible_in_tree() and not grab.disabled)
			input_click(grab.get_global_rect().get_center());await process_frame
			assert(g.sim.workers[ix].state=="fetching_tool" and g.sim.workers[ix].tool_pending=="shovel")
			cell(Slope,KEY_H)
			clock_until("voluntary equipment at store",func():return g.sim.workers[ix].tools.has("shovel"),8.)
			var equipped:int=g.sim.elapsed_ticks
			assert(g.sim.workers.any(func(w):return w.state=="reinforcing") and g.sim.workers[ix].get("tool_pending","")=="")
			clock_until("a different worker braces in time",func():return g.sim.reinforced_walls.has(Slope),10.)
			var secured:int=g.sim.elapsed_ticks
			clock_until("past the original ceiling deadline",func():return g.sim.elapsed_ticks>360,20.)
			assert(not g.sim.rubble_depth.has(Ceiling) and not g.sim.rubble_depth.has(Landing) and events.is_empty())
			key(KEY_F5);assert(Save.read_slot().state.workers[ix].tools==["drill","shovel"])
			print("EARLY_FIELD_SHOVEL_MANUAL_BRACE_OK pickup_tick=",equipped," brace_tick=",secured," no ceiling impact");quit();return
		clock_until("three actual rockfalls on the same cell",func():return g.sim.rubble_depth.get(target,0)==3,65.)
		assert(watches.size()==3 and g.sim.workers.all(func(w):return not w.get("tools",[]).has("shovel")))
		key(KEY_F5);assert(Save.read_slot().state.rubble_depth[target]==3)
		print("EARLY_FIELD_SHOVEL_THREE_OK ",id," old=",old," slide_ticks=",watches," crew=",g.sim.workers.map(func(w):return w.get("tools",[])));quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.);listen();brief(not old)
	assert(g.current_id==id and not g.sim.strict_tools and not g.sim.finished and not g.sim.failed)
	if "dual" in a:
		assert(not frozen and not old and g.sim.rubble_depth[Landing]==3 and g.sim.rubble_depth[Ceiling]>=1)
		plot_order(Landing);plot_order(Ceiling)
		clock_until("two distinct shovel requests",func():return g.sim.workers.filter(func(w):return w.get("tool_pending","")=="shovel").size()==2,3.)
		assert(g.sim.rubble_depth[Landing]==3 and g.sim.cells[Ceiling]=="rubble");key(KEY_F5)
		var slot:=Save.read_slot();assert(slot.state.workers.filter(func(w):return w.get("tool_pending","")=="shovel").size()==2)
		print("EARLY_FIELD_SHOVEL_DUAL_SAVED real ceiling and slope jobs, two miners leave for store");quit();return
	if "dual-read" in a:
		assert(g.sim.workers.filter(func(w):return w.get("tool_pending","")=="shovel").size()==2)
		var targets:Dictionary={}
		for j in 450:
			g._process(1./30.)
			for i in g.sim.workers.size():
				var w:Dictionary=g.sim.workers[i]
				if w.state=="digging" and w.target in [Landing,Ceiling]:
					assert(w.tools.has("shovel"));targets[w.target]=i
			if g.sim.cells[Landing]=="floor" and g.sim.cells[Ceiling]=="floor":break
		assert(g.sim.cells[Landing]=="floor" and g.sim.cells[Ceiling]=="floor" and targets.size()==2 and targets[Landing]!=targets[Ceiling] and events.size()==3)
		assert(g.sim.workers.filter(func(w):return w.get("tools",[]).has("shovel")).size()==2)
		print("EARLY_FIELD_SHOVEL_DUAL_DONE_OK real miners ",targets," no third shovel, both floors cleared");quit();return
	if "order" in a:
		plot_order(target)
		if old:
			clock_until("former bare-handed clearance",func():return g.sim.rubble_depth.get(target,0)==2,35.)
			assert(events.size()==1 and g.sim.workers.all(func(w):return not w.get("tools",[]).has("shovel")))
			print("EARLY_FIELD_SHOVEL_OLD_BARE_OK ",id," tick=",g.sim.elapsed_ticks);quit();return
		clock_until("a real shovel pickup is queued",func():return g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),4.)
		assert(g.sim.rubble_depth[target]==3 and events.is_empty() and not g.sim.workers.any(func(w):return w.target==target and w.state in ["moving","digging"]))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id==id and slot.state.queued.has(target) and slot.state.workers.filter(func(w):return w.get("tool_pending")=="shovel").size()==1)
		print("EARLY_FIELD_SHOVEL_PENDING_OK ",id," tick=",g.sim.elapsed_ticks," all three layers unchanged");quit();return
	if "take" in a:
		var ix:int=g.sim.workers.find_custom(func(w):return w.get("tool_pending")=="shovel")
		assert(ix>=0 and g.sim.rubble_depth[target]==3)
		clock_until("same miner receives a shovel at the store",func():return g.sim.workers[ix].get("tools",[]).has("shovel"),30.)
		assert(g.sim.workers[ix].cell==g.sim.base or g.sim.workers[ix].cell.distance_to(g.sim.base)<=1.)
		assert(g.sim.rubble_depth[target]==3 and events.is_empty())
		var took:int=g.sim.elapsed_ticks
		clock_until("one physical layer removed",func():return g.sim.rubble_depth.get(target,0)==2,30.)
		assert(events.size()==1 and expect_clean_work()==ix and g.sim.workers[ix].tools==["drill","shovel"])
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[ix].tools==["drill","shovel"] and slot.state.rubble_depth[target]==2)
		for issue in ["missing_shovel","wrong_mode","wrong_map","wrong_flag"]:
			var edit:=slot.duplicate(true)
			match issue:
				"missing_shovel":edit.state.workers[ix].tools=["drill"]
				"wrong_mode":edit.state.strict_tools=true
				"wrong_map":edit.mission_id="m04"
				"wrong_flag":edit.state.resource_priority.field_rubble_shovel=0
			assert(Save._prepare(edit).is_empty())
		print("EARLY_FIELD_SHOVEL_FIRST_LAYER_OK ",id," worker=",ix," pickup_tick=",took," release_tick=",g.sim.elapsed_ticks);quit();return
	var ix:int=expect_clean_work();assert(g.sim.rubble_depth[target]==2 and events.is_empty())
	clock_until("last two layers and exposed floor",func():return g.sim.cells[target]=="floor",24.)
	assert(events.size()==2 and not target in g.sim.queued and not g.sim.rubble_depth.has(target) and g.sim.workers[ix].get("tools",[]).has("shovel"))
	print("EARLY_FIELD_SHOVEL_CLEAR_OK ",id," last_two=",events," crystals=",g.sim.delivered_crystals)
	if frozen:
		cell(Vector2i(8,13),KEY_1);clock_until("first breach",func():return g.sim.revealed.has(Vector2i(17,14)),70.)
		cell(Vector2i(17,14),KEY_1);clock_until("convoy confirmed",func():return g.sim.finished,100.)
		assert(g.sim.recovered_vehicle and g.sim.workers.any(func(w):return w.cell==g.sim.recover_cell) and not g.sim.failed)
	else:
		for c in [Vector2i(4,8),Vector2i(8,7),Vector2i(12,5),Vector2i(15,12),Vector2i(11,3),Vector2i(12,8),Vector2i(13,12)]:mine(c)
		clock_until("four actual deliveries",func():return g.sim.delivered_crystals==4,110.);assert(not g.sim.finished)
		mine(Vector2i(20,12));clock_until("fifth delivered",func():return g.sim.finished,180.);assert(g.sim.delivered_crystals==5)
	print("EARLY_FIELD_SHOVEL_WIN_OK ",id," tick=",g.sim.elapsed_ticks," actual report=",g.hud._result.text," air=",g.sim.oxygen_remaining);quit()
