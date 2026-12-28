extends "res://tests/selected_driller_hold_frontend_test.gd"
# One equipped person at an ordinary store; before and after cold, take an
# actual visible body pixel, never select through the structure's wall.
const SOURCE:=Vector2i(6,3)
func person(i:int)->bool:
	for a in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(g.sim.workers[i].cell,8.,a);g.world.render(g.sim,0.)
		if click_worker_pixel(i):
			g._process(0.);await process_frame
			return true
	return false
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g._process(0.);var s=g.sim;assert(g.current_id=="m03")
	var i:=0;var w:Dictionary=s.workers[i];var base:Vector2i=s.base
	if "fresh" in a:
		assert(await person(i))
		var b:Button=g.hud._miner_buttons["hammer"][0];assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("hammer is picked up on the ordinary store platform",func():return w.tools.has("hammer") and w.state=="idle" and w.cell==base,18.)
		assert(s.workers.filter(func(k):return k.cell==base).size()==1)
		var roof:Vector3=g.world.miners[i].position
		assert(g.world.miners[i].has_meta(&"depot_berth") and is_equal_approx(roof.y,.368))
		await click_map(Vector2i(4,4));assert(g._selected_miner==-1)
		assert(await person(i),"Visible actual body before save")
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m03" and slot.state.workers[i].pos==Vector2(base))
		print("M03_SINGLE_BERTH_F5_OK logical=",w.pos," visual=",roof," slot=",g.world.miners[i].get_meta(&"depot_berth")," tick=",s.elapsed_ticks," other pawns remained off deck");quit();return
	assert(w.state=="idle" and w.tools==["drill","hammer"] and w.cell==base and w.pos==Vector2(base) and g._selected_miner==-1)
	var body:Node3D=g.world.miners[i];var saved_tick:int=s.elapsed_ticks;var p:Vector3=body.position
	if "baseline" in a:
		assert(not body.has_meta(&"depot_berth") and is_equal_approx(p.y,0.0) and is_equal_approx(p.z,float(base.y)))
		var reachable:bool=await person(i)
		print("M03_SINGLE_BERTH_PREVIOUS_COLD_OK no deck mesh placement; visual=",p," personally pickable from tested angles=",reachable," tick=",saved_tick);quit();return
	assert(body.has_meta(&"depot_berth") and int(body.get_meta(&"depot_berth"))==0 and is_equal_approx(p.y,.368) and is_equal_approx(p.z,base.y+.37))
	assert(await person(i),"Visible body after cold, without bypassing walls")
	assert(s.elapsed_ticks==saved_tick and w.pos==Vector2(base) and w.state=="idle" and s.queued.is_empty() and not s.reinforced_walls.has(SOURCE))
	await click_right(SOURCE);assert(w.state=="moving" and w.target==SOURCE and w.tools==["drill","hammer"])
	clock_until("same formerly inaccessible worker reaches his assigned wall",func():return w.state=="digging" and w.target==SOURCE and w.progress>0.,30.)
	assert(not body.has_meta(&"depot_berth") and w.cell.distance_squared_to(SOURCE)==1)
	clock_until("wall really opens while others keep their jobs",func():return s.cells[SOURCE]!="wall",20.)
	print("M03_SINGLE_BERTH_COLD_WORK_OK exact visible landing ",p,", logical=",base," at tick=",saved_tick,"; picked same personal miner; wall opened @",s.elapsed_ticks);quit()
