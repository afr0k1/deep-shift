extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const WALL:=Vector2i(6,3)
const CANCEL:=Vector2i(8,3)
func require_ok(ok:bool,msg:String)->bool:
	if not ok:
		push_error("PENDING_BRACES_FAILED "+msg);quit(1)
	return ok
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	if "read" in OS.get_cmdline_user_args():
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		if not require_ok(g.current_id=="m03" and WALL in g.sim.pending_wall_braces() and not CANCEL in g.sim.pending_wall_braces(),"cold resume pending order"):return
		if not require_ok(g.world._reinforcing_marks.has(WALL) and not g.world._reinforcing_marks.has(CANCEL),"pending markers"):return
		var stock:=Vector2i(g.sim.ore,g.sim.crystals)
		var matches:=0
		for i in 3000:
			g._process(1./30.)
			var count:int=g.sim.workers.filter(func(w):return w.state=="reinforcing" and w.target==WALL).size()
			if not require_ok(count<=1,"duplicate worker assignment"):return
			matches=maxi(matches,count)
			if g.sim.reinforced_walls.has(WALL):break
		if not require_ok(matches==1 and g.sim.reinforced_walls.has(WALL) and not g.sim.reinforced_walls.has(CANCEL) and g.sim.pending_wall_braces().is_empty(),"queued reinforcement did not finish correctly"):return
		print("PENDING_BRACES_COLD_OK original worker assignments completed, reinforcement physically completed; cancelled order stayed cancelled")
	else:
		g.completed=["m01"];g._show_menu();await process_frame;await launch_row(2);g.set_process(false)
		for c in [Vector2i(3,7),Vector2i(10,1),Vector2i(12,3)]:cell(c,KEY_1)
		# Let all three workers take their distinct orders through normal dispatch.
		for i in 9:g._process(1./30.)
		if not require_ok(g.sim.workers.all(func(w):return w.state!="idle"),"crew not busy "+str(g.sim.workers)):return
		cell(WALL,KEY_H);cell(CANCEL,KEY_H)
		if not require_ok(g.sim.pending_wall_braces()==[WALL,CANCEL] and not g.sim.reinforced_walls.has(WALL),"busy orders lost"):return
		if not require_ok(g.sim.workers.all(func(w):return w.target!=WALL and w.target!=CANCEL),"busy worker was interrupted"):return
		cell(CANCEL,KEY_H)
		if not require_ok(g.sim.pending_wall_braces()==[WALL],"pending cancellation"):return
		cell(WALL,KEY_1)
		if not require_ok(not WALL in g.sim.queued,"conflicting drill accepted"):return
		g._process(0.);key(KEY_F5)
		var data:Dictionary=Save.read_slot()
		if not require_ok(data.get("state",{}).get("resource_priority",{}).get("pending_braces",[])==[WALL],"F5 pending slot"):return
		var corrupt=data.duplicate(true);corrupt.state.resource_priority.pending_braces=[WALL,WALL]
		if not require_ok(Save._prepare(corrupt).is_empty(),"accepted duplicate queue"):return
		print("PENDING_BRACES_SAVED two marks, cancelled second, preserved first during three jobs")
	g.queue_free();await process_frame;await process_frame;quit()
