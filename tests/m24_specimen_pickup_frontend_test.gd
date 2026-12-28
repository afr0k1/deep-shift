extends "res://tests/campaign_field_belt_frontend_test.gd"
const MIX:=Vector2i(3,7)
func point_piece(kind:String,cell_at:=MIX)->Vector2:
	g.world.focus_cell(cell_at,7.,-.7);g.world.render(g.sim,0.);g.loose_resources.render(g.sim)
	var node:MeshInstance3D=g.loose_resources._nodes[cell_at]
	# Choose a triangle of the actual requested material that is entirely outside
	# the other material's projected bounds. No dependency on the game's picker.
	for bearing in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(cell_at,7.,bearing);g.world.render(g.sim,0.)
		var target:Array=[];var other:PackedVector2Array=[]
		for j in node.mesh.get_surface_count():
			var mineral:bool=g.loose_resources.art.glass.has(node.mesh.surface_get_material(j))
			var actual:String="crystal" if mineral else "ore"
			var vertices:PackedVector3Array=node.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
			var pts:PackedVector2Array=[]
			for v in vertices:pts.append(g.world.cam.unproject_position(node.to_global(v)))
			if actual!=kind:other.append_array(pts)
			else:
				for k in range(0,pts.size(),3):
					var center:Vector2=(pts[k]+pts[k+1]+pts[k+2])/3.
					target.append(center)
		var hull:=Geometry2D.convex_hull(other) if other.size()>2 else PackedVector2Array()
		for p:Vector2 in target:
			if not hull.is_empty() and Geometry2D.is_point_in_polygon(p,hull):continue
			if g.world._is_crew_pointer_blocked(p) or g.world._pick(p)!=cell_at:continue
			if g.world._pick_miner(p,g.world._pick_distance_sq)>=0:continue
			return p
	assert(false,kind);return Vector2.INF
func shifted(p:Vector2):
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;e.shift_pressed=true;root.push_input(e,true)
func site(c:Vector2i,k:Key):
	key(k)
	for a in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(c,8.,a);g.world.render(g.sim,0.);var at:=screen_cell(c)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);await process_frame;return
	assert(false)
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(23,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m24")
	if "fresh" in a:
		assert(s.auto_collect);input_click(g.hud._auto_button.get_global_rect().get_center());assert(not s.auto_collect)
		await site(MIX,KEY_3);assert(s.building_return_value(MIX)==Vector2i(2,1))
		await site(MIX,KEY_1);var b:Button=g.hud._return_action
		assert(b.is_visible_in_tree() and not b.disabled,s.building_return_error(MIX));input_click(b.get_global_rect().get_center());await process_frame
		if g._evacuation_dialog.visible:
			var d:Window=g._evacuation_dialog;var yes:Button=d.get_ok_button()
			input_click(Vector2(d.position)+yes.get_global_transform_with_canvas()*(yes.size/2.));await process_frame
		assert(s.piles[MIX]=={"ore":2,"crystal":1,"return_crystal":1} and not s.structures.has(MIX))
		key(KEY_F5);assert(Save.read_slot().state.piles[MIX]==s.piles[MIX])
	if "layouts" in a:
		var baseline:=[s.workers.duplicate(true),s.piles.duplicate(true),s.elapsed_ticks]
		var count:=0
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame;g._process(0.)
				for mineral in ["ore","crystal"]:
					var point:=point_piece(mineral);assert(g.loose_resources.specimen_at(MIX,g.world.cam,point)==mineral)
				count+=1
		assert(count==18 and baseline==[s.workers,s.piles,s.elapsed_ticks]);print("M24_SPECIMEN_SCREEN_GEOMETRY_OK 36 actual material rays across 18 layouts");quit();return
	if "finish" in a:
		var w:Dictionary=s.workers[0];var v:Dictionary=s.workers[1];assert(w.pile_kind=="ore" and v.pile_kind=="crystal" and w.get("personal_pickup",false) and v.get("personal_pickup",false))
		var before:=[s.ore,s.crystals,s.delivered_crystals];var events:Array=[]
		s.resource_handled.connect(func(c,p):events.append([c,p]))
		clock_until("two selected miners physically deliver different specimens",func():return w.state=="idle" and v.state=="idle",35.)
		assert([s.ore,s.crystals,s.delivered_crystals]==[before[0]+1,before[1]+1,before[2]] and s.piles[MIX]=={"ore":1,"crystal":0} and not s.auto_collect)
		assert(events.count(["pickup_ore",MIX])==1 and events.count(["pickup_crystal",MIX])==1)
		print("M24_SPECIMEN_COLD_ACTUAL_DELIVERY ",before," -> ",[s.ore,s.crystals,s.delivered_crystals]," residue=",s.piles[MIX]," events=",events);quit();return
	assert(select_worker(0));g._process(0.);var p:=point_piece("ore")
	if "old" in a:
		shifted(p);g._process(0.);assert(s.workers[0].get("personal_pickup",false) and s.workers[0].pile_kind=="crystal" and s.piles[MIX].ore==2)
		print("M24_OLD_CLICK_ORE_RESERVES_CRYSTAL screen=",p," cell=",MIX," priority=",s.resource_priority.first);quit();return
	assert(s.resource_priority.has("specimen_pickup") and g.loose_resources.specimen_at(MIX,g.world.cam,p)=="ore")
	key(KEY_SPACE);input_click(p);shifted(p);g._process(.2);assert(not s.workers[0].has("personal_pickup") and s.piles[MIX].ore==2);key(KEY_SPACE)
	assert(select_worker(0));g._process(0.);p=point_piece("ore")
	if "shortcut" in a:shifted(p)
	else:input_click(p)
	g._process(0.);assert(s.workers[0].get("personal_pickup",false) and s.workers[0].pile_kind=="ore" and s.piles[MIX].ore==2)
	assert(select_worker(1));g._process(0.);var gem:=point_piece("crystal");assert(g.loose_resources.specimen_at(MIX,g.world.cam,gem)=="crystal");input_click(gem);g._process(0.)
	assert(s.workers[1].pile_kind=="crystal" and s._available_pile(MIX).ore==1 and s._available_pile(MIX).crystal==0)
	assert(select_worker(2));g._process(0.);gem=point_piece("crystal");input_click(gem);g._process(0.)
	assert(s.workers[2].state=="idle" and not s.workers[2].has("personal_pickup") and s.message.contains("уже назначен") and s.piles[MIX].ore==2)
	for j in 3:g._process(1./30.)
	assert(s.workers[0].pos!=Vector2(s.workers[0].cell) and s.workers[1].pos!=Vector2(s.workers[1].cell))
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
	var bad:=slot.duplicate(true);bad.state.resource_priority.specimen_pickup=1;assert(Save._prepare(bad).is_empty())
	print("M24_ACTUAL_SPECIMEN_SELECTED primary=","shortcut" not in a," ore pixel=",p," crystal pixel=",gem," third did not take ore");quit()
