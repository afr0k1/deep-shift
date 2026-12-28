extends "res://tests/selected_driller_hold_frontend_test.gd"
# Keep the real tool pickup when the *separate* personal clearance is
# cancelled. An already-equipped neighbour may take an explicit new order.
const MOUND:=Vector2i(5,6)
func choose_around(i:int):
	var w:Dictionary=g.sim.workers[i]
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(w.cell,8.,angle);g.world.render(g.sim,0.)
		if click_worker_pixel(i):
			g._process(0.);await process_frame
			return true
	print("M05_BODY_BLOCK ",i," cell ",w.cell," pos ",w.pos," workers ",g.sim.workers.map(func(k):return [k.cell,k.pos,k.state])," at base ",g.sim.base)
	return false
func personal(c:Vector2i):
	var at:=aim(c);assert(at.is_finite())
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.ctrl_pressed=true;e.pressed=down;root.push_input(e,true)
	g._process(0.);await process_frame
func check_brief(personal_available:bool):
	var t:int=g.sim.elapsed_ticks;key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Ctrl+ПКМ")==personal_available and g.pause_menu._brief_text.text.contains("лопату со склада"));key(KEY_F4);assert(g.sim.elapsed_ticks==t)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a or "legacy_capture" in a:await launch_row(4,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g._process(0.);var s=g.sim;assert(g.current_id=="m05")
	var near:=2;var far:=0
	var n:Dictionary=s.workers[near];var f:Dictionary=s.workers[far]
	if "fresh" in a or "legacy_capture" in a:
		check_brief("fresh" in a);assert(await choose_around(near))
		var take:Button=g.hud._miner_buttons["shovel"][0];assert(take.is_visible_in_tree() and not take.disabled)
		input_click(take.get_global_rect().get_center());await process_frame
		assert(n.state=="fetching_tool" and n.tool_pending=="shovel" and not n.has("personal_rubble_target"))
		clock_until("worker physically obtains his own tool",func():return n.tools.has("shovel") and n.state=="idle",20.)
		# Give the equipped worker an ordinary walking order away from the
		# physical building, while he is still the selected person.
		assert(g._selected_miner==near);await click_right(Vector2i(3,10))
		clock_until("equipped coworker parks clear of the actual store",func():return n.state=="idle" and n.cell==Vector2i(3,10),20.)
		await hold_click(far);var retreat:=Vector2i(1,12);await click_right(retreat)
		clock_until("prepare independently reachable far miner",func():return f.state=="idle" and f.cell==retreat,25.)
		clock_until("three actual layers",func():return s.rubble_depth.get(MOUND,0)==3,50.)
		if "legacy_capture" in a:
			assert(not s.resource_priority.has("personal_rubble_order") and s.resource_priority.field_rubble_shovel)
			key(KEY_F5);print("M05_PREPERSONAL_SHOVEL_CAPTURE_OK ready=",near," far=",far," tick=",s.elapsed_ticks);quit();return
		assert(n.state=="idle" and f.state=="idle" and not f.tools.has("shovel"))
		await hold_click(far);await personal(MOUND)
		assert(f.state=="fetching_tool" and f.get("personal_rubble_target")==MOUND and s.queued.count(MOUND)==1)
		steps(10);assert(n.state=="idle" and f.state=="fetching_tool" and not f.tools.has("shovel") and s.rubble_depth[MOUND]==3)
		assert(await choose_around(near));await personal(MOUND)
		assert(n.state=="idle" and f.get("personal_rubble_target")==MOUND and s.queued.count(MOUND)==1)
		await click_map(MOUND)
		assert(not f.has("personal_rubble_target") and f.state=="fetching_tool" and f.tool_pending=="shovel" and not s.queued.has(MOUND) and s.rubble_depth[MOUND]==3)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m05" and not slot.state.queued.has(MOUND) and not slot.state.workers[far].has("personal_rubble_target"))
		print("M05_PERSONAL_SHOVEL_CANCEL_F5_OK reserved despite equipped neighbour; denied steal; cancelled distinct clearance, still real tool pickup left; layer=3 tick=",s.elapsed_ticks);quit();return
	if "legacy" in a:
		assert(not s.resource_priority.has("personal_rubble_order") and n.tools.has("shovel"));check_brief(false)
		await hold_click(far);await personal(MOUND)
		assert(f.state=="direct_move" and f.target==MOUND and not s.queued.has(MOUND) and not f.has("personal_rubble_target"))
		print("M05_PREPERSONAL_SHOVEL_CONTINUE_OK historical Ctrl+RMB stayed plain walk without assigning work; F4 historical");quit();return
	assert(not f.has("personal_rubble_target") and not s.queued.has(MOUND) and f.get("tool_pending")=="shovel")
	clock_until("cancelled worker still reaches depot for his own shovel",func():return f.tools.has("shovel") and f.state=="idle",25.)
	assert(n.state=="idle" and s.rubble_depth[MOUND]==3 and s.queued.is_empty())
	var pickup:int=s.elapsed_ticks;assert(await choose_around(near));await personal(MOUND)
	assert(n.state=="moving" and n.target==MOUND and not n.has("personal_rubble_target") and n.tools.has("shovel") and not f.has("personal_rubble_target"))
	var layers:Array=[];var listen:=func(cue,p):
		if cue=="shovel_release" and p==MOUND:layers.append(s.elapsed_ticks)
	s.excavation_sound.connect(listen)
	clock_until("different personally selected, pre-equipped worker clears three layers",func():return s.cells[MOUND]=="floor",40.)
	s.excavation_sound.disconnect(listen)
	assert(layers.size()==3 and s.queued.is_empty() and f.state=="idle" and not s.rubble_depth.has(MOUND))
	print("M05_PERSONAL_SHOVEL_CANCEL_COLD_OK cancelled fetch delivered independent actual shovel @",pickup,"; assigned equipped neighbour without new trip, release ticks=",layers);quit()
