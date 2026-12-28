extends "res://tests/m17_m19_standard_camera_routes.gd"
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty() and OS.get_cmdline_user_args()[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	# Use an actual earned campaign profile (the previous campaign_playthrough suite
	# persists one). No mission flags, resources or worker state are injected here.
	assert(Campaign.entry("m11",g.completed).unlocked,"An already-earned M11 unlock is required")
	await launch_row(10,true)
	assert(g.current_id=="m11" and g.world.view_mode=="top")
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	g.set_process(false);g._process(0.);assert(not g.sim.revealed.has(Campaign.WATER_LOT_FAR_DOCK) and not g.world.buildings.has(Campaign.WATER_LOT_FAR_DOCK));await shot("01-start")
	var stock=[Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8), Vector2i(5,9), Vector2i(3,3), Vector2i(5,3), Vector2i(7,3), Vector2i(7,5), Vector2i(8,5), Vector2i(8,7)]
	if OS.get_environment("DEEP_SHIFT_TEST_NEAR_SHORE")=="1":
		var faces:=Campaign.WATER_LOT_HARD_FACES
		point(g.sim.base,KEY_7)
		clock_until("Store II paid with ore only",func():return g.sim.structures[g.sim.base].level==2,20.)
		assert(g.sim.ore==10 and g.sim.crystals==0)
		point(g.sim.base);await process_frame
		var graduate:Button=g.hud._explosives_action;assert(graduate.is_visible_in_tree() and not graduate.disabled)
		input_click(graduate.get_global_rect().get_center());await process_frame
		clock_until("first local graduate",func():return g.sim.workers.any(func(w):return w.get("explosives_expert",false)),22.)
		point(Vector2i(6,4));clock_until("ordinary ore exposes remaining hard faces",func():return g.sim.revealed.has(faces[2]) and g.sim.cells[Vector2i(6,4)] in ["floor","rubble"],25.)
		for c in faces:point(c,KEY_9)
		for c in stock:point(c)
		clock_until("all four hard pockets open and twelve ordinary receipts",func():return g.sim.blast_count==4 and g.sim.crystals==12,99.)
		for c in faces.slice(0,2):point(c+Vector2i.UP)
		clock_until("fourteen real receipts not victory",func():return g.sim.crystals==14,35.)
		assert(not g.sim.finished and g.sim.delivered_crystals==14)
		point(faces[2]+Vector2i.UP)
		clock_until("near shore wins without opening dock",func():return g.sim.finished and g.sim.crystals==15,38.)
		assert(g.sim.delivered_crystals==15 and g.sim.blast_count==4 and not g.sim.revealed.has(Campaign.WATER_LOT_FAR_DOCK) and g.sim.water_rescued==0)
		await optional_report()
		print("M11_NEAR_ONLY_OK ",root.size," oxygen=",g.sim.oxygen_remaining)
		quit();return
	for c in stock.slice(0,6):cell(c,KEY_1)
	clock_until("six near crystals",func():return g.sim.crystals==6,80.)
	for c in [Vector2i(10,3),Vector2i(11,3)]:
		cell(c,KEY_1);clock_until("Breach",func():return g.sim.cells[c]=="floor",25.)
	for c in [Vector2i(4,8),Vector2i(6,8),Vector2i(10,3),Vector2i(11,3)]:
		road(c)
	cell(Vector2i(12,4),KEY_1);clock_until("shore rock",func():return g.sim.cells[Vector2i(12,4)]=="floor",25.)
	if g.sim.piles.has(Vector2i(12,4)):
		cell(Vector2i(12,4),KEY_2);assert(g.sim.message.contains("добыча") and not g.sim.roads.has(Vector2i(12,4)))
		cell(Vector2i(12,4),KEY_G)
	clock_until("pickup before road",func():return not g.sim.piles.has(Vector2i(12,4)),25.)
	road(Vector2i(12,4))
	var dock=Campaign.WATER_LOT_FAR_DOCK
	assert(g.sim.structures[dock].powered)
	cell(dock,KEY_1);g._process(0.);await process_frame
	await shot("02-dock")
	var b=g.hud._transport_action;print("SAILOR button ",b.is_visible_in_tree()," ",b.disabled," location ",b.get_global_rect())
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());clock_until("sailor trained",func():return g.sim.workers.any(func(w):return w.get("sailor",false)),40.)
	cell(dock,KEY_V);clock_until("boat recovery",func():return g.sim.water_rescued==1,70.)
	assert(g.sim.workers.back().belt_level==0 and g.sim.workers.back().tools==["drill"])
	await shot("03-rescued")
	if OS.get_environment("DEEP_SHIFT_TEST_MANUAL_SHORE")=="1":
		var safe_pointer=InputEventMouseMotion.new();safe_pointer.position=Vector2(400,220);root.push_input(safe_pointer,true)
		print("MODE before resize ",g.world._auto_frame," focus ",g.world.focus_cells)
		var unchanged:int=g.sim.revealed.size()
		for h in [480,720]:
			root.size=Vector2i(800,480) if h==480 else Vector2i(1280,720)
			await process_frame;await process_frame
			for i in 200:g.world.render(g.sim,1./60.)
			print("RESIZE_AUTO ",h," actual=",g.world.focus_cells," target=",g.world._target_extent," auto=",g.world._auto_frame," fog delta=",g.sim.revealed.size()-unchanged)
			assert(g.world._auto_frame and g.sim.revealed.size()==unchanged and is_equal_approx(g.world._target_extent.y,13. if h==480 else 11.))
		var center0=g.world.center;var pan0=g.world.pan
		for i in 9:
			var wheel=InputEventMouseButton.new();wheel.position=Vector2(root.size)*.55;wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN;wheel.pressed=true;root.push_input(wheel,true)
		assert(not g.world._auto_frame and g.world.zoom<.55 and g.world.center==center0 and g.world.pan==pan0)
		var rate:float=g.world.zoom;var p0=Vector2(root.size)*.55
		var m=InputEventMouseButton.new();m.position=p0;m.button_index=MOUSE_BUTTON_MIDDLE;m.pressed=true;root.push_input(m,true)
		var mm=InputEventMouseMotion.new();mm.position=p0+Vector2(34,12);mm.relative=Vector2(34,12);mm.button_mask=MOUSE_BUTTON_MASK_MIDDLE;root.push_input(mm,true)
		m.pressed=false;root.push_input(m,true)
		print("MANUAL_OVERVIEW zoom=",rate," pan=",g.world.pan," before=",pan0)
		assert(not g.world.pan.is_equal_approx(pan0))
		var manual_pan=g.world.pan;var manual_extent=g.world.focus_cells
		for h in [480,720]:
			root.size=Vector2i(800,480) if h==480 else Vector2i(1280,720)
			await process_frame;await process_frame;g.world.render(g.sim,1./60.)
			assert(not g.world._auto_frame and g.world.pan==manual_pan and g.world.zoom==rate and g.world.focus_cells==manual_extent and g.world.center==center0)
		print("RESIZE_MANUAL_OK both sizes retained pan/zoom/extent/center")


	for c in stock.slice(6):cell(c,KEY_1)
	for c in [Vector2i(17,3),Vector2i(16,4),Vector2i(15,6)]:point(c)
	clock_until("14 stock",func():return g.sim.crystals==14,75.)
	assert(g.sim.crystals==14 and g.sim.delivered_crystals==16 and not g.sim.finished)
	cell(Vector2i(13,5),KEY_1)
	clock_until("M11 victory",func():return g.sim.finished and g.sim.crystals==15,40.)
	await optional_report()
	await shot("04-victory");print("M11_ALL_OK oxygen=",g.sim.oxygen_remaining);quit()
func road(c:Vector2i):
	for attempt in 6:
		var idx=g.sim.workers.find_custom(func(w):return w.cell==c)
		if idx<0:break
		if g.sim.workers[idx].state!="idle":
			for j in 15:g._process(1./30.);frame+=1
			continue
		key(KEY_1)
		var m=g.world.miners[idx];var p:=Vector2.INF
		for h in [.42,.6,.3,.2]:
			var test=g.world.cam.unproject_position(m.global_position+Vector3.UP*h);g.world._pick(test)
			if g.world._pick_miner(test,g.world._pick_distance_sq)==idx:p=test;break
		if not p.is_finite():key(KEY_Q);g.world.render(g.sim,0.);continue
		input_click(p)
		for d in [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]:
			var n=c+d
			if g.sim.cells.get(n)!="floor" or not g.sim.revealed.has(n):continue
			var x=screen_cell(n);if not x.is_finite():continue
			var motion=InputEventMouseMotion.new();motion.position=x;root.push_input(motion,true)
			for down in [true,false]:
				var e=InputEventMouseButton.new();e.position=x;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
			print("WORKER ",idx," ",p," -> ",n," ",g.sim.workers[idx].state," ",g.sim.message)
			break
		for j in 65:g._process(1./30.);frame+=1
	cell(c,KEY_2);assert(g.sim.roads.get(c,false),"unpowered road "+str(c))

func shot(title:String):
	var cam=g.world.cam;var pixels:Array=[]
	for miner in g.world.miners:
		var top:=INF;var bottom:=-INF
		for part in miner.get_node("Suit").find_children("*","MeshInstance3D",true,false):
			if not part.is_visible_in_tree() or not part.mesh:continue
			for i in part.mesh.get_surface_count():
				for vertex in part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var py=cam.unproject_position(part.to_global(vertex)).y;top=minf(top,py);bottom=maxf(bottom,py)
		if bottom>=top:pixels.append(snappedf(bottom-top,.1))
	print("CAM_METRIC ",title," workers_px=",pixels," extent=",g.world.focus_cells," revealed=",g.sim.revealed.size()," zoom=",g.world.zoom," window=",root.size)
	if title=="03-rescued":
		for k in g.world.fleets:
			var rig=g.world.fleets[k]
			if rig.get_meta("vehicle","")!="rapid_rider":continue
			var rect=Rect2();var empty=true
			for mesh in rig.find_children("*","MeshInstance3D",true,false):
				if not mesh.is_visible_in_tree() or not mesh.mesh:continue
				for n in mesh.mesh.get_surface_count():
					for vertex in mesh.mesh.surface_get_arrays(n)[Mesh.ARRAY_VERTEX]:
						var pix=cam.unproject_position(mesh.to_global(vertex))
						if empty:rect=Rect2(pix,Vector2.ZERO);empty=false
						else:rect=rect.expand(pix)
			print("VISIBLE_BOAT_PX ",rect.size)
	await super.shot(title)

func optional_report():
	if "report" in OS.get_cmdline_user_args():await preload("res://tests/support/ferry_report_checks.gd").verify(self,g)
