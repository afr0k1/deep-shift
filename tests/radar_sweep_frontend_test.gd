extends "res://tests/radar_geological_survey_frontend_test.gd"
const FACE:=Vector2i(12,5)
func pulse(n:int):
	clock_until("game tick in sweep "+str(n),func():return g.sim.elapsed_ticks%30==n,4.)
func source_ring(pos:Vector2,reach:int)->Dictionary:
	var r=g.radar
	var phase:=float(g.sim.elapsed_ticks%30)/30.
	var unit:float=r.layout.size.x/float(g.sim.width)
	var clip:Rect2=r.layout.intersection(r.MAP_AREA).grow(-r.SWEEP_DOT_RADIUS)
	for ring:Dictionary in r._survey_sweeps():
		if not ring.center.is_equal_approx(r._map_point(pos)):continue
		assert(is_equal_approx(ring.radius,reach*phase*unit) and ring.dots.size()>0)
		for p:Vector2 in ring.dots:
			assert(clip.has_point(p) and absf(p.distance_to(ring.center)-ring.radius)<.0001)
		return ring
	assert(false,"missing source at "+str(pos)+" active rings "+str(r._survey_sweeps()));return {}
func tap_radar(pos:Vector2):
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=g.radar._map_point(pos);g.radar._pick(e)
func station_switch(p:Vector2i):
	order("dig",p);assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
	input_click(g.hud._power_action.get_global_rect().get_center());g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var r=g.radar;radar_on()
	var args:=OS.get_cmdline_user_args()
	if "centers" in args:
		assert(g.current_id=="m24");var cs:Array=s.resource_priority.station_survey.centers.keys()
		assert(cs.size()==2 and cs.all(func(c):return not s.structures[c].powered))
		pulse(24);var saved:Dictionary=s.resource_priority.station_survey.duplicate(true);var stock:=[s.crystals,s.ore]
		assert(r._survey_sweeps().is_empty());station_switch(cs[0]);assert(s.structures[cs[0]].powered and r._survey_sweeps().size()==1)
		source_ring(Vector2(cs[0]),4);station_switch(cs[1]);assert(r._survey_sweeps().size()==2)
		source_ring(Vector2(cs[0]),4);source_ring(Vector2(cs[1]),4)
		r._zoom_by(2,Vector2(cs[0])+Vector2(4,0));var edge:=source_ring(Vector2(cs[0]),4)
		assert(edge.dots.size()<clampi(ceili(TAU*edge.radius/3.5),12,84),"real ring must cross map frame at tested zoom")
		station_switch(cs[0]);assert(r._survey_sweeps().size()==1);source_ring(Vector2(cs[1]),4)
		assert(s.resource_priority.station_survey==saved and [s.crystals,s.ore]==stock)
		print("M24_TWO_SWEEPS_OK distinct actual centers ",cs,"; off/one/two/one individual rings, clipped zoom; no new survey or bank changes");quit();return
	if "vehicle" in args:
		assert(g.current_id=="m24" and s.parked_vehicles[FACE].vehicle_scanner and s.resource_priority.station_survey.centers.is_empty())
		var j:int=s.workers.find_custom(func(w):return w.state=="idle" and w.vehicle=="" and w.cell.distance_squared_to(FACE)<=2)
		assert(j>=0,str(s.workers.map(func(w):return [w.cell,w.state,w.get("driver",false)])))
		if s.resource_priority.station_survey.get("parked",false):
			pulse(6);assert(r._survey_sweeps().size()==1);source_ring(Vector2(FACE),4)
		else:assert(r._survey_sweeps().is_empty())
		g.hud.select_mode("dig");g.world.miner_pressed.emit(j);g.world.parked_vehicle_pressed.emit(FACE);g.hud.parked_board_requested.emit()
		clock_until("actual driver enters parked scanner-equipped digger",func():return s.workers[j].vehicle=="small_digger",30.)
		g.world.vehicle_pressed.emit(j);g.world.ground_command.emit(Vector2i(3,5))
		clock_until("occupied vehicle fractional position at visible phase",func():return s.workers[j].state=="direct_move" and s.elapsed_ticks%30>2 and s.workers[j].pos.distance_to(Vector2(s.workers[j].cell))>.12,20.)
		assert(r._survey_sweeps().size()==1);source_ring(s.workers[j].pos,4);print("M24_DIGGER_SWEEP_OK expected saved parking rule; normal boarding centered scanner ring centered on moving vehicle at ",s.workers[j].pos," not route destination");quit();return
	assert(g.current_id=="m16");var j:int=s.workers.find_custom(func(w):return w.get("geologist",false));assert(j>=0 and not s.structures[GEO].powered)
	var w:Dictionary=s.workers[j];var snapshot:=ConfigFile.new()
	if "read" in args:
		assert(snapshot.load("user://sweep-proof.cfg")==OK and s.elapsed_ticks==snapshot.get_value("s","tick"))
		var cold:=source_ring(w.pos,2);assert(w.pos.is_equal_approx(snapshot.get_value("s","pos")) and cold.center.is_equal_approx(snapshot.get_value("s","center")) and is_equal_approx(cold.radius,snapshot.get_value("s","radius")) and is_equal_approx(cold.alpha,snapshot.get_value("s","alpha")))
		print("M16_SWEEP_COLD_OK restored same simulation tick ",s.elapsed_ticks," and moving center, radius, brightness from actual save");quit();return
	assert(s.elapsed_ticks%30==0 and r._survey_sweeps().is_empty() and w.state=="direct_move",str([s.elapsed_ticks,w.state,w.pos]))
	var fog:Dictionary=s.revealed.duplicate();var chart:Dictionary=s.resource_priority.station_survey.duplicate(true);var stock:=[s.ore,s.crystals]
	pulse(1);var small:=source_ring(w.pos,2);pulse(3);var big:=source_ring(w.pos,2)
	assert(big.radius>small.radius and big.alpha<small.alpha and w.pos!=Vector2(w.target) and r._survey_sweeps().size()==1,str([small.radius,big.radius,small.alpha,big.alpha,w.pos,w.target,r._survey_sweeps().size()]))
	key(KEY_SPACE);var before:Array=r._survey_sweeps();for n in 60:g._process(1./30.)
	assert(r._survey_sweeps()==before);key(KEY_SPACE)
	g.hud.view_requested.emit("radar");assert(not r.visible and r._survey_sweeps().is_empty());radar_on()
	var focuses:Array=[];r.focus_requested.connect(func(p):focuses.append(p));tap_radar(w.pos);assert(r._worker_selected==j and focuses.size()==1)
	r._track_button.pressed.emit();assert(r._tracking and r._survey_sweeps().is_empty());r._track_button.pressed.emit();assert(not r._tracking)
	var count:=0
	for dims in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size=dims;await process_frame
		for mode in ["compact","auto","large"]:
			g.graphics.set_preferences({"hud_scale":mode});g._apply_hud_scale();r.render(s,0.)
			var ring:=source_ring(w.pos,2);assert(is_equal_approx(ring.radius,big.radius))
			for dot:Vector2 in ring.dots:assert(r.panel.get_global_rect().has_point(r.panel.get_global_transform()*dot))
			count+=1
	assert(count==18 and fog==s.revealed and chart==s.resource_priority.station_survey and stock==[s.ore,s.crystals])
	snapshot.set_value("s","tick",s.elapsed_ticks);snapshot.set_value("s","pos",w.pos);snapshot.set_value("s","center",big.center);snapshot.set_value("s","radius",big.radius);snapshot.set_value("s","alpha",big.alpha);assert(snapshot.save("user://sweep-proof.cfg")==OK)
	key(KEY_F5);assert(Save.read_slot().state.elapsed_ticks==s.elapsed_ticks);print("M16_MOVING_SWEEP_OK zero/1/3 ticks, center ",w.pos," radius ",small.radius," to ",big.radius," alpha ",small.alpha," to ",big.alpha,"; pause, map close/tracking, normal pick, 18 clipped layouts");quit()
