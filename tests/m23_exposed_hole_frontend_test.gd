extends "res://tests/m23_life_support_frontend_test.gd"
const HOLE:=Vector2i(2,3)
const ROAD_END:=Vector2i(2,4)
const SAFE_PLANT:=Vector2i(3,4)
const FULL_ENTRY:=Vector2i(3,3)
const AIR_SITE:=Vector2i(1,8)

func state_without_message()->Array:
	var s=g.sim
	return [s.ore,s.crystals,s.structures.duplicate(true),s.roads.duplicate(),s.construction_sites.duplicate(true),s.workers.duplicate(true),s.elapsed_ticks,s.revealed.duplicate()]

func hole_reason(t:String)->bool:
	return t.to_lower().contains("лаз") or t.to_lower().contains("нор")

func reject_hover(c:Vector2i,mode:String,facing:=Vector2i.ZERO):
	var preview:Dictionary=g.sim.single_cell_placement_preview(c,mode,facing)
	assert(preview.get("role")=="invalid" and hole_reason(preview.get("reason","")),str(preview))
	var at:=aim(c);assert(at.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=at;root.push_input(motion,true);await process_frame
	g.world.update_dock_preview()
	assert(hole_reason(g.world._construction_hint_text))
	var marker:String="invalid" if facing==Vector2i.ZERO else "full-power-bank:invalid"
	var expected:Vector2i=c if facing==Vector2i.ZERO else HOLE
	assert(g.world._dock_preview.has(marker) and g.world._dock_preview[marker].visible)
	var p:Vector3=g.world._dock_preview[marker].position
	assert(Vector2i(roundi(p.x),roundi(p.z))==expected)
	var before:=state_without_message()
	input_click(at);g._process(0.);await process_frame
	assert(state_without_message()==before and hole_reason(g.sim.message),str([g.sim.message,preview]))
	print("M23_EXPOSED_HOLE_NATIVE_REJECT mode=",mode," anchor=",c," marked=",expected," stock=",g.sim.ore,"/",g.sim.crystals," hint=",g.world._construction_hint_text)

func full_down():
	key(KEY_3);g._process(0.)
	var b:Button=g.hud._dock_heading_button
	assert(b.is_visible_in_tree() and not b.disabled)
	for i in 2:input_click(b.get_global_rect().get_center());await process_frame
	assert(g.world.full_power_preview and g._dock_facing==Vector2i.DOWN)

func clear_neighbour():
	var s=g.sim
	if s.auto_collect:await no_auto()
	assert(s.piles.has(SAFE_PLANT))
	var pile:Dictionary=s.piles[SAFE_PLANT].duplicate(true)
	var before:=[s.ore,s.crystals,s.delivered_crystals]
	key(KEY_G);await click_map(SAFE_PLANT)
	clock_until("ordinary marked loose pile physically reaches depot before construction",func():return not s.piles.has(SAFE_PLANT) and s.workers.all(func(w):return w.state=="idle"),45.)
	assert([s.ore,s.crystals,s.delivered_crystals]==[before[0]+pile.ore,before[1]+pile.crystal,before[2]+pile.crystal],str([pile,before,s.ore,s.crystals,s.delivered_crystals]))
	print("M23_NEIGHBOUR_REAL_PILE_CLEARED pile=",pile," bank=",s.ore,"/",s.crystals)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m23" and s.resource_priority.get("basics_five_holes",false) and s.stock_slug.dens.has(HOLE) and s.revealed.has(HOLE) and s.cells[HOLE]=="floor" and s.crystals==(2 if "legacyplant" in a else 3))
	if "fresh" in a:
		assert(s.resource_priority.get("basics_exposed_holes",false))
		for p in [Vector2i(2,8),Vector2i(2,7),Vector2i(2,6),Vector2i(2,5),ROAD_END]:
			key(KEY_2);await click_map(p);assert(s.roads.has(p),str([p,s.message,s.ore,s.workers.map(func(w):return w.cell)]))
		key(KEY_F5);assert(Save.read_slot().state.roads==s.roads)
		print("M23_REAL_WIRING_NEXT_TO_OPEN_HOLE ",[s.ore,s.crystals,s.elapsed_ticks]);quit();return
	if "legacyplant" in a:
		assert(not s.resource_priority.has("basics_exposed_holes"))
		assert(s.roads.has(ROAD_END) and s.structures.get(HOLE,{}).get("kind")=="power_station" and s.structures[HOLE].powered and s.ore==1)
		key(KEY_F5);assert(Save.read_slot().state.structures[HOLE]==s.structures[HOLE])
		print("M23_OLD_EXPOSED_HOLE_PLANT_LAWFUL_COLD_F5 stock=",s.ore,"/",s.crystals," five earlier dens=",s.stock_slug.dens)
		quit();return
	assert(s.roads.has(ROAD_END) and not s.roads.has(HOLE) and not s.structures.has(HOLE) and s.ore>=2 and not s.finished and not s.failed)
	if "before" in a:
		var old:int=s.ore;key(KEY_3 if "station" in a else KEY_2);await click_map(HOLE)
		assert(s.structures.get(HOLE,{}).get("kind")=="power_station" if "station" in a else s.roads.has(HOLE),str([s.message,s.ore,s.crystals]))
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("M23_EXPOSED_HOLE_BEFORE_ACCEPTS_CONSTRUCTION ",[a,s.ore,old,s.roads.has(HOLE),s.structures.get(HOLE,{}),s.elapsed_ticks]);quit();return
	if "full" in a or "legacyfull" in a:
		await clear_neighbour()
		var ore:int=s.ore;var ec:int=s.crystals
		key(KEY_2);await click_map(SAFE_PLANT)
		assert(s.roads.has(SAFE_PLANT) and s.ore==ore-1 and s.cells[FULL_ENTRY]=="floor" and not s.structures.has(FULL_ENTRY) and s._connected.has(SAFE_PLANT))
		await full_down()
		assert(FULL_ENTRY+s.super_side(g._dock_facing)==HOLE and FULL_ENTRY+g._dock_facing==SAFE_PLANT)
		if "full" in a:
			assert(s.resource_priority.get("basics_exposed_holes",false))
			await reject_hover(FULL_ENTRY,"power_station",Vector2i.DOWN)
			assert(not s.structures.has(FULL_ENTRY) and not s.structures.has(HOLE) and s.ore==ore-1 and s.crystals==ec)
			key(KEY_F5);assert(Save.read_slot().state.roads.has(SAFE_PLANT))
			print("M23_EXPOSED_HOLE_FULL_SIDE_REJECTED real non-anchor hole, no debit")
		else:
			assert(not s.resource_priority.has("basics_exposed_holes"))
			var preview:Dictionary=s.single_cell_placement_preview(FULL_ENTRY,"power_station",Vector2i.DOWN)
			assert(preview.get("role")=="valid",str(preview))
			await click_map(FULL_ENTRY)
			assert(s.structures[FULL_ENTRY].powered and s.structures[FULL_ENTRY].full_power_facing==Vector2i.DOWN and s.experimental_plant_body_owner(HOLE)==FULL_ENTRY and s.ore==ore-3 and s.crystals==ec-1)
			key(KEY_F5);assert(Save.read_slot().state.structures[FULL_ENTRY].full_power_facing==Vector2i.DOWN)
			print("M23_LEGACY_HOLE_FULL_SIDE_ACCEPTED non-migrated historical rule")
	elif "native" in a:
		assert(s.resource_priority.get("basics_exposed_holes",false))
		key(KEY_2);await reject_hover(HOLE,"road")
		key(KEY_3);await reject_hover(HOLE,"power_station")
		assert(s.ore==3 and s.crystals==3 and not s.structures.has(HOLE) and not s.roads.has(HOLE))
		await clear_neighbour()
		var ore:int=s.ore;var ec:int=s.crystals
		var preview:Dictionary=s.single_cell_placement_preview(SAFE_PLANT,"power_station")
		assert(preview.get("role")=="valid",str(preview))
		key(KEY_3);await click_map(SAFE_PLANT)
		assert(s.structures[SAFE_PLANT].powered and s.ore==ore-2 and s.crystals==ec-1 and s.roads[ROAD_END])
		await auto_on()
		key(KEY_1);await click_map(Vector2i(6,6))
		clock_until("actual extra ore pays adjacent support",func():return s.ore>=2,55.)
		var air_stock:=[s.ore,s.crystals]
		key(KEY_5);await click_map(AIR_SITE)
		assert(s.structures[AIR_SITE].powered and s.structures[SAFE_PLANT].powered and s.ore==air_stock[0]-2 and s.crystals==air_stock[1]-1)
		var events:Array=[]
		var heard:=func(kind,site,creature,actor):if kind=="slug":events.append([site,creature,actor.den,s.elapsed_ticks])
		s.threat_dispatch.connect(heard)
		key(KEY_1);await gather_eleven()
		clock_until("genuine first home slug emerges from untouched lane",func():return not events.is_empty() and s.monsters.any(func(m):return m.kind=="slug" and m.den==HOLE and m.state!="gone"),180.)
		s.threat_dispatch.disconnect(heard)
		assert(events[0][0]==HOLE and events[0][1]=="slug" and events[0][2]==HOLE and not s.structures.has(HOLE) and not s.roads.has(HOLE) and not s.finished and not s.failed)
		key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters)
		print("M23_OPEN_HOLE_NATIVE_FIRST_SLUG_OK home=",HOLE," event=",events[0]," stock=",s.crystals," air=",s.oxygen_remaining," legal adjacent generator=",SAFE_PLANT)
	else:assert(false,"unknown phase")
	g.queue_free();await process_frame;await process_frame;quit()
