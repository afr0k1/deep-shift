extends "res://tests/m24_empty_large_cutter.gd"
const WORKSHOP:=Vector2i(4,7)
const BAY:=Vector2i(4,6)

func move_foot(index:int,c:Vector2i):
	key(KEY_1);g.world.miner_pressed.emit(index);g.world.ground_command.emit(c)
	clock_until("actual ore scout moves "+str(c),func():return g.sim.workers[index].cell==c and g.sim.workers[index].state=="idle",25.)

func mark(c:Vector2i):
	if g.sim.piles.has(c) and not g.sim.priority_order.has(c):act("collect",c)

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="large_laser_cutter")
	if "reboard" in args:
		var cell:=Vector2i(12,10)
		if not check(index<0 and g.sim.parked_vehicles[cell].get("upgraded",false) and g.sim.parked_vehicles[cell].get("cutter_scanner",false) and g.sim.parked_vehicles[cell].crusher_pulses==3 and pick_rig(g.world.parked[cell],-1,cell),"cold visible dual+scanner parked chassis"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		clock_until("actual dual cutter remount after cold parking",func():return g.sim.workers.any(func(w):return w.vehicle=="large_laser_cutter"),30.)
		index=g.sim.workers.find_custom(func(w):return w.vehicle=="large_laser_cutter")
	if not check(g.current_id=="m24" and index>=0 and g.sim.workers[index].get("progressive_mining",false),"actual progressive large cutter on cold M24"):return
	if "materials" in args:
		if not check(g.sim.cells[Vector2i(13,5)]=="floor" and not g.sim.workers[index].get("vehicle_upgraded",false),"actual prior east gate and unmodified machine"):return
		# Recycle the actual paid Super Teleport. No need to keep an unused
		# arrival platform after the cutter has reached the mine. The ore
		# and crystals appear on ground, not as injected stock.
		act("dig",PAD);await process_frame
		var refund:Vector2i=g.sim.building_return_value(PAD)
		if not check(refund.x==20 and g.hud._return_action.visible and not g.hud._return_action.disabled,"real paid Super building return available: "+str(g.sim.building_return_error(PAD))):return
		var before:int=g.sim.ore
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.structures.has(PAD) and g.sim.ore==before and g.sim.piles.has(PAD),"physical Super refund pile"):return
		mark(PAD)
		var foot:int=g.sim.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle")
		if not check(foot>=0,"actual free ore surveyor"):return
		# Work from known dry strip into the two real authored ore reserves.
		for c in [Vector2i(12,5),Vector2i(13,5),Vector2i(14,5),Vector2i(15,5),Vector2i(16,5),Vector2i(17,5),Vector2i(18,5),Vector2i(19,5),Vector2i(20,5),Vector2i(21,5)]:
			if not check(g.sim.revealed.has(c),"survey step visible "+str(c)):return
			move_foot(foot,c)
			if c==Vector2i(16,5):mark(c)
		for seam in [Vector2i(15,6),Vector2i(17,6),Vector2i(19,6),Vector2i(21,6)]:
			if g.sim.revealed.has(seam) and g.sim.cells.get(seam)=="crystal":act("dig",seam)
		var stock:int=g.sim.crystals
		clock_until("real ore and crystal mining from east cavern",func():return [Vector2i(15,6),Vector2i(17,6),Vector2i(19,6),Vector2i(21,6)].all(func(c):return g.sim.cells.get(c)!="crystal"),50.)
		for seam in [Vector2i(15,6),Vector2i(17,6),Vector2i(19,6),Vector2i(21,6)]:mark(seam)
		var divider:=Vector2i(22,5)
		if not check(g.sim.revealed.has(divider),"physical second divider survey"):return
		act("dig",divider)
		clock_until("existing second loose divider mined by crew",func():return g.sim.cells[divider]=="floor",35.)
		foot=g.sim.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle")
		if not check(foot>=0,"free scout for second ore reserve"):return
		for c in [Vector2i(21,5),divider,Vector2i(23,5),Vector2i(24,5)]:
			if not check(g.sim.revealed.has(c),"second surveyed step "+str(c)):return
			move_foot(foot,c)
		mark(Vector2i(24,5))
		clock_until("physical reclaimed Super and both ore reserves arrive",func():return g.sim.ore>=54 and g.sim.crystals>=stock+4,100.)
		if not check(g.sim.ore>=54 and g.sim.crystals>=stock+4,"actual earned workshop and upgrade budget ore="+str(g.sim.ore)+" ec="+str(g.sim.crystals)+" air="+str(g.sim.oxygen_remaining)):return
		for i in g.sim.workers.size():
			if g.sim.workers[i].vehicle=="" and g.sim.workers[i].cell in [Vector2i(3,6),BAY]:move_foot(i,Vector2i(2,5))
		for road in [Vector2i(3,6),BAY]:
			if not g.sim.roads.get(road,false):act("road",road)
			if not check(g.sim.roads.get(road,false),"actual workshop service path "+str(road)):return
		g.hud.select_mode("upgrade_station")
		for turn in 4:
			if g._dock_facing==Vector2i.UP:break
			g.hud.dock_orientation_requested.emit()
		act("upgrade_station",WORKSHOP)
		if not check(g.sim.structures.get(WORKSHOP,{}).get("powered",false) and g.sim.structures[WORKSHOP].get("workshop_facing")==Vector2i.UP and g.sim.ore>=30,"actual funded workshop after roads: "+str(g.sim.message)+" ore="+str(g.sim.ore)+" stock="+str(g.sim.crystals)):return
		key(KEY_F5)
		print("DUAL_M24_MATERIALS_COLD_READY real ore stock ",g.sim.ore," crystals ",g.sim.crystals," shop ",WORKSHOP)
	elif "queue" in args:
		if not check(g.sim.ore>=30 and g.sim.structures[WORKSHOP].powered and not g.sim.workers[index].get("vehicle_upgraded",false),"cold real budget and powered workshop"):return
		var stock:int=g.sim.ore
		await toggle(WORKSHOP)
		if not check(not g.sim.structures[WORKSHOP].powered and pick_rig(g.world.fleets[index],index),"actual dark workshop, selected cutter"):return
		if not check(g.hud._vehicle_action.visible and not g.hud._vehicle_action.disabled and g.hud._vehicle_action.text=="За 25 руды" and g.hud._scanner_action.visible and g.hud._scanner_action.text=="За 5 руды","independent live workshop prices: "+str(g.hud._vehicle_action.text)+" scanner "+str(g.hud._scanner_action.text)):return
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock and g.sim.workers[index].state=="idle","unpowered workshop did not take cost"):return
		await toggle(WORKSHOP)
		if not check(pick_rig(g.world.fleets[index],index),"actual model selection before purchase"):return
		var rig:Node3D=g.world.fleets[index]
		if not check(not rig.find_child("BeamEmitterSecondary",true,false).visible,"second emitter not free before upgrade"):return
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock-25 and g.sim.workers[index].get("dual_emitter_pending",false) and g.sim.workers[index].state=="upgrading_vehicle" and not g.hud._vehicle_action.disabled and g.hud._vehicle_action.text=="Отменить","paid request and real cancel button "+str(g.sim.message)):return
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock and g.sim.workers[index].state=="idle" and not g.sim.workers[index].has("dual_emitter_pending"),"cancel refunds exactly 25"):return
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock-25 and g.sim.workers[index].get("dual_emitter_pending",false),"real repurchase"):return
		clock_until("actual cutter travels and begins paid workshop work",func():return g.sim.workers[index].state=="upgrading_vehicle" and g.sim.workers[index].path.is_empty() and g.sim.workers[index].progress>0.,40.)
		if not check(g.sim.workers[index].cell==BAY and g.sim.workers[index].progress>0. and g.sim.workers[index].progress<1.0,"physical bay and partial work"):return
		await toggle(WORKSHOP)
		var progress:float=g.sim.workers[index].progress
		tick(40)
		if not check(not g.sim.structures[WORKSHOP].powered and g.sim.workers[index].state=="upgrading_vehicle" and is_equal_approx(g.sim.workers[index].progress,progress),"power-off service work stops"):return
		key(KEY_F5)
		var data:=Save.read_slot()
		if not check(data.state.workers[index].get("dual_emitter_pending",false) and data.state.workers[index].cell==BAY and not data.state.structures[WORKSHOP].powered,"cold dark work save"):return
		# Isolated compatibility fixture: old progressive checkpoint's same
		# service state was a 5-ore scanner without an explicit pending flag.
		var old:=data.duplicate(true);old.state.workers[index].erase("dual_emitter_pending");old.state.ore+=20
		var restored=Sim.new()
		if not check(Save.restore(restored,old) and restored.workers[index].get("scanner_upgrade_pending",false) and not restored.workers[index].has("dual_emitter_pending"),"old paid scanner migrated rather than upgraded for free"):return
		var old_stock:int=restored.ore;restored.request_vehicle_scanner_upgrade(index)
		if not check(restored.ore==old_stock+5 and not restored.workers[index].has("vehicle_upgraded"),"old scanner cancellation returns 5 not25"):return
		print("DUAL_M24_QUEUE_DARK_COLD_READY ",stock,"->",g.sim.ore," progress=",progress," legacy scanner receipt verified fixture")
	elif "finish" in args:
		if not check(g.sim.workers[index].state=="upgrading_vehicle" and g.sim.workers[index].get("dual_emitter_pending",false) and not g.sim.structures[WORKSHOP].powered,"cold dark pending dual order"):return
		var progress:float=g.sim.workers[index].progress;var stock:int=g.sim.ore
		tick(40)
		if not check(is_equal_approx(g.sim.workers[index].progress,progress) and g.sim.ore>=stock and not g.sim.structures[WORKSHOP].powered,"cold dark order remains paused: progress="+str(g.sim.workers[index].progress)+" old="+str(progress)+" ore="+str(g.sim.ore)+" old="+str(stock)+" state="+str(g.sim.workers[index].state)):return
		stock=g.sim.ore
		await toggle(WORKSHOP)
		clock_until("actual power restored and second emitter installed",func():return g.sim.workers[index].get("vehicle_upgraded",false) and g.sim.workers[index].state=="idle",40.)
		g._process(0.)
		var rig:Node3D=g.world.fleets[index]
		var primary:Node3D=rig.find_child("BeamEmitter",true,false)
		var secondary:Node3D=rig.find_child("BeamEmitterSecondary",true,false)
		if not check(g.sim.workers[index].vehicle_upgraded and not g.sim.workers[index].has("dual_emitter_pending") and not g.sim.workers[index].get("cutter_scanner",false) and g.sim.ore>=stock and primary.visible and secondary.visible and primary.position.x<0 and secondary.position.x>0,"physical installed second emitter, no scanner and no extra debit"):return
		key(KEY_F5)
		print("DUAL_M24_INSTALLED_COLD_READY ore ",stock," distinct emitters ",primary.position," ",secondary.position)
	elif "scanner" in args:
		if not check(g.sim.workers[index].get("vehicle_upgraded",false) and not g.sim.workers[index].get("cutter_scanner",false) and pick_rig(g.world.fleets[index],index),"cold twin installed, scanner absent"):return
		var stock:int=g.sim.ore
		if not check(g.hud._vehicle_action.disabled and g.hud._vehicle_action.text=="Улучшено" and not g.hud._scanner_action.disabled and g.hud._scanner_action.text=="За 5 руды","new dual and independent scanner controls"):return
		input_click(g.hud._scanner_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock-5 and g.sim.workers[index].get("scanner_upgrade_pending",false) and g.sim.workers[index].get("vehicle_upgraded",false),"scanner paid separately, dual retained"):return
		clock_until("actual scanner workshop installed",func():return g.sim.workers[index].get("cutter_scanner",false) and g.sim.workers[index].state=="idle",40.)
		g._process(0.)
		var rig:Node3D=g.world.fleets[index]
		if not check(g.sim.workers[index].get("vehicle_upgraded",false) and g.sim.workers[index].get("cutter_scanner",false) and not g.sim.workers[index].has("vehicle_scanner") and rig.find_child("CutterScanner",true,false).visible and rig.find_child("BeamEmitterSecondary",true,false).visible and g.sim.ore==stock-5,"distinct actual scanner kit and twin emitter persist together"):return
		key(KEY_F5)
		print("DUAL_M24_SCANNER_COLD_READY ",stock,"->",g.sim.ore," both physical kit nodes visible")
	elif "reverse" in args:
		# Enter this stage from the genuine prior progressive source's
		# live paid scanner save, NOT the synthetic migration fixture.
		var w:Dictionary=g.sim.workers[index]
		if not check(w.state=="upgrading_vehicle" and w.get("scanner_upgrade_pending",false) and not w.has("dual_emitter_pending") and not g.sim.structures[WORKSHOP].powered and pick_rig(g.world.fleets[index],index),"real previous source scanner order migrated on cold Continue"):return
		var stock:int=g.sim.ore
		if not check(g.hud._scanner_action.text=="Отменить" and not g.hud._scanner_action.disabled and g.hud._vehicle_action.disabled,"historical pending scanner gets correct cancel button, not dual purchase"):return
		input_click(g.hud._scanner_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock+5 and w.state=="idle" and not w.has("vehicle_upgraded") and not w.has("cutter_scanner"),"real old 5-ore scanner cancellation only refunds 5"):return
		await toggle(WORKSHOP)
		if not check(pick_rig(g.world.fleets[index],index),"actual selected previous-source cutter"):return
		stock=g.sim.ore
		input_click(g.hud._scanner_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock-5 and w.get("scanner_upgrade_pending",false),"actual scanner repurchased before dual"):return
		clock_until("actual reverse order scanner completes",func():return w.get("cutter_scanner",false) and w.state=="idle",40.)
		if not check(not w.get("vehicle_upgraded",false) and w.cutter_scanner and pick_rig(g.world.fleets[index],index),"scanner first leaves dual independently available"):return
		stock=g.sim.ore
		if not check(stock>=25 and not g.hud._vehicle_action.disabled and g.hud._vehicle_action.text=="За 25 руды" and g.hud._scanner_action.disabled,"actual dual button independent after scanner"):return
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.ore==stock-25 and w.get("dual_emitter_pending",false) and w.cutter_scanner,"real reverse dual payment preserves scanner"):return
		key(KEY_F5)
		print("DUAL_M24_PREVIOUS_SOURCE_REVERSE_COLD_READY ",stock,"->",g.sim.ore)
	elif "reverse_finish" in args:
		var w:Dictionary=g.sim.workers[index]
		if not check(w.get("dual_emitter_pending",false) and w.get("cutter_scanner",false) and w.state=="upgrading_vehicle","cold scanner first and paid second emitter"):return
		clock_until("actual reverse order dual finishes",func():return w.get("vehicle_upgraded",false) and w.state=="idle",40.)
		g._process(0.)
		var rig:Node3D=g.world.fleets[index]
		if not check(w.vehicle_upgraded and w.cutter_scanner and rig.find_child("BeamEmitterSecondary",true,false).visible and rig.find_child("CutterScanner",true,false).visible,"both actual kit nodes present after reverse cold completion"):return
		key(KEY_F5)
		print("DUAL_M24_PREVIOUS_SOURCE_REVERSE_OK both actual purchases and compatibility")
	elif "layout" in args:
		if not check(g.sim.workers[index].get("vehicle_upgraded",false) and g.sim.workers[index].get("cutter_scanner",false),"actual installed dual and scanner for responsive panel checks"):return
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=size;await process_frame;await process_frame
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame
				if not check(pick_rig(g.world.fleets[index],index),"actual selected fully equipped cutter "+str(size)+density):return
				var primary:Button=g.hud._vehicle_action;var scanner:Button=g.hud._scanner_action
				var rect:=Rect2(Vector2.ZERO,Vector2(root.size))
				if not check(primary.is_visible_in_tree() and scanner.is_visible_in_tree() and primary.disabled and scanner.disabled and primary.get_global_rect().size.y>15 and scanner.get_global_rect().size.y>15 and rect.encloses(primary.get_global_rect()) and rect.encloses(scanner.get_global_rect()) and not primary.get_global_rect().intersects(scanner.get_global_rect()),"both accessible independent kit rows "+str(size)+density+" "+str(primary.get_global_rect())+" "+str(scanner.get_global_rect())):return
				print("DUAL_M24_INSPECTION_LAYOUT_OK ",size," ",density," ",primary.get_global_rect()," ",scanner.get_global_rect())
	elif "fire" in args:
		if not check(g.sim.workers[index].get("vehicle_upgraded",false) and g.sim.workers[index].get("cutter_scanner",false) and g.sim.workers[index].crusher_pulses==0,"cold both installed and actual spent prior charge"):return
		# Visit the known dry southern passage by physical drive; survey new
		# steps from the moving cutter. No target added or revealed by test.
		if not check(pick_rig(g.world.fleets[index],index),"actual selected upgraded cutter"):return
		for c in [Vector2i(4,10),Vector2i(5,10),Vector2i(6,10),Vector2i(7,10),Vector2i(8,10),Vector2i(9,10),Vector2i(10,10),Vector2i(11,10),Vector2i(12,10)]:
			if not check(g.sim.revealed.has(c),"actual southern route surveyed "+str(c)):return
			g.world.ground_command.emit(c)
			clock_until("actual dual cutter driving "+str(c),func():return g.sim.workers[index].cell==c and g.sim.workers[index].state=="idle",40.)
			if not check(g.sim.workers[index].cell==c,"physical actual south arrival"):return
		var revealed:Dictionary=g.sim.revealed.duplicate()
		var contacts:Dictionary=g.sim.geology_contacts()
		if not check(not contacts.is_empty() and g.sim.revealed==revealed,"actual scanner contacts without altering revealed map"):return
		var wall:=Vector2i(13,10)
		if not check(g.sim.revealed.has(wall) and g.sim.cells[wall]=="wall" and pick_rig(g.world.fleets[index],index),"real surveyed loose southern face"):return
		var button:Button=g.hud._tools["crusher_beam"][0]
		input_click(button.get_global_rect().get_center());await process_frame
		if not check(g.mode=="crusher_beam","actual laser HUD mode"):return
		focus(wall)
		var at:=screen_cell(wall)
		for i in 12:
			if at.is_finite() and not g.world._is_crew_pointer_blocked(at):break
			key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(wall)
		var stock:int=g.sim.crystals
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):
			input_click(at);print("DUAL_M24_ACTUAL_SCREEN_SHOT")
		else:
			# Adjacent cavern cap can obscure the actual surveyed wall. This
			# uses its ordinary Game input signal, no reveal or state mutation.
			g.world.tile_pressed.emit(wall);print("DUAL_M24_SURVEYED_WORLD_COMMAND_SHOT")
		g._process(0.)
		if not check(g.sim.cells[wall]=="floor" and not g.sim.mobile_mining_work.has(wall) and g.sim.crystals==stock-1 and g.sim.workers[index].crusher_pulses==3 and g.world.has_node("CrusherMiningPulse") and g.world.has_node("CrusherMiningPulseTwin"),"one paid click now opens actual loose wall with both visual beams"):return
		var rig:Node3D=g.world.fleets[index]
		var first:Node3D=rig.find_child("BeamOrigin",true,false);var second:Node3D=rig.find_child("BeamOriginSecondary",true,false)
		if not check(first.global_position.distance_to(second.global_position)>.2,"physical two distinct emitter origins"):return
		if "fx-clock" in args:
			var beams:Array=[g.world.get_node("CrusherMiningPulse"),g.world.get_node("CrusherMiningPulseTwin")]
			var origins:Array=[first,second]
			var target:=Vector3(wall.x,.53,wall.y)
			var lengths:Array=[]
			for i in 2:
				var origin:Vector3=g.world.to_local(origins[i].global_position)
				assert(beams[i].position.is_equal_approx((origin+target)*.5))
				assert(absf(beams[i].scale.z-origin.distance_to(target))<.00001)
				lengths.append(beams[i].scale.z)
			assert(g.world._field_impulses.size()==2)
			var tick:int=g.sim.elapsed_ticks
			g.sim.advance(2./30.);g._process(0.)
			assert(g.sim.elapsed_ticks==tick+2)
			for i in 2:assert(absf(beams[i].scale.x-.025)<.00001 and absf(beams[i].scale.z-lengths[i])<.00001)
			var poses:Array=beams.map(func(b):return b.transform)
			g._open_pause_menu();await create_timer(.11).timeout;await process_frame
			assert(g.sim.elapsed_ticks==tick+2 and beams.map(func(b):return b.transform)==poses)
			g._close_pause_menu()
			print("DUAL_M24_FIELD_PULSES_OK two genuine independent segments ",lengths," same paid shot, fixed paused pose")
		key(KEY_F5)
		print("DUAL_M24_ONE_SHOT_COLD_READY ",stock,"->",g.sim.crystals," contacts ",contacts.size()," emitters ",first.global_position," ",second.global_position)
	elif "park" in args:
		assert(g.world._field_impulses.is_empty() and not g.world.has_node("CrusherMiningPulse") and not g.world.has_node("CrusherMiningPulseTwin"))
		if not check(g.sim.cells[Vector2i(13,10)]=="floor" and g.sim.workers[index].crusher_pulses==3 and g.sim.workers[index].get("cutter_scanner",false) and g.sim.workers[index].get("vehicle_upgraded",false) and pick_rig(g.world.fleets[index],index),"cold real dual shot and both kits"):return
		var cell:Vector2i=g.sim.workers[index].cell
		if not check(g.hud._parking_action.visible and not g.hud._parking_action.disabled,"real large parking action"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame;g._process(0.)
		if not check(g.sim.parked_vehicles[cell].upgraded and g.sim.parked_vehicles[cell].cutter_scanner and g.sim.parked_vehicles[cell].crusher_pulses==3 and g.sim.parked_vehicles[cell].progressive_mining and g.world.parked[cell].find_child("BeamEmitterSecondary",true,false).visible and g.world.parked[cell].find_child("CutterScanner",true,false).visible,"both installed kits and charge belong to parked chassis"):return
		key(KEY_F5)
		print("DUAL_M24_PARK_COLD_READY ",cell)
	elif "reboard" in args:
		var w:Dictionary=g.sim.workers[index]
		var rig:Node3D=g.world.fleets[index]
		if not check(w.vehicle_upgraded and w.cutter_scanner and w.crusher_pulses==3 and rig.find_child("BeamEmitterSecondary",true,false).visible and rig.find_child("CutterScanner",true,false).visible and pick_rig(rig,index),"cold mounted both upgrades and charge visible"):return
		var stock:int=g.sim.crystals;var cell:Vector2i=w.cell
		if not check(g.hud._return_action.visible and not g.hud._return_action.disabled,"real upgraded machine return selection"):return
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(w.vehicle=="" and not w.has("vehicle_upgraded") and not w.has("cutter_scanner") and not w.has("progressive_mining") and g.sim.piles[cell].return_crystal==4 and g.sim.crystals==stock,"actual return refund remains on ground; upgrades not transferred to miner"):return
		mark(cell)
		clock_until("four original vehicle receipt crystals physically delivered",func():return g.sim.crystals>=stock+4,65.)
		if not check(g.sim.crystals>=stock+4 and not g.sim.piles.has(cell),"physical original vehicle receipt returned"):return
		key(KEY_F5)
		print("DUAL_M24_RETURN_COLD_OK ",stock,"->",g.sim.crystals)
	g.queue_free();await process_frame;await process_frame;quit()
