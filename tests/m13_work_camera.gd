extends "res://tests/campaign_veteran_route.gd"

var saved_manual:float=0.
func go():
	root.size=Vector2i(800,480) if "small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	await deploy(false)
	for i in 25:wheel(MOUSE_BUTTON_WHEEL_DOWN)
	assert(is_equal_approx(g.world.manual_top_zoom(),.7))
	print("M13_WORK_CAMERA_OK original minimum wheel zoom reachable")
	g.queue_free();await process_frame;await process_frame;quit()

func launch_row(i:int):
	await super(i)
	g.set_process(false);g._process(0.);await shot("opening")

func shot(title:String):
	if title in ["opening","specialist-arrived","veteran-driving"]:
		metrics(title)
		var unit:int=5 if title!="opening" else 0
		var rig:bool=title=="veteran-driving"
		if rig:key(KEY_1);g._process(0.);await process_frame
		var w:Dictionary=g.sim.workers[unit]
		var at:=Vector3(float(w.pos.x),0,float(w.pos.y))
		var p:Vector2=g.world.cam.unproject_position(at+Vector3.UP*.38)
		var hits:=0;var by:=Rect2i();var pick:Vector2
		for y in range(-32,33,2):
			for x in range(-32,33,2):
				var pix:Vector2=p+Vector2(x,y)
				if g.hud.blocks_crew_pointer(pix):continue
				var c:Vector2i=g.world._pick(pix)
				var found:int=g.world._pick_vehicle(pix,g.world._pick_distance_sq,c) if rig else g.world._pick_miner(pix,g.world._pick_distance_sq)
				if found==unit:
					pick=pix;hits+=1;by=Rect2i(Vector2i(pix),Vector2i.ONE) if hits==1 else by.expand(Vector2i(pix))
		print("SELECTABLE ",title," index=",unit," samples=",hits," bounds=",by)
		if not hits:push_error("No pickable area for "+title);quit(1);return
		if rig:
			input_click(pick)
			if g._selected_vehicle!=unit:push_error("Could not select the graduate in the scout");quit(1);return
	await super(title)
	if title=="specialist-arrived" and "manual" in OS.get_cmdline_user_args():
		wheel(MOUSE_BUTTON_WHEEL_DOWN);wheel(MOUSE_BUTTON_WHEEL_DOWN);saved_manual=g.world.manual_top_zoom();assert(saved_manual>0)
	if title=="veteran-driving" and saved_manual>0:
		assert(is_equal_approx(saved_manual,g.world.manual_top_zoom()))
		print("MANUAL_RESTORED ",saved_manual)

func wheel(id:MouseButton):
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=Vector2(root.size)*.50;e.button_index=id;e.pressed=pressed;root.push_input(e,true)
func metrics(phase:String):
	var targets:Array=[g.sim.base,Vector2i(6,8),Vector2i(5,7),Vector2i(5,5),Vector2i(2,8),Vector2i(2,7),Vector2i(2,9)]
	var hit:=0
	for c in targets:
		var p:=screen_cell(c)
		if p.is_finite() and not g.hud.blocks_crew_pointer(p):hit+=1
	assert(hit>= (7 if phase=="veteran-driving" else 5))
	var worker:Dictionary=g.sim.workers.back()
	var pos:=Vector3(float(worker.pos.x),0,float(worker.pos.y))
	var foot:Vector2=g.world.cam.unproject_position(pos)
	var head:Vector2=g.world.cam.unproject_position(pos+Vector3.UP*.83)
	print("CAMERA_METRIC ",phase," window=",root.size," work_hits=",hit,"/",targets.size()," projection_0.83m=",foot.distance_to(head)," foot=",foot," zoom=",g.world.zoom)
