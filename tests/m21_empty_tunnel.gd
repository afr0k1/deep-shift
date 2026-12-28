extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(1,9)
const SUPPORT:=Vector2i(1,8)
const Save=preload("res://game/mission_save.gd")
func check(ok:bool,desc:String)->bool:
	if not ok:
		push_error("EMPTY_TUNNEL_FAILED "+desc);quit(1)
	return ok
func select_empty(c:Vector2i)->bool:
	key(KEY_1)
	g.world.render(g.sim,0.)
	var rig:Node3D=g.world.parked.get(c)
	if rig==null:return false
	for y in [.34,.52,.7,1.,.1]:
		for x in [0.,.20,-.20]:
			var p:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3(x,y,0.))
			var tile:Vector2i=g.world._pick(p)
			if g.world._pick_parked_vehicle(p,g.world._pick_distance_sq,tile)==c:
				input_click(p)
				if g._selected_parked==c:return true
	return false
func select_tunnel(i:int)->bool:
	key(KEY_1)
	for turn in 12:
		g.world.render(g.sim,0.)
		var rig:Node3D=g.world.fleets.get(i)
		if rig==null:return false
		for y in [.34,.52,.7,1.,.1,1.3]:
			for x in [0.,.20,-.20,.38,-.38,.55,-.55]:
				for z in [0.,.22,-.22,.44,-.44]:
					var p:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3(x,y,z))
					var tile:Vector2i=g.world._pick(p)
					if g.world._pick_vehicle(p,g.world._pick_distance_sq,tile)==i:
						input_click(p)
						if g._selected_vehicle==i:return true
		key(KEY_Q)
	return false
func right_click(p:Vector2):
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
func order_tunnel():
	key(KEY_1)
	input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_tunnel"][0]
	if not check(b.is_visible_in_tree() and not b.disabled,"empty aircraft tool hidden"):return
	input_click(b.get_global_rect().get_center());await process_frame
	if not check(g.mode=="vehicle_empty_tunnel","wrong tool"):return
	input_click(screen_cell(PAD));g._process(0.);await process_frame
func toggle_pad():
	cell(PAD,KEY_1);await process_frame
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
func radar_focus(c:Vector2i):
	if not g.radar.visible:key(KEY_M)
	g._process(0.)
	var at_map:Vector2=g.radar.panel.get_global_rect().position+g.radar._map_point(Vector2(c))*g.radar.panel.scale
	if g.radar.panel.get_global_rect().has_point(at_map):input_click(at_map)
	if g.radar.visible:key(KEY_M)
	g.world.render(g.sim,0.)
func issue_move(index:int,c:Vector2i)->bool:
	radar_focus(g.sim.workers[index].cell)
	if not select_tunnel(index):return false
	# Native radar focusing is an ordinary camera action; no new terrain is revealed.
	radar_focus(c)
	for rotation in 12:
		for lift in [0.02,.16,.3,.5,1.0,1.4]:
			for z in [0.,.25,-.25,.4,-.4]:
				for x in [0.,.25,-.25,.4,-.4]:
					var at:Vector2=g.world.cam.unproject_position(Vector3(c.x+x,lift,c.y+z))
					if not root.get_visible_rect().has_point(at) or g.world._is_crew_pointer_blocked(at) or g.world._pick(at)!=c:continue
					var reported:=[false]
					var watch:=func(clicked):reported[0]=clicked==c
					g.world.ground_command.connect(watch)
					right_click(at)
					g.world.ground_command.disconnect(watch)
					if reported[0]:
						print("MOVE_REQUEST cell=",c," pos=",at," from=",g.sim.workers[index].cell," state=",g.sim.workers[index].state," note=",g.sim.message)
						return g.sim.workers[index].state=="direct_move" and g.sim.workers[index].target==c
		key(KEY_Q);g.world.render(g.sim,0.)
	print("MOVE_INPUT_MISSED ",c," center=",g.world.cam.unproject_position(Vector3(c.x,0,c.y))," selected=",g._selected_vehicle)
	return false
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		if not Campaign.entry("m21",g.completed).unlocked:g.completed=Campaign.PLAYABLE.keys()
		g._show_menu();await process_frame
		await launch_row(20);g.set_process(false)
		if not check(g.current_id=="m21" and g.sim.vehicle_parking,"fresh actual flight mission unavailable"):return
		if g.sim.auto_collect:
			if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
			input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		var gap:=Vector2i(2,8)
		cell(gap,KEY_1)
		clock_until("clear real destroyed power connector",func():return g.sim.cells[gap]=="floor",25.)
		if not check(g.sim.cells[gap]=="floor","no cleared gap"):return
		cell(gap,KEY_2);await process_frame
		if not check(g.sim.structures[PAD].powered and g.sim.structures[SUPPORT].powered,"power network not restored"):return
		var stock:int=g.sim.crystals
		await order_tunnel()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"level I pad wrongly accepted aircraft"):return
		cell(PAD,KEY_7);await process_frame
		if not check(g.sim.structures[PAD].level==2,"pad not upgraded"):return
		await toggle_pad()
		await order_tunnel()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark pad wrongly accepts aircraft"):return
		await toggle_pad()
		var crew:int=g.sim.workers.size();var ore:int=g.sim.ore
		if not check(stock>=3 and not g.sim.workers.any(func(w):return w.get("pilot",false) or w.get("driver",false)),"start needs ordinary unqualified workers and stock"):return
		await order_tunnel()
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-3 and g.sim.ore==ore and g.sim.workers.size()==crew and not g.sim.workers.any(func(w):return w.vehicle!=""),"independent arrival failed: "+str(g.sim.message)):return
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		var rig:Node3D=g.world.parked.get(bay)
		if not check(rig!=null and rig.find_child("MainRotor",true,false)!=null and g.world._empty_vehicle_arrivals.has(bay),"real aircraft or arrival node absent"):return
		var d:Node3D=rig.find_child("Driver",true,false) as Node3D
		if not check(d==null or not d.visible,"fake pilot model"):return
		key(KEY_F5)
		var data:Dictionary=Save.read_slot()
		if not check(data.state.parked_vehicles[bay].get("independent_driver",false) and data.state.parked_vehicles[bay].vehicle_paid_crystals==3,"paid record not persisted"):return
		var invalid:=data.duplicate(true);invalid.state.parked_vehicles[bay].vehicle_paid_crystals=2
		if not check(Save._prepare(invalid).is_empty(),"malformed receipt accepted"):return
		print("EMPTY_TUNNEL_PAID_COLD_READY bay=",bay," crystal ",stock,"->",g.sim.crystals," crew=",crew)
	elif "queue" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m21" and g.sim.parked_vehicles.size()==1 and g.world._empty_vehicle_arrivals.is_empty(),"cold empty aircraft restore"):return
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		await toggle_pad()
		if not check(not g.sim.structures[PAD].powered,"pilot school must be dark"):return
		if not check(select_empty(bay),"empty aircraft screen pick failed"):return
		if not check(g.hud._parking_action.text=="Пилот" and not g.hud._parking_action.disabled,"Get Pilot tool absent"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false) and not g.sim.workers.any(func(w):return w.state in ["training_pilot","training_driver"]),"wrong role or dark training"):return
		if not check(g.hud._parking_action.text=="Отменить","missing cancellation"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles[bay].has("driver_requested"),"pilot cancellation failed"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false),"pilot requeue failed"):return
		key(KEY_F5);print("EMPTY_TUNNEL_PILOT_REQUEST_SAVED")
	elif "fly" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0];var stock:int=g.sim.crystals
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false) and not g.sim.structures[PAD].powered,"cold waiting pilot order lost"):return
		await toggle_pad()
		if not check(g.sim.structures[PAD].powered,"could not restore pilot school"):return
		clock_until("independent Pilot boards",func():return g.sim.workers.any(func(w):return w.vehicle=="tunnel_scout"),45.)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout")
		if not check(index>=0 and g.sim.workers[index].get("pilot",false) and not g.sim.workers[index].get("driver",false) and g.sim.workers[index].get("vehicle_paid_crystals",0)==3 and g.sim.workers[index].get("independent_driver",false) and g.sim.crystals==stock and not g.sim.parked_vehicles.has(bay),"Pilot was not independently trained/charged twice"):return
		print("EMPTY_TUNNEL_PILOT_COLD_OK")
		var lava:=Vector2i(7,11)
		for tile in [Vector2i(3,9),Vector2i(5,9),Vector2i(7,10),lava]:
			if not check(select_tunnel(index) and g.sim.revealed.has(tile),"cannot select craft or known tile "+str(tile)):return
			if not check(issue_move(index,tile),"actual ground input failed "+str(tile)):return
			await process_frame
			clock_until("actual aircraft moves to "+str(tile),func():return g.sim.workers[index].state=="idle" and g.sim.workers[index].cell==tile,15.)
			if not check(g.sim.workers[index].cell==tile,"aircraft never reached tile"):return
		if not check(g.sim.cells[lava]=="lava" and g.world.fleets[index].position.y>.45,"actual hover over lava failed"):return
		key(KEY_F5);var data:Dictionary=Save.read_slot()
		if not check(data.state.workers[index].cell==lava and data.state.workers[index].get("pilot",false),"lava save invalid"):return
		var invalid:=data.duplicate(true);invalid.state.workers[index].erase("pilot");invalid.state.workers[index]["driver"]=true
		if not check(Save._prepare(invalid).is_empty(),"Driver substituted for Pilot"):return
		print("EMPTY_TUNNEL_LAVA_HOVER_SAVED")
	elif "land" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout")
		if not check(index>=0 and g.sim.workers[index].cell==Vector2i(7,11) and g.sim.workers[index].get("pilot",false) and g.world.fleets[index].position.y>.45,"cold lava hover not restored"):return
		var hidden:=Vector2i(14,8)
		if not check(not g.sim.revealed.has(hidden),"hidden geometry exposed"):return
		if not check(select_tunnel(index),"cannot pick flying craft"):return
		var before:Dictionary=g.sim.revealed.duplicate()
		var bank:=Vector2i(7,14)
		if not check(issue_move(index,bank),"actual dry bank input failed"):return
		await process_frame
		clock_until("lands on known dry bank",func():return g.sim.workers[index].state=="idle" and g.sim.workers[index].cell==bank,20.)
		if not check(g.sim.workers[index].cell==bank and not g.sim.revealed.has(hidden),"failed dry landing or leaked fog"):return
		for i in 30:g._process(1./30.)
		if not check(g.world.fleets[index].position.y<.2,"not physically landed"):return
		if not check(select_tunnel(index) and g.hud._parking_action.text=="Выйти" and not g.hud._parking_action.disabled,"dry pilot exit unavailable"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles.get(bank,{}).get("independent_driver",false) and not g.sim.workers[index].has("independent_driver"),"receipt flag not transferred to parked aircraft"):return
		if not check(select_empty(bank),"parked aircraft lost selection"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		clock_until("Pilot reboards",func():return g.sim.workers[index].vehicle=="tunnel_scout",15.)
		if not check(g.sim.workers[index].get("independent_driver",false) and not g.sim.parked_vehicles.has(bank),"cold reboard lost license/receipt"):return
		key(KEY_F5)
		print("EMPTY_TUNNEL_LAVA_DRY_REPARK_OK")
	elif "water" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("pilot",false) and w.get("independent_driver",false))
		if not check(index>=0,"cold pilot reboard lost"):return
		# Use the actual northern authored gates to survey the east water cavern.
		for gate in [Vector2i(10,6),Vector2i(21,3)]:
			if not check(g.sim.revealed.has(gate) and g.sim.cells[gate]=="wall","gate not yet surveyed "+str(gate)):return
			radar_focus(gate);cell(gate,KEY_1)
			clock_until("ordinary workers open surveyed gate "+str(gate),func():return g.sim.cells[gate] in ["floor","rubble"],50.)
			if not check(g.sim.cells[gate] in ["floor","rubble"],"gate did not open"):return
		var liquid:=Vector2i(23,7)
		var bank:=Vector2i(24,8)
		if not check(g.sim.revealed.has(liquid) and g.sim.cells[liquid]=="water","eastern water not naturally discovered"):return
		for dest in [Vector2i(9,6),Vector2i(11,6),Vector2i(20,3),Vector2i(22,3),Vector2i(23,6),liquid]:
			if not check(g.sim.revealed.has(dest),"unknown route tile "+str(dest)):return
			if not check(issue_move(index,dest),"normal right-click failed "+str(dest)):return
			clock_until("known flight to "+str(dest),func():return g.sim.workers[index].state=="idle" and g.sim.workers[index].cell==dest,30.)
			if not check(g.sim.workers[index].cell==dest,"waypoint never reached"):return
		if not check(g.world.fleets[index].position.y>.45 and g.sim.cells[liquid]=="water","hover above actual water not verified"):return
		if not check(select_tunnel(index) and g.hud._parking_action.disabled,"water cannot allow pilot to exit"):return
		key(KEY_F5)
		var data:Dictionary=Save.read_slot()
		if not check(data.state.workers[index].cell==liquid and data.state.workers[index].get("independent_driver",false),"water flight save invalid"):return
		print("EMPTY_TUNNEL_WATER_HOVER_SAVED")
	elif "water_land" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout")
		if not check(index>=0 and g.sim.workers[index].cell==Vector2i(23,7) and g.world.fleets[index].position.y>.45,"water hover not restored"):return
		var bank:=Vector2i(24,8)
		if not g.sim.revealed.has(bank):
			# The far shore is genuinely hidden until the southern gate is mined.
			var gate:=Vector2i(21,12)
			if not check(g.sim.revealed.has(gate) and g.sim.cells[gate]=="wall","southern gate unavailable to ground crew"):return
			radar_focus(gate);cell(gate,KEY_1)
			clock_until("ground crew opens far shore route",func():return g.sim.cells[gate] in ["floor","rubble"],45.)
			if not check(g.sim.cells[gate] in ["floor","rubble"],"far shore was not opened"):return
		print("WATER_LANDING_SURVEY ",bank," known=",g.sim.revealed.has(bank)," tile=",g.sim.cells.get(bank))
		if not check(g.sim.revealed.has(bank) and g.sim.cells[bank]=="floor" and issue_move(index,bank),"cannot issue actual dry water landing"):return
		clock_until("aircraft lands beyond water",func():return g.sim.workers[index].state=="idle" and g.sim.workers[index].cell==bank,20.)
		if not check(g.sim.workers[index].cell==bank,"failed water landing"):return
		for i in 30:g._process(1./30.)
		if not check(g.world.fleets[index].position.y<.2,"aircraft did not descend"):return
		print("EMPTY_TUNNEL_WATER_COLD_LANDING_OK")
	elif "return" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0];var stock:int=g.sim.crystals
		if not check(select_empty(bay) and g.hud._return_action.visible and not g.hud._return_action.disabled,"empty aircraft refund unavailable"):return
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles.has(bay) and g.sim.crystals==stock and g.sim.piles[bay].return_crystal==3,"no actual three-crystal return pile"):return
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		if not g.sim.auto_collect:input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		clock_until("three actual returned crystals delivered",func():return g.sim.crystals==stock+3,45.)
		if not check(g.sim.crystals==stock+3,"refund not delivered"):return
		print("EMPTY_TUNNEL_RETURN_OK")
	g.queue_free();await process_frame;await process_frame;quit()
