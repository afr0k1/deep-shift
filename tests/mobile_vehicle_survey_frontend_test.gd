extends "res://tests/digger_scanner_frontend_test.gd"
const FACE:=Vector2i(12,5)
func _test()->void:
	root.size=Vector2i(1280,720)
	var game=Game.instantiate();root.add_child(game);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		assert(Campaign.entry("m24",game.completed).unlocked);game.menu.mission_selected.emit("m24")
	else:game.menu.continue_requested.emit()
	game.set_process(false);game._process(0.);assert(game.current_id=="m24");var s=game.sim
	if game.radar.visible:game.hud.view_requested.emit("radar")
	var chart:Dictionary=s.resource_priority.station_survey;assert(chart.has("mobile") and chart.centers.is_empty())
	if "fresh" not in a:
		var j:int=s.workers.find_custom(func(k):return k.vehicle=="small_digger" and k.get("vehicle_scanner",false));assert(j>=0);var w:Dictionary=s.workers[j]
		assert(w.state=="direct_move" and chart.mobile.size()>0 and not chart.tiles.is_empty());var data:=chart.duplicate(true);var cell:Vector2i=w.cell
		assert(s.geology_contacts().size()>0);game.paused=true;for n in 40:game._process(1./30.)
		assert(w.cell==cell and chart==data);game.paused=false
		for n in 600:
			if w.cell==FACE and w.state=="idle":break
			s.advance(.05);game._update_fog()
		assert(w.cell==FACE and w.state=="idle");_tick(game,35)
		var contacts:Dictionary=s.geology_contacts();var hidden:Array=contacts.keys().filter(func(p):return not s.revealed.has(p));assert(not hidden.is_empty())
		for p in hidden:assert(s.surveyed_terrain(p)!="" and game.world._visible_kind(s,p)=="fog")
		s.request_dismount(j);assert(s.parked_vehicles[FACE].vehicle_scanner)
		assert(s.geology_contacts()==contacts if chart.get("parked",false) else s.geology_contacts().is_empty())
		game.hud.view_requested.emit("radar");game.radar.render(s,0.);var picked:Vector2i=hidden[0]
		assert(game.radar.panel._get_tooltip(game.radar._map_point(Vector2(picked))).begins_with("По сканеру:"))
		game.hud.save_requested.emit();assert(Save.read_slot().state.parked_vehicles[FACE].vehicle_scanner)
		print("M24_MOBILE_SCANNER_COLD_OK restored moving paid Digger, no scan while paused, actual unexposed seam mapped; parked vehicle respected this expedition’s scanner rule; chart readable ",picked);quit();return
	assert(chart.tiles.is_empty() and not game.radar.visible)
	var pad := Vector2i(1,8)
	var workshop := Vector2i(2,7)
	_act(game,"power_station",Vector2i(3,7))
	_act(game,"support_station",Vector2i(2,8))
	_act(game,"upgrade",Vector2i(2,8))
	_act(game,"reinforce",Vector2i(5,7))
	_tick(game,120)
	# Service faces north. Clear the initial miner off the connector, then
	# use the ordinary native road and rotation commands.
	game.hud.select_mode("dig")
	var connector:=Vector2i(3,6)
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell==connector:
			game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(1,5))
			_tick(game,45)
	for tile in [connector,Vector2i(2,6)]:
		_act(game,"road",tile)
		assert(game.sim.roads.get(tile,false),game.sim.message)
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.UP: game.hud.dock_orientation_requested.emit()
	_act(game,"upgrade_station",workshop)
	assert(game.sim.structures.get(workshop,{}).get("workshop_facing")==Vector2i.UP,game.sim.message)
	for cell in [Vector2i(3,4),Vector2i(5,4),Vector2i(7,4),Vector2i(9,4),Vector2i(11,4),Vector2i(5,11),Vector2i(6,11),Vector2i(7,11),Vector2i(9,11),Vector2i(11,11),Vector2i(7,6)]:
		_act(game,"dig",cell)
	_tick(game, 1020)
	assert(game.sim.structures[workshop].powered and game.sim.ore >= 19 and game.sim.crystals >= 4,"stock %s %s power %s roads %s plant %s" % [game.sim.ore,game.sim.crystals,game.sim.structures[workshop],game.sim.roads,game.sim.structures[Vector2i(3,7)]])
	_act(game,"teleport_pad",pad)

	_act(game,"vehicle",pad)
	_tick(game,200)
	var index:int=game.sim.workers.find_custom(func(w):return w.vehicle=="small_digger")
	assert(index>=0 and game.sim.workers[index].state=="idle",game.sim.message)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.hud._scanner_action.visible and game.hud._scanner_action.text=="За 5 руды")
	assert(game.sim.geology_contacts().is_empty())
	
	# Same driver and genuine machine, before paying for the scanner.
	_move_clear(game,index,FACE);assert(chart.mobile.is_empty() and chart.tiles.is_empty())
	if "bare_park" in a:
		game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game._process(0.)
		assert(game.hud._parking_action.is_visible_in_tree() and not game.hud._parking_action.disabled);game.hud.vehicle_dismount_requested.emit()
		assert(s.parked_vehicles.has(FACE) and s.workers[index].vehicle=="" and not s.parked_vehicles[FACE].has("vehicle_scanner") and s.parked_survey_radius(FACE)==0)
		var count:int=s.workers.size();var tick:int=s.elapsed_ticks;for n in 100:s.advance(Sim.STEP)
		assert(s.elapsed_ticks>tick+60 and s.geology_contacts().is_empty() and chart.tiles.is_empty() and chart.mobile.is_empty() and count==s.workers.size())
		game.hud.view_requested.emit("radar");game.radar.render(s,0.);assert(game.radar._survey_sweeps().is_empty())
		game.hud.save_requested.emit();assert(Save.read_slot().state.parked_vehicles.has(FACE))
		print("M24_BARE_PARKED_SCANNER_NEGATIVE_OK without paying workshop, same physical Digger spot and multiple survey pulses had no terrain, contacts, detector or ring");quit();return
	_move_clear(game,index,Vector2i(3,5));game.world.vehicle_pressed.emit(index);game._process(0.)
	var funds:int=s.ore;game.hud._scanner_action.pressed.emit();assert(s.ore==funds-5 and s.workers[index].scanner_upgrade_pending)
	_tick(game,5);assert(chart.tiles.is_empty() and not s.workers[index].get("vehicle_scanner",false))
	for n in 500:
		if s.workers[index].get("vehicle_scanner",false):break
		s.advance(.05);game._update_fog()
	assert(s.workers[index].get("vehicle_scanner",false) and not game.radar.visible and s.structures[workshop].powered)
	var w:Dictionary=s.workers[index];var before:int=chart.tiles.size()
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.world.ground_command.emit(FACE)
	var mid:=false
	for n in 1800:
		if w.state!="direct_move":break
		var previous:int=s.elapsed_ticks;s.advance(Sim.STEP);game._update_fog()
		if s.elapsed_ticks!=previous and chart.tiles.size()>before and w.state=="direct_move" and w.cell!=FACE:
			mid=true;break
	assert(mid and s.elapsed_ticks%Sim.FIELD_SURVEY_CYCLE_TICKS==0 and chart.mobile.get(w.cell)==4 and not game.radar.visible and chart.centers.is_empty(),str([w.state,w.cell,s.elapsed_ticks,chart]))
	for p:Vector2i in chart.tiles:assert(not s.revealed.has(p) and game.world._visible_kind(s,p)=="fog")
	game.hud.save_requested.emit();var slot:=Save.read_slot();assert(slot.mission_id=="m24" and slot.state.workers[index].vehicle_scanner and slot.state.resource_priority.station_survey==chart)
	print("M24_PAID_MOVING_SCAN_OK no survey from bare Digger on identical prior trip; actual five ore/physical workshop, closed radar, moving ",w.cell," at tick ",s.elapsed_ticks," new hidden samples=",chart.tiles.size()-before);quit()
