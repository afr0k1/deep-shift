extends "res://tests/radar_geological_survey_frontend_test.gd"
const START:=Vector2i(5,3)
const PASS:=Vector2i(5,2)
const END:=Vector2i(5,1)
const SAMPLE:=Vector2i(3,2)
func move_to(i:int,p:Vector2i):
	var w:Dictionary=g.sim.workers[i];g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g.world.ground_command.emit(p);assert(w.state=="direct_move" or w.cell==p,g.sim.message)
func arrive(i:int,p:Vector2i):
	clock_until("worker physically at "+str(p),func():return g.sim.workers[i].cell==p and g.sim.workers[i].state=="idle",95.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(15,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m16")
	var chart:Dictionary=s.resource_priority.station_survey
	if "older" in a:
		assert(not chart.has("mobile") and not chart.centers.is_empty());key(KEY_F5);assert(not Save.read_slot().state.resource_priority.station_survey.has("mobile"));print("M16_MOBILE_HISTORIC_STATION_ONLY_OK existing stationary chart preserved without retrospective mobile witnesses");quit();return
	assert(chart.has("mobile") and not s.revealed.has(SAMPLE))
	if "fresh" in a:
		assert(not s.workers.any(func(k):return k.get("geologist",false)) and chart.tiles.is_empty())
		if g.radar.visible:g.hud.view_requested.emit("radar")
		assert(not g.radar.visible)
		move_to(0,START);arrive(0,START);var start_tick:int=s.elapsed_ticks;move_to(0,END)
		clock_until("unqualified worker on same later scan route",func():return s.workers[0].cell==PASS,35.)
		var passage_ticks:int=s.elapsed_ticks-start_tick;arrive(0,END)
		assert(chart.tiles.is_empty() and not s.revealed.has(SAMPLE) and chart.mobile.is_empty())
		order("power_station",PLANT);order("dig",PLANT);g.hud.energy_requested.emit();clock_until("true fuel",func():return s.structures[PLANT].powered,45.)
		order("support_station",AIR);order("upgrade",AIR);order("geological_center",GEO)
		assert(s.structures[GEO].powered and chart.centers[GEO]==1 and s.surveyed_terrain(SAMPLE)=="")
		order("dig",GEO);g.hud.geologist_training_requested.emit();clock_until("actual awarded geologist course",func():return s.workers.any(func(k):return k.get("geologist",false)),55.)
		var j:int=s.workers.find_custom(func(k):return k.get("geologist",false));var w:Dictionary=s.workers[j]
		if s.structures[GEO].powered:order("dig",GEO);g.hud.structure_power_requested.emit();g._process(0.)
		assert(not s.structures[GEO].powered and w.vehicle=="")
		move_to(j,START);arrive(j,START);assert(s.surveyed_terrain(SAMPLE)=="")
		# Let the same physical trip encounter the fixed pulse inside its middle
		# cell, not at the destination. Wait using ordinary active game time.
		var align:int=posmod(30-passage_ticks-2,30)
		clock_until("field clock before traversal",func():return s.elapsed_ticks%30==align,4.)
		var fog:Dictionary=s.revealed.duplicate();var eco:=[s.crystals,s.ore,s.delivered_crystals];assert(not g.radar.visible)
		move_to(j,END);clock_until("geologist takes a new radar sample while still walking",func():return s.surveyed_terrain(SAMPLE)!="",15.)
		assert(w.state=="direct_move" and w.cell==PASS and w.target==END and w.pos!=Vector2(END) and s.elapsed_ticks%30==0 and chart.mobile.get(PASS)==2 and not s.revealed.has(SAMPLE) and s.surveyed_terrain(SAMPLE)=="cavern" and not g.radar.visible and g.world._visible_kind(s,SAMPLE)=="fog")
		assert(eco==[s.crystals,s.ore,s.delivered_crystals] and s.revealed==fog and s.geology_contacts().has(Vector2i(6,3)))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[j].cell==PASS and slot.state.resource_priority.station_survey==chart)
		for issue in ["distance","unknown","remove"]:
			var x:=slot.duplicate(true);var q:Dictionary=x.state.resource_priority.station_survey
			match issue:
				"distance":q.mobile[PASS]=99
				"unknown":q.mobile[SAMPLE]=2
				"remove":q.mobile.erase(PASS)
			assert(Save._prepare(x).is_empty())
		print("M16_MOVING_GEOLOGIST_PULSE_OK ordinary scout found nothing; real graduate mapped hidden (3,2) from (5,2) while walking at tick ",s.elapsed_ticks," with radar closed and base scanner off");quit();return
	var j:int=s.workers.find_custom(func(k):return k.get("geologist",false));var w:Dictionary=s.workers[j]
	assert(w.state=="direct_move" and w.cell==PASS and chart.mobile.get(PASS)==2 and not s.structures[GEO].powered and s.surveyed_terrain(SAMPLE)=="cavern")
	key(KEY_SPACE);var before:=[s.elapsed_ticks,w.pos,chart.duplicate(true)];for n in 50:g._process(1./30.)
	assert([s.elapsed_ticks,w.pos,chart]==before);key(KEY_SPACE)
	arrive(j,END);move_to(j,Vector2i(2,5));arrive(j,Vector2i(2,5));radar_on()
	assert(hover(SAMPLE)=="По сканеру: скрытая полость" and not s.geology_contacts().has(Vector2i(6,3)) and not s.revealed.has(SAMPLE))
	point(GATE);clock_until("physically reveal the surveyed cell",func():return s.revealed.has(SAMPLE),70.);assert(s.surveyed_terrain(SAMPLE)=="" and g.world._visible_kind(s,SAMPLE)=="floor" and hover(SAMPLE)=="Пол пещеры")
	print("M16_MOVING_GEOLOGIST_COLD_OK restored mid-route with no second award on pause; survey readable after walking away, stopped live signal, real wall opens chamber");quit()
