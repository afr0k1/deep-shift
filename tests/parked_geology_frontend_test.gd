extends "res://tests/radar_geological_survey_frontend_test.gd"
const FACE:=Vector2i(12,5)
func sample_candidates(p:Vector2i)->Array:
	var s=g.sim;var out:Array=[]
	for q:Vector2i in s.cells:
		if p.distance_squared_to(q)<=16 and not s.revealed.has(q) and s.surveyed_terrain(q)=="" and s.chart_kind(s.cells[q])!="":out.append(q)
	return out
func step_until(label:String,fn:Callable,limit:int):
	for t in limit:
		if fn.call():break
		g._process(1./30.)
	assert(fn.call(),label)
func dismount(i:int):
	g.hud.select_mode("dig");g.world.vehicle_pressed.emit(i);g._process(0.);assert(g.hud._parking_action.is_visible_in_tree() and not g.hud._parking_action.disabled)
	input_click(g.hud._parking_action.get_global_rect().get_center());g._process(0.);assert(g.sim.workers[i].vehicle=="")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args();assert(g.current_id=="m24");var chart:Dictionary=s.resource_priority.station_survey
	if g.radar.visible:g.hud.view_requested.emit("radar")
	if "historic" in a:
		assert(chart.has("mobile") and not chart.has("parked") and s.parked_vehicles[FACE].vehicle_scanner and s.geology_contacts().is_empty())
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.station_survey.has("parked"));print("M24_PARKED_SCANNER_HISTORIC_OK prior paid scanner parked in a native slot, no retroactive readings or new witnesses");quit();return
	assert(chart.get("parked",false) and chart.centers.is_empty() and not s.workers.any(func(k):return k.get("geologist",false)))
	var proof:=ConfigFile.new()
	if "write" in a:
		var j:int=s.workers.find_custom(func(k):return k.vehicle=="small_digger" and k.get("vehicle_scanner",false));assert(j>=0);var w:Dictionary=s.workers[j]
		assert(w.state=="direct_move");step_until("real paid machine arrives",func():return w.cell==FACE and w.state=="idle",900)
		# Pick a real unsurveyed boundary. Arrive between pulses so only the empty
		# body can make the subsequent observation, not the dismounted driver.
		var at:Vector2i=FACE;var candidates:=sample_candidates(at)
		if candidates.is_empty() or s.elapsed_ticks%30==0:
			var opts:Array=[];for p:Vector2i in s.revealed:
				if s.cells.get(p)=="floor" and not s.structures.has(p) and not s.parked_vehicles.has(p) and p!=at and not sample_candidates(p).is_empty() and s._route(w.cell,p,false,false,false,true)!=null:opts.append(p)
			opts.sort_custom(func(x,y):return at.distance_squared_to(x)<at.distance_squared_to(y))
			for p:Vector2i in opts:
				if sample_candidates(p).is_empty():continue
				g.world.vehicle_pressed.emit(j);g.world.ground_command.emit(p);if w.state!="direct_move":continue
				step_until("drive boundary",func():return w.cell==p and w.state=="idle",1000);candidates=sample_candidates(p)
				if not candidates.is_empty() and s.elapsed_ticks%30!=0:at=p;break
		assert(not candidates.is_empty() and w.cell==at and s.elapsed_ticks%30!=0,str([s.elapsed_ticks,w.cell,sample_candidates(w.cell)]))
		var tick:int=s.elapsed_ticks;var sample:Vector2i=candidates[0];var bank:=[s.ore,s.crystals,s.active_worker_count()];var fog:Dictionary=s.revealed.duplicate();var contacts:Dictionary=s.geology_contacts()
		dismount(j);assert(s.parked_vehicles.get(at,{}).get("vehicle_scanner",false) and w.vehicle=="" and not w.get("vehicle_scanner",false) and s.parked_survey_radius(at)==4)
		assert(s.geology_contacts()==contacts and not g.radar.visible and s.surveyed_terrain(sample)=="" and s.elapsed_ticks==tick)
		proof.set_value("p","at",at);proof.set_value("p","sample",sample);proof.set_value("p","j",j);proof.set_value("p","bank",bank);proof.set_value("p","phase",tick%30);assert(proof.save("user://park-scan-proof.cfg")==OK)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m24" and slot.state.parked_vehicles[at].vehicle_scanner and not slot.state.resource_priority.station_survey.tiles.has(sample) and fog==s.revealed)
		for issue in ["truth","mobile","target"]:
			var x:=slot.duplicate(true)
			match issue:
				"truth":x.state.resource_priority.station_survey.parked=false
				"mobile":x.state.resource_priority.station_survey.erase("mobile")
				"target":x.state.resource_priority.station_survey.mobile[at]=9
			assert(Save._prepare(x).is_empty())
		print("M24_PARKED_SCAN_WRITE_OK actual paid Digger parked at ",at," miners unchanged=",bank[2],", driver no longer carries scanner, unsurveyed ",sample," before next pulse; live contacts retained ",contacts.size()," tick ",tick);quit();return
	assert(proof.load("user://park-scan-proof.cfg")==OK);var at:Vector2i=proof.get_value("p","at");var sample:Vector2i=proof.get_value("p","sample");var j:int=proof.get_value("p","j");var w:Dictionary=s.workers[j];var bank:Array=proof.get_value("p","bank")
	assert(s.parked_survey_radius(at)==4 and s.parked_vehicles[at].vehicle_scanner and w.vehicle=="" and not w.get("vehicle_scanner",false))
	if "control" in a:
		assert(proof.has_section("return"));var tick:int=proof.get_value("return","tick")
		step_until("identical elapsed interval without boarding order",func():return s.elapsed_ticks==tick,3000)
		assert(s.parked_vehicles.has(at) and w.vehicle=="" and s.geology_contacts().has(Vector2i(15,4)) and proof.get_value("return","bank")==[s.ore,s.crystals,s.active_worker_count()])
		print("M24_PARKED_BOARD_ECONOMY_CONTROL_OK untouched parked rig and moving rig reached same time, same actual stock/crew ",[s.ore,s.crystals,s.active_worker_count()],"; only moved rig lost live seam contact");quit();return
	if "read" in a:
		assert(s.elapsed_ticks%30==proof.get_value("p","phase") and s.surveyed_terrain(sample)=="")
		key(KEY_SPACE);var before:=[s.elapsed_ticks,chart.duplicate(true)];for n in 40:g._process(1./30.)
		assert(before==[s.elapsed_ticks,chart]);key(KEY_SPACE)
		step_until("actual empty chassis survey pulse",func():return s.surveyed_terrain(sample)!="",50)
		assert(s.elapsed_ticks%30==0 and chart.mobile.get(at)==4 and not s.revealed.has(sample) and g.world._visible_kind(s,sample)=="fog" and not g.radar.visible and bank==[s.ore,s.crystals,s.active_worker_count()])
		var mapped:=chart.duplicate(true);var live:Dictionary=s.geology_contacts()
		g.hud.select_mode("dig");g.world.miner_pressed.emit(j);g.world.ground_command.emit(Vector2i(3,5));step_until("former driver walks away on foot",func():return w.cell==Vector2i(3,5) and w.state=="idle",1500)
		assert(w.cell.distance_squared_to(at)>16 and s.geology_contacts()==live and chart==mapped and s.parked_survey_radius(at)==4)
		radar_on();step_until("visible passive pulse",func():return s.elapsed_ticks%30==8,60)
		assert(g.radar.panel._get_tooltip(g.radar._map_point(Vector2(at))).contains("сканер работает"))
		var rings:Array=g.radar._survey_sweeps();assert(rings.size()==1 and rings[0].center.is_equal_approx(g.radar._map_point(Vector2(at))) and not rings[0].center.is_equal_approx(g.radar._map_point(w.pos)))
		key(KEY_F5);assert(Save.read_slot().state.resource_priority.station_survey==chart);print("M24_PARKED_SCAN_COLD_OK no new data while paused, first new ",sample," from actual unmanned rig at ",at," with radar closed; driver walked away; one live radius-4 ring at chassis only");quit();return
	assert(w.cell==Vector2i(3,5) and s.surveyed_terrain(sample)!="" and s.geology_contacts().has(Vector2i(15,4)));var known:=chart.duplicate(true);var before_return:=[s.ore,s.crystals,s.active_worker_count()]
	g.hud.select_mode("dig");g.world.miner_pressed.emit(j);g.world.parked_vehicle_pressed.emit(at);g.hud.parked_board_requested.emit()
	assert(before_return==[s.ore,s.crystals,s.active_worker_count()])
	step_until("same driver boards previously parked machine",func():return w.vehicle=="small_digger",1400)
	assert(not s.parked_vehicles.has(at) and s.parked_survey_radius(at)==0 and w.get("vehicle_scanner",false));g.world.vehicle_pressed.emit(j);g.world.ground_command.emit(Vector2i(3,5))
	step_until("same rig physically returned away from field sample",func():return w.cell==Vector2i(3,5) and w.state=="idle",1300)
	radar_on();step_until("next pulse at moved machine",func():return s.elapsed_ticks%30==8,60)
	var rings:Array=g.radar._survey_sweeps();assert(rings.size()==1 and rings[0].center.is_equal_approx(g.radar._map_point(w.pos)) and not rings[0].center.is_equal_approx(g.radar._map_point(Vector2(at))),str([g.radar.visible,rings.size(),w.pos,w.state,w.vehicle,s.elapsed_ticks,g.radar._tracking]))
	assert(s.surveyed_terrain(sample)!="" and chart.tiles.size()>=known.tiles.size() and s.active_worker_count()==bank[2] and s.ore==bank[0] and not s.geology_contacts().has(Vector2i(15,4)) and not s.revealed.has(sample),str([s.surveyed_terrain(sample),sample,chart.tiles.size(),known.tiles.size(),bank,[s.ore,s.crystals,s.active_worker_count()],s.revealed.has(sample)]))
	proof.set_value("return","tick",s.elapsed_ticks);proof.set_value("return","bank",[s.ore,s.crystals,s.active_worker_count()]);assert(proof.save("user://park-scan-proof.cfg")==OK)
	print("M24_PARKED_SCAN_BOARD_OK site stopped scanning after actual boarding and travel; one ring moves with paid Digger, no ghost contact at (15,4), chart retained at ",s.elapsed_ticks);quit()
