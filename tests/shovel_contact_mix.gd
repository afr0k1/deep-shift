extends SceneTree
# Mission + input + production mix decisions; headless mode does not produce PCM.
const GAME=preload("res://game/main.tscn")
const TARGET:=Vector2i(6,4)
var g
func _initialize():call_deferred("run_test")
func check(ok:bool,desc:String)->bool:
	if not ok:
		push_error("SHOVEL_CONTACT_FAILED "+desc);quit(1)
	return ok
func tap(p:Vector2):
	var m:=InputEventMouseMotion.new();m.position=p;root.push_input(m,true)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;root.push_input(e,true)
func button(label:String)->Button:
	for n in g.menu.find_children("*","Button",true,false):
		if n.is_visible_in_tree() and n.text==label:return n
	return null
func run_test():
	root.size=Vector2i(1280,720)
	g=GAME.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.completed=["m01"];g._show_menu()
	await process_frame
	var b:=button("Кампания")
	if not check(b!=null,"missing campaign button"):return
	tap(b.get_global_rect().get_center());await process_frame
	if not check(g.menu._rows.size()==25,"campaign list"):return
	tap(g.menu._rows[2].get_global_rect().get_center());await process_frame
	b=button("Начать вылазку")
	if not check(b!=null,"M03 briefing button"):return
	tap(b.get_global_rect().get_center());await process_frame
	if not check(g.current_id=="m03","M03 launch"):return
	g.set_process(false)
	for i in 200:
		g.sim.advance(.05);g._update_fog()
		if g.sim.rubble_depth.get(TARGET,0)>0:break
	if not check(g.sim.rubble_depth.get(TARGET,0)>0,"natural slide"):return
	g.world.render(g.sim,.05);g.hud.render(g.sim);g.world.focus_cell(TARGET,3.8,-PI/2);g.world.render(g.sim,.05)
	var p:Vector2=g.world.cam.unproject_position(Vector3(TARGET.x,.05,TARGET.y))
	tap(p)
	if not check(TARGET in g.sim.queued or g.sim.workers.any(func(w):return w.target==TARGET),"ground click "+str(p)+" "+str(g.sim.queued)):return
	var stats:={"scoop":0.0,"return":0.0,"scoop_n":0,"return_n":0}
	var layers:int=g.sim.rubble_depth[TARGET]
	var cleared:=false
	for i in 550:
		g.sim.advance(.05);g._update_fog();g.world.render(g.sim,.05)
		g._sync_active_work_foley(.05)
		var worker:int=g.sim.workers.find_custom(func(w):return w.state=="digging" and w.target==TARGET and w.path.is_empty() and w.progress>0)
		if worker>=0:
			var progress:=float(g.sim.workers[worker].progress)
			var level:=float(g._machine_levels["shovel_work_loop"])
			if not check(float(g._machine_levels["drill_contact_loop"])<.0001,"invented drill"):return
			if progress>=.20 and progress<=.36:
				stats.scoop=maxf(stats.scoop,level);stats.scoop_n+=1
			if progress>=.72:
				stats["return"]=maxf(stats["return"],level);stats.return_n+=1
		if g.sim.cells[TARGET]=="floor":
			cleared=true;break
	for i in 6:g._sync_active_work_foley(.05)
	print("SHOVEL_CONTACT_METRICS ",stats," layers=",layers," cleared=",cleared," exit_level=",g._machine_levels["shovel_work_loop"])
	if not check(cleared and stats.scoop_n>0 and stats.return_n>0 and stats.scoop>.10 and stats["return"]<.015 and float(g._machine_levels["shovel_work_loop"])==0.,"phase/route"):return
	print("SHOVEL_CONTACT_M03_OK")
	g.queue_free();await process_frame;await process_frame;quit()
