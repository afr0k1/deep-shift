extends "res://tests/building_dependencies_frontend_test.gd"
const Save=preload("res://game/mission_save.gd")
func drives()->Array:
	var nodes:Array=[]
	for c in g.world.buildings:
		var entry:Dictionary=g.world.buildings[c]
		if entry.kind=="geological_center":nodes.append([c,entry.node.get_node("GeologicalCenter/RadarDrive")])
	return nodes
func set_geo(c:Vector2i,heading:Vector2i):
	g.hud.select_mode("geological_center")
	for n in 4:
		if g._dock_facing==heading:break
		g.hud.dock_orientation_requested.emit()
	assert(g._dock_facing==heading)
	g.world.focus_cell(c,8.0);g.world.render(g.sim,0.)
	var at:=screen_cell(c)
	for n in 12:
		if at.is_finite() and not g.hud.blocks_crew_pointer(at):break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(c)
	assert(at.is_finite() and not g.hud.blocks_crew_pointer(at),str(c)+" no live pointer")
	input_click(at);g._process(0.);await process_frame
	assert(g.sim.structures.get(c,{}).get("powered",false) and g.sim.structures[c].geo_facing==heading,str(g.sim.message))
func toggle(c:Vector2i):
	act("dig",c);await process_frame
	assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
func layout_sites(skip:Vector2i,heading:Vector2i)->Vector2i:
	var candidates:Array=g.sim.revealed.keys() if g.sim.revealed is Dictionary else g.sim.revealed
	candidates.sort_custom(func(a,b):return (a-g.sim.base).length_squared()<(b-g.sim.base).length_squared())
	for c in candidates:
		if c==skip or g.sim.cells.get(c)!="floor" or g.sim.workers.any(func(w):return w.cell in [c,c+heading]):continue
		if g.sim.single_cell_placement_preview(c,"geological_center",heading).role!="valid":continue
		g.world.focus_cell(c,8.0);g.world.render(g.sim,0.)
		var at:=screen_cell(c)
		for n in 12:
			if at.is_finite() and not g.hud.blocks_crew_pointer(at):return c
			key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(c)
	return Vector2i(-1,-1)
func sample(dt:float,count:int)->Dictionary:
	var a:=drives();assert(a.size()==2)
	var first_angles:Array=a.map(func(rec):return rec[1].rotation.y)
	var before:int=g.sim.elapsed_ticks
	for n in count:g._process(dt)
	var after_angles:Array=a.map(func(rec):return rec[1].rotation.y)
	var d:=float(g.sim.elapsed_ticks-before)*Sim.STEP*.39/.8
	var delta:Array=[]
	for i in 2:delta.append(angle_difference(first_angles[i],after_angles[i]))
	return {"ticks":g.sim.elapsed_ticks-before,"rotation":delta,"expected":d}
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "read_survey" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m24");var chart:Dictionary=s.resource_priority.station_survey;assert(chart.centers.size()==2 and not chart.tiles.is_empty());var saved:=chart.duplicate(true)
		var centers:Array=chart.centers.keys();assert(centers.all(func(c):return not s.structures[c].powered) and s.geology_contacts().is_empty())
		await toggle(centers[0]);assert(s.structures[centers[0]].powered and not s.structures[centers[1]].powered and chart==saved)
		print("M24_TWO_SURVEY_COLD_OK no live signal from either dark center on Continue, one independently reactivated, no extra cells credited");quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and drives().size()==2)
		var entries:=drives();var dark:Array=entries.filter(func(rec):return not rec[1].active);var on:Array=entries.filter(func(rec):return rec[1].active)
		assert(dark.size()==1 and on.size()==1)
		var snapshot:=ConfigFile.new();assert(snapshot.load("user://geo-test.cfg")==OK)
		assert(g.sim.elapsed_ticks==snapshot.get_value("proof","tick") and absf(angle_difference(on[0][1].rotation.y,snapshot.get_value("proof","angle")))<.00001)
		assert(is_equal_approx(on[0][1]._activity_materials[0].emission_energy_multiplier,snapshot.get_value("proof","level")))
		var off_angle:float=dark[0][1].rotation.y;var before:int=g.sim.elapsed_ticks
		for n in 30:g._process(1./30.)
		assert(is_equal_approx(off_angle,dark[0][1].rotation.y) and g.sim.elapsed_ticks>before)
		await toggle(dark[0][0]);assert(g.sim.structures[dark[0][0]].powered and drives().all(func(rec):return rec[1].active))
		print("GEO_CLOCK_COLD_OK exact powered angle and material; dark home stayed fixed; power on resumes real scanner")
		quit();return
	if "earned" not in args:g.completed=Campaign.PLAYABLE.keys()
	g._show_menu();await process_frame;await launch_row(23,"earned" in args);g.set_process(false);g._process(0.)
	for a in [["power_station",Vector2i(3,7)],["support_station",Vector2i(2,7)],["teleport_pad",Vector2i(2,6)],["upgrade",Vector2i(2,7)]]:act(a[0],a[1])
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:act("dig",c)
	clock_until("actual mined materials for two surveys",func():return g.sim.ore>=30 and g.sim.crystals>=6,40.)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	for c in g.sim.queued.duplicate():act("dig",c)
	var a:=layout_sites(Vector2i(-1,-1),Vector2i.RIGHT);assert(a!=Vector2i(-1,-1));await set_geo(a,Vector2i.RIGHT)
	var b:=layout_sites(a,Vector2i.DOWN);assert(b!=Vector2i(-1,-1));await set_geo(b,Vector2i.DOWN)
	var entries:=drives();assert(entries.size()==2 and entries.all(func(rec):return rec[1].active))
	var initial_fog=g.sim.revealed.duplicate();var contacts=g.sim.geology_contacts().duplicate()
	if "survey" in args:
		var s=g.sim;var chart:Dictionary=s.resource_priority.station_survey
		assert(chart.centers.size()==2 and chart.centers[a]==1 and chart.centers[b]==1)
		var total:=0
		for p:Vector2i in s.cells:
			if s.revealed.has(p):continue
			var inside:bool=p.distance_squared_to(a)<=16 or p.distance_squared_to(b)<=16
			assert((s.surveyed_terrain(p)!="")==inside)
			if inside:total+=1;assert(g.world._visible_kind(s,p)=="fog")
		assert(total>0);await toggle(a);await toggle(b);assert(s.geology_contacts().is_empty() and not s.structures[a].powered and not s.structures[b].powered and initial_fog==s.revealed)
		key(KEY_F5);assert(Save.read_slot().state.resource_priority.station_survey==chart)
		print("M24_TWO_SURVEY_MEMORY_OK actual survey centers ",a," ",b,"; exactly ",total," hidden samples in union; primary view still fog, both centers dark and no live contacts");quit();return
	if "baseline" in args:
		var baseline:=sample(.2,5)
		assert(baseline.ticks>0 and absf(baseline.rotation[0])<.00001 and absf(baseline.rotation[1])<.00001)
		var angle:float=entries[0][1].rotation.y;entries[0][1]._process(.2);assert(absf(angle_difference(angle,entries[0][1].rotation.y))>.05)
		print("GEO_CLOCK_BASELINE real two buildings simulation advanced ",baseline.ticks," ticks yet own node clock did not; independent frame callback moves")
		quit();return
	var d0=entries[0][1];var d1=entries[1][1]
	assert(not d0.is_processing() and not d1.is_processing() and d0._activity_materials.size()==2 and d1._activity_materials.size()==2)
	assert(d0._activity_materials[0]!=d1._activity_materials[0] and absf(angle_difference(d0.rotation.y,d1.rotation.y))>.05)
	var first:=sample(.2,5);var second:=sample(1./30.,30)
	assert(first.ticks==second.ticks and first.ticks>0)
	for data in [first,second]:
		for delta in data.rotation:assert(absf(delta-data.expected)<.00001,str(data))
	while g.speed<2.:g.hud.time_requested.emit("faster")
	var fast:=sample(.1,5)
	assert(fast.ticks==first.ticks)
	for delta in fast.rotation:assert(absf(delta-fast.expected)<.00001)
	while g.speed>1.:g.hud.time_requested.emit("slower")
	key(KEY_ESCAPE);var pause_angles:Array=drives().map(func(rec):return rec[1].rotation.y);var tick:int=g.sim.elapsed_ticks
	for n in 10:g._process(.1)
	assert(g.sim.elapsed_ticks==tick and drives().map(func(rec):return rec[1].rotation.y)==pause_angles)
	key(KEY_ESCAPE);g._process(0.)
	assert(g.sim.revealed==initial_fog and g.sim.geology_contacts()==contacts)
	await toggle(a);assert(not g.sim.structures[a].powered and g.sim.structures[b].powered)
	var on:Array=drives().filter(func(rec):return rec[1].active);assert(on.size()==1)
	var snapshot:=ConfigFile.new();snapshot.set_value("proof","tick",g.sim.elapsed_ticks);snapshot.set_value("proof","angle",on[0][1].rotation.y);snapshot.set_value("proof","level",on[0][1]._activity_materials[0].emission_energy_multiplier);assert(snapshot.save("user://geo-test.cfg")==OK)
	key(KEY_F5);assert(Save.read_slot().state.elapsed_ticks==g.sim.elapsed_ticks)
	print("GEO_CLOCK_WRITE_OK actual two independently lit scanners ",a," ",b," fixed increments ",first," ",second," ",fast," paused, same fog/contacts, dark power and real save")
	quit()
