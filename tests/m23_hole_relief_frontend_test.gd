extends "res://tests/m23_life_support_frontend_test.gd"
func geometry(expected:int):
	var s=g.sim;var visible:Array=s.stock_slug.dens.filter(func(p):return s.revealed.has(p) and s.cells[p]=="floor")
	assert(visible.size()==expected and g.world._slug_holes.size()==expected,str([visible,g.world._slug_holes.keys()]))
	for c in visible:
		var node:MeshInstance3D=g.world._slug_holes[c];assert(node.is_visible_in_tree() and node.position==Vector3(c.x,0,c.y))
		var box:=node.mesh.get_aabb();assert(box.size.x>.55 and box.size.x<.88 and box.size.z>.4 and box.size.z<.75 and box.position.y>0. and box.end.y<.07)
		assert(node.mesh.get_surface_count()==1 and node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==180)
func hint(c:Vector2i)->String:
	key(KEY_1)
	var log:Array=[]
	for yaw in [.7,1.6,2.4,3.,-2.2,-1.5,0.,-.7]:
		g.world.focus_cell(c,8.,yaw);g.world.render(g.sim,0.);var point:=screen_cell(c)
		if not point.is_finite() or g.world._is_crew_pointer_blocked(point):continue
		var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point;root.push_input(motion,true)
		g.world._refresh_hover()
		var hit:Vector2i=g.world._pick(point);g.world._sync_field_tip(hit)
		var info:String=g.world._field_tip.text if g.world._field_tip.visible else ""
		if hit==c and (info.contains("Нора слизня") or not g.sim.exposed_slug_hole(c)):return info
		var ui:Control=root.gui_get_hovered_control()
		log.append([point,hit,ui.name if ui!=null else "",g.world.last_mouse,g.world.field_hints_enabled,info])
	print("M23_SAMPLED_HOLE_HOVER ",[c,root.size,log])
	return ""

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m23" and s.resource_priority.has("basics_exposed_holes") and not s.failed)
	if "fresh" in a:
		geometry(1);assert(s.monsters.all(func(m):return m.kind!="slug"))
		var known:Dictionary=s.revealed.duplicate();var balance:=[s.crystals,s.ore,s.elapsed_ticks]
		var far:Vector2i=Vector2i(26,9);assert(not known.has(far) and not g.world._slug_holes.has(far));g.world._sync_field_tip(far);assert(not g.world._field_tip.visible)
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size;await process_frame
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);g._process(0.);await process_frame
				var txt:=await hint(DEN)
				assert(txt.contains("Нора слизня") and root.get_visible_rect().grow(.3).encloses(g.world._field_tip.get_global_rect()),str([size,density,txt]))
		assert(s.revealed==known and balance==[s.crystals,s.ore,s.elapsed_ticks])
		root.size=Vector2i(1280,720);await process_frame
		key(KEY_3);await click_map(GEN);key(KEY_5);await click_map(AIR);assert(s.structures[AIR].powered)
		key(KEY_1)
		for gate in [Vector2i(10,6),Vector2i(21,12)]:
			await click_map(gate);clock_until("party opens the next real gallery",func():return s.cells[gate] in ["floor","rubble"],90.)
		geometry(5);key(KEY_F5);assert(Save.read_slot().state.revealed==s.revealed)
		print("M23_EXPOSED_HOLE_GEOMETRY_ONE_TO_FIVE_18_HOVER_LAYOUTS stable pending=0; t=",s.elapsed_ticks);quit();return
	geometry(5)
	var seen:Dictionary=s.revealed.duplicate();assert((await hint(Vector2i(26,9))).contains("Нора слизня") and s.revealed==seen)
	assert(not (await hint(Vector2i(26,8))).contains("Нора слизня"))
	var slot:=Save.read_slot()
	for issue in ["invalid_marker","road","plant_anchor","plant_side"]:
		var corrupt:=slot.duplicate(true)
		match issue:
			"invalid_marker":corrupt.state.resource_priority["basics_exposed_holes"]=false
			"road":corrupt.state.roads[DEN]=true
			"plant_anchor":
				corrupt.state.structures[DEN]=corrupt.state.structures[GEN].duplicate(true)
			"plant_side":
				var plant:Dictionary=corrupt.state.structures[GEN].duplicate(true)
				plant["full_power_facing"]=Vector2i.DOWN
				corrupt.state.structures[Vector2i(3,3)]=plant
		assert(Save._prepare(corrupt).is_empty(),issue)
	assert(Save.read_slot().state.structures==slot.state.structures)
	print("M23_COLD_FIVE_SURVEYED_RELIEFS_AND_NEIGHBOR_NORMAL; FOUR INVALID COPIES REJECTED");quit()
