extends "res://tests/support/screen_player.gd"
# Regression: a single pedestrian at the classic Tool Store was inside its
# housing after cold restoration, and after an ordinary walk to the centre.
# Every selection uses the real depth-checked body hit and native click.
const Save=preload("res://game/mission_save.gd")
const AWAY:=Vector2i(4,7)
const MINER:=2
func body()->Node3D:return g.world.miners[MINER]
func choose()->bool:
	for a in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(g.sim.workers[MINER].cell,8.,a);g.world.render(g.sim,0.)
		if click_worker_pixel(MINER):
			g._process(0.);await process_frame
			return true
	return false
func walk(c:Vector2i):
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var p:=screen_cell(c);assert(p.is_finite())
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
func verify_dock():
	var s=g.sim;var w:Dictionary=s.workers[MINER]
	assert(w.cell==s.base and w.pos==Vector2(s.base) and w.state=="idle")
	assert(s.workers.filter(func(k):return k.cell==s.base and k.vehicle=="").size()==1)
	assert(body().get_meta("depot_berth",-1)==2)
	var expected:Vector3=Vector3(s.base.x,0,s.base.y)+g.world._depot_berth_point(2)
	assert(body().position.distance_to(expected)<.002)
func deselect():
	key(KEY_1);g.world.focus_cell(AWAY,8.,-.7);g.world.render(g.sim,0.)
	cell(AWAY,KEY_NONE);assert(g._selected_miner==-1)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);var a:=OS.get_cmdline_user_args()
	if "tool" in a or "walk" in a:await launch_row(4,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim;var w:Dictionary=s.workers[MINER];assert(g.current_id=="m05")
	if "tool" in a or "walk" in a:
		assert(w.state=="idle" and not w.tools.has("shovel") and not body().has_meta("depot_berth"))
		assert(await choose())
		if "tool" in a:
			var shovel:Button=g.hud._miner_buttons["shovel"][0]
			assert(shovel.is_visible_in_tree() and not shovel.disabled);input_click(shovel.get_global_rect().get_center());await process_frame
			clock_until("actual manual shovel collection",func():return w.tools.has("shovel") and w.state=="idle",20.)
			assert(s.elapsed_ticks==49 and w.tools==["drill","shovel"])
		else:
			var tick:int=s.elapsed_ticks;walk(s.base);assert(w.state=="direct_move" and w.target==s.base)
			var max_step:=0.;var prior:Vector3=body().position;var middle_height:=0.
			while w.state=="direct_move" and frame<600:
				g._process(1./30.);frame+=1
				var pose:Vector3=body().position
				max_step=maxf(max_step,pose.distance_to(prior));prior=pose
				if s.elapsed_ticks==tick+20:middle_height=pose.y
			assert(w.state=="idle" and w.cell==s.base and s.elapsed_ticks-tick==38 and w.tools==["drill"])
			assert(max_step<.09 and middle_height>.05 and middle_height<.265,"landing must blend during the real walk, not snap on arrival")
			print("M05_SINGLE_DEPOT_WALK_OK same 38 sim ticks, interpolated visual mid-height=",middle_height," max step=",max_step)
		verify_dock();deselect()
		var before:Array=[s.elapsed_ticks,s.ore,s.crystals,s.revealed.duplicate(true),s.workers.duplicate(true)]
		assert(await choose() and before==[s.elapsed_ticks,s.ore,s.crystals,s.revealed,s.workers])
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m05" and slot.state.workers[MINER].cell==s.base and slot.state.workers[MINER].tools==w.tools)
		print("M05_SINGLE_DEPOT_F5_OK visual=",body().position," logical=",w.pos," tools=",w.tools," tick=",s.elapsed_ticks);quit();return
	assert(w.state=="idle" and w.cell==s.base and g._selected_miner==-1)
	verify_dock()
	var before:Array=[s.elapsed_ticks,s.ore,s.crystals,s.revealed.duplicate(true),s.workers.duplicate(true)]
	assert(await choose() and before==[s.elapsed_ticks,s.ore,s.crystals,s.revealed,s.workers])
	var old_tick:int=s.elapsed_ticks;var tools:Array=w.tools.duplicate()
	walk(AWAY);assert(w.state=="direct_move" and w.target==AWAY)
	clock_until("same formerly inaccessible worker follows ordinary ground order",func():return w.cell==AWAY and w.state=="idle",35.)
	assert(not body().has_meta("depot_berth") and body().position.distance_to(Vector3(AWAY.x,0,AWAY.y))<.002 and w.tools==tools)
	print("M05_SINGLE_DEPOT_COLD_OK restored direct body selection, no changed sim before command tick=",old_tick,"; actual departure with same tools=",tools);quit()
