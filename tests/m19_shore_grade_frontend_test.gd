extends "res://tests/fire_water_forward_base_frontend_test.gd"

const NEAR_NORTH:=Vector2i(11,9)
const NEAR_SOUTH:=Vector2i(11,11)
const Grade=preload("res://game/shore_ground.gd")

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m19" and s.field_stores_enabled() and s.cells[GATE]=="wall" and not s.finished and s.water_rescued==0)
	var a:=OS.get_cmdline_user_args()
	var id:int=s.workers.find_custom(func(k):return k.vehicle=="rapid_rider" or k.has("rapid_berth"));assert(id>=0)
	var w:Dictionary=s.workers[id]
	if "land" in a:
		assert(w.vehicle=="rapid_rider" and s.rapid_rider_manual(id))
		clock_until("arrived at middle shore",func():return w.cell==WATER and w.state=="idle",30.)
		g.world.vehicle_pressed.emit(id);g.world.ground_command.emit(SHORE);g._process(0.);g._update_fog()
		assert(w.vehicle=="" and w.cell==SHORE and w.rapid_berth==WATER and s.revealed.has(FIELD) and s._route(SHORE,s.base,false)==null and s.water_rescued==0)
		assert(not s.structures.has(FIELD) and not s.construction_sites.has(FIELD))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m19" and slot.state.workers[id]==w and slot.state.cells[GATE]=="wall" and slot.state.water_rescued==0 and not slot.state.structures.has(FIELD))
		print("M19_BEFORE_SHORE_GRADE_NATIVE_F5 t=",s.elapsed_ticks," sailor=",id," stock=",s.crystals," ore=",s.ore);quit();return
	if "win" in a:
		assert(s.resource_priority.get("uneven_shore",false) and s.structures.has(FIELD) and w.cargo=="crystal" and w.get("field_store_receipt")==FIELD)
		var stock:int=s.crystals;var delivered:int=s.delivered_crystals;var receipts:Array=[];s.depot_crystal_delivered.connect(func(k):receipts.append(k))
		clock_until("actual shore receipt to normal field store",func():return receipts.has(FIELD),30.)
		assert(s.crystals==stock+1 and s.delivered_crystals==delivered+1 and receipts==[FIELD] and s._route(w.cell,s.base,false)==null)
		for gate in [GATE,Vector2i(20,5)]:
			point(gate);clock_until("actual late dry gate",func():return s.cells[gate] in ["floor","rubble"],65.)
		await collect(35)
		assert(s.finished and not s.failed and s.crystals==35 and s.water_rescued==0 and near_end)
		print("M19_GRADED_SHORE_AUTHENTIC_WIN_OK 35 stored, receipts preserved, uneven shoreline was not a foot obstacle");quit();return
	assert(w.vehicle=="" and w.cell==SHORE and w.rapid_berth==WATER and s._route(SHORE,s.base,false)==null)
	if "grade" in a or "road" in a:
		await graded_run(a,id);return
	if "probe" in a:
		var candidate:=NEAR_NORTH if "north" in a else NEAR_SOUTH
		assert(s.cells[candidate]=="floor" and s.revealed.has(candidate) and s.cells[candidate+Vector2i.LEFT]=="water" and not s.structures.has(candidate) and not s.construction_sites.has(candidate))
		var choice:Dictionary=s._field_store_builder(candidate,true)
		var status:String=s.preview_single_cell_placement(candidate,"tool_store")
		print("M19_PRE_GRADE_PROBE ",candidate," preview=",status," builder=",choice," ground=",s._field_store_ground_error(candidate))
		assert(not s.resource_priority.has("uneven_shore") and s.shore_grade(candidate)==0 and not g.world._shore_grade_snapshot.has(candidate) and status=="valid" and not choice.is_empty() and choice.index==id and choice.front!=Vector2i.LEFT and s._field_store_ground_error(candidate).is_empty())
		var stock:=[s.crystals,s.ore]
		await select_store(candidate)
		assert(s.construction_sites.has(candidate),s.message)
		var site:Dictionary=s.construction_sites[candidate]
		assert(site.field_store_front==choice.front and site.ore==0 and site.crystals==0 and stock==[s.crystals,s.ore])
		clock_until("actual shore sailor completes the site at its facade",func():return s.structures.has(candidate),40.)
		assert(s.structures[candidate].powered and s.structures[candidate].field_store_front==choice.front and w.cell==candidate+choice.front and stock==[s.crystals,s.ore] and s.cells[GATE]=="wall")
		print("M19_PRE_GRADE_SITE_ACTUALLY_BUILT ",candidate," facade=",choice.front," sailor=",w.cell," tick=",s.elapsed_ticks)
		quit();return
	assert(false,"required phase")
func graded_run(a:Array,id:int):
	var s=g.sim;var w:Dictionary=s.workers[id]
	assert(s.resource_priority.get("uneven_shore",false) and s.shore_grade(NEAR_NORTH)==1 and s.shore_grade(NEAR_SOUTH)==2 and s.shore_grade(SHORE)==0 and s.shore_grade(FIELD)==0)
	for c in [NEAR_NORTH,NEAR_SOUTH]:
		var ground:MeshInstance3D=g.world.terrain[c]
		assert(ground.get_meta("shore_grade")==s.shore_grade(c) and g.world._shore_grade_snapshot[c]==s.shore_grade(c))
		assert(s.cells[c]=="floor" and s.revealed.has(c) and s.cells[c+Vector2i.LEFT]=="water" and not s.structures.has(c) and not s.construction_sites.has(c))
		var grade:int=s.shore_grade(c);var center_height:=Grade.height(grade,Vector2.ZERO)
		var max_height:=0.
		for j in ground.mesh.get_surface_count():
			for v:Vector3 in ground.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]:
				max_height=maxf(max_height,v.y)
		assert(is_equal_approx(max_height,center_height) and center_height>.17)
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.)
		assert(click_worker_pixel(id))
		g.world.focus_cell(c,8.,-.7);g.world.render(s,0.)
		var at:Vector2=g.world.cam.unproject_position(Vector3(c.x,center_height,c.y))
		assert(g.world._pick(at)==c)
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		assert(w.state=="direct_move" and w.target==c and w.vehicle=="")
		clock_until("sailor physically traverses uneven floor "+str(c),func():return w.cell==c and w.state=="idle",20.)
		g.world.render(s,0.)
		assert(w.pos==Vector2(c) and absf(g.world.miners[id].position.y-center_height)<.001 and w.rapid_berth==WATER and s._route(w.cell,s.base,false)==null and s.water_rescued==0)
		print("M19_SHORE_REAL_FOOT_CONTACT ",c," grade=",grade," center=",center_height," mesh_max=",max_height," foot=",g.world.miners[id].position.y)
		# Return away from the test foundation. Its refusal must not be caused by an occupied tile.
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(id))
		g.world.focus_cell(SHORE,8.,-.7);g.world.render(s,0.)
		var dest:=screen_cell(SHORE);assert(dest.is_finite())
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=dest;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		clock_until("sailor walks back to docking cell",func():return w.cell==SHORE and w.state=="idle",20.)
		assert(g.world.miners[id].position.y<.001)
		var stock:=[s.crystals,s.ore,s.workers.duplicate(true),s.construction_sites.duplicate(true),s.structures.duplicate(true)]
		await choose_store_mode()
		await hover_click(c,"tool_store","invalid",Grade.REASON)
		assert(Grade.REASON in s.message and stock==[s.crystals,s.ore,s.workers,s.construction_sites,s.structures])
		key(KEY_5)
		await hover_click(c,"support_station","invalid",Grade.REASON)
		assert(Grade.REASON in s.message and stock==[s.crystals,s.ore,s.workers,s.construction_sites,s.structures])
		key(KEY_2)
		assert(s.single_cell_placement_preview(c,"road").role=="valid")
		print("M19_SHORE_REAL_REJECTIONS_NO_CHARGE ",c," stock=",stock.slice(0,2)," road_preview=valid")
	if "road" in a:
		var c:=NEAR_NORTH if "north" in a else NEAR_SOUTH
		clock_until("existing western ore orders settle",func():return s.workers.all(func(k):return k.state=="idle") and s.queued.is_empty() and s.piles.is_empty(),80.)
		var bank:int=s.ore;var ec:int=s.crystals
		key(KEY_2);await hover_click(c,"road","valid")
		assert(s.construction_sites[c].shore_road and s.construction_sites[c].delivered==0 and s.ore==bank and not s.roads.has(c))
		point(Vector2i(11,7));clock_until("real first local ore deposited on rough-bank road",func():return s.construction_sites[c].delivered==1,70.)
		assert(s.ore==bank and s.crystals==ec and not s.roads.has(c))
		point(Vector2i(15,9));clock_until("real second local ore completes the road",func():return s.roads.has(c),70.)
		assert(not s.roads[c] and s.ore==bank and s.crystals==ec and s._route(w.cell,s.base,false)==null and s.cells[GATE]=="wall" and not s.construction_sites.has(c))
		g.world.render(s,0.);assert(not g.world._shore_grade_snapshot.has(c))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m19" and slot.state.roads.has(c) and slot.state.resource_priority.uneven_shore)
		print("M19_SHORE_ROAD_REAL_LOCAL_ORE ",c," bank=",bank," t=",s.elapsed_ticks);quit();return
	assert("grade" in a)
	var before:=[s.crystals,s.ore];await choose_store_mode()
	await hover_click(FIELD,"tool_store","valid")
	clock_until("ordinary level site assembled by the actual sailor",func():return s.structures.has(FIELD),40.)
	assert(s.structures[FIELD].powered and w.cell==FIELD+s.structures[FIELD].field_store_front and before==[s.crystals,s.ore] and s.cells[GATE]=="wall" and s._route(w.cell,s.base,false)==null)
	point(SEAM);clock_until("mined crystal reaches isolated normal tool store",func():return w.cargo=="crystal" and w.get("field_store_receipt")==FIELD,50.)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m19" and slot.state.workers[id].field_store_receipt==FIELD and slot.state.resource_priority.uneven_shore)
	print("M19_SHORE_LEVEL_STORE_REAL_COLD t=",s.elapsed_ticks," sailor=",id);quit()
func choose_store_mode():
	if g.hud._tool_page!="build":
		if g.hud._tool_page!="mine":input_click(g.hud._page_buttons["mine"].get_global_rect().get_center());await process_frame
		input_click(g.hud._page_buttons["build"].get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["tool_store"][0];assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode=="tool_store")
func hover_click(c:Vector2i,mode:String,role:String,reason:=""):
	assert(g.mode==mode)
	var s=g.sim
	var preview:Dictionary=s.single_cell_placement_preview(c,mode)
	assert(preview.role==role and (reason.is_empty() or preview.get("reason","")==reason),str(preview))
	g.world.focus_cell(c,8.,-.7);g.world.render(s,0.)
	var at:=screen_cell(c);assert(at.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=at;root.push_input(motion,true);await process_frame
	g.world.update_dock_preview()
	assert(g.world._dock_preview.has(role) and g.world._dock_preview[role].visible and Vector2i(roundi(g.world._dock_preview[role].position.x),roundi(g.world._dock_preview[role].position.z))==c)
	if not reason.is_empty():assert(g.hud._hint.text.contains(reason),g.hud._hint.text)
	var observed:=[false]
	var watch:=func(clicked):observed[0]=clicked==c
	g.world.tile_pressed.connect(watch);input_click(at);g.world.tile_pressed.disconnect(watch)
	assert(observed[0],str([c,at,g.mode]))
func select_store(c:Vector2i):
	await choose_store_mode()
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);cell(c,KEY_NONE)
