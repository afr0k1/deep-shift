extends SceneTree
# Drive the stock truck lesson, save two real pieces in transit and deliver once.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
var g
var pickups:Array=[]
var old_hand:Array=[]
var deliveries:Array=[]
var dump_cues:Array=[]
var truck := -1
var high_count := 0
var graphical := false
func _initialize()->void: call_deferred("_test")
func act(mode:String,c:Vector2i)->void:
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func ticks(n:int)->void:
	for i in n:
		g.sim.advance(.05)
		if i%6==0:g._update_fog()
func _test()->void:
	root.size=Vector2i(1050,650)
	graphical=DisplayServer.get_name()!="headless"
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("t04")
	g._apply_graphics({"music_volume":0,"sound_volume":75})
	for row in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:act(row[0],row[1])
	act("dig",Vector2i(2,1));g.hud._transport_action.pressed.emit();ticks(130)
	act("vehicle_truck",Vector2i(1,1));ticks(140)
	truck=g.sim.workers.find_custom(func(w): return w.vehicle=="small_truck")
	assert(truck>=0 and not g.sim.workers[truck].get("vehicle_upgraded",false))
	g.sim.resource_handled.connect(func(cue,cell):
		if cue.begins_with("truck_load_"):pickups.append([cue.trim_prefix("truck_load_"),cell,g.sim.workers[truck].cargo_units.duplicate()])
		if cue.begins_with("pickup_"):old_hand.append(cue))
	g.sim.truck_unloaded.connect(func(actor,items,_clock):deliveries.append([actor,items.duplicate()]))
	g.sim.mechanism_audio_event.connect(func(cue,cell):if cue=="truck_dump":dump_cues.append(cell))
	g.hud.priority_requested.emit("prioritize_haul")
	for cell in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:act("dig",cell)
	ticks(210)
	g.world.render(g.sim)
	g.world.focus_cell(Vector2i(9,3),6.1,PI*.24)
	if graphical:await physics_frame
	var baseline:int=g.sim.truck_delivered
	g.hud.priority_requested.emit("toggle_auto_collect")
	var saved:=false
	for i in 1150:
		ticks(1)
		var worker:Dictionary=g.sim.workers[truck]
		var units:Array=worker.cargo_units
		if not deliveries.is_empty():break
		if units.size()>high_count:
			assert(units.size()==high_count+1)
			high_count=units.size()
			assert(pickups.size()==high_count and pickups[-1][0]==units[-1] and pickups[-1][2]==units)
			g.world.render(g.sim,.05)
			_check_visible_units(units)
			print("STOCK_LOAD ",units)
			if graphical:await _audio_probe(pickups[-1][0],high_count)
		if high_count>=2 and not saved:
			saved=true
			var loaded:=units.duplicate()
			if "field-budget" in OS.get_cmdline_user_args():
				g.hud.save_requested.emit()
				var slot:Dictionary=preload("res://game/mission_save.gd").read_slot()
				assert(loaded.size()==2 and slot.state.workers[truck].cargo_units==loaded and g.sim.truck_delivered==baseline)
				g.hud.select_mode("dig");g.world.vehicle_pressed.emit(truck);g._process(0.)
				assert(g._selected_vehicle==truck)
				print("T04_FIELD_TRUCK_BUDGET_OK two physical units ",loaded," truck=",truck," cell=",worker.cell," path=",worker.path," next=",worker.pile_cell," prior inspector: ",g.hud._vehicle_action.text);quit();return
			g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
			assert(g.sim.workers[truck].cargo_units==loaded and pickups.size()==high_count and deliveries.is_empty())
			assert(g.sim.truck_delivered==baseline)
			g.world.render(g.sim,.05)
			_check_visible_units(loaded)
			g.world.focus_cell(Vector2i(9,3),6.1,PI*.24)
		g.world.render(g.sim,.05)
	assert(high_count>=2 and high_count<=3 and saved and old_hand.is_empty())
	assert(deliveries.size()==1 and deliveries[0][0]==truck and deliveries[0][1].size()==high_count)
	assert(dump_cues==[g.sim.base] and g.sim.truck_delivered==baseline+high_count)
	assert(g.sim.workers[truck].cargo_units.is_empty())
	# Stop asking for another haul so the complete native emptying motion is observable.
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	var tip:Node3D=g.world.fleets[truck].find_child("TipBed",true,false)
	var rig:Node3D=g.world.fleets[truck]
	var retained:=false;var released:=false
	for _i in 100:
		g.world.render(g.sim,.05)
		if rig.has_meta("dump_units") and tip.rotation.x<-.40:
			retained=true
			_check_visible_units(deliveries[0][1])
		if retained and not rig.has_meta("dump_units"):
			released=true
			_check_visible_units([])
		if released and not rig.has_meta("dump_start") and absf(tip.rotation.x)<.001:break
		ticks(1)
	assert(retained and released and absf(tip.rotation.x)<.001 and g.sim.truck_delivered==baseline+high_count)
	print("STOCK_TRUCK_FREIGHT_OK real T04 counts up to ",high_count,", commit-only contacts ",pickups,", receipt ",deliveries)
	quit()
func _check_visible_units(units:Array)->void:
	var rig:Node3D=g.world.fleets[truck]
	var bed:Node3D=rig.find_child("TipBed",true,false)
	var group:=bed.get_node("ExtendedLoad") as Node3D
	assert(group.get_child_count()==3)
	for a in group.get_child_count():
		for b in range(a+1,group.get_child_count()):
			assert(group.get_child(a).position.distance_to(group.get_child(b).position)>.15,"physical slots cannot overlap at the same origin")
	assert(not rig.find_child("OreLoad",true,false).visible and not rig.find_child("CrystalLoad",true,false).visible)
	for i in 3:
		var slot:Node3D=group.get_child(i)
		assert(slot.visible==(i<units.size()))
		if i<units.size():
			assert(slot.get_child(0).visible==(units[i]=="ore") and slot.get_child(1).visible==(units[i]=="crystal"))

func _audio_probe(kind:String,at_count:int)->void:
	var cue:String="truck_load_"+kind
	var clip:AudioStreamWAV=g._sound_bank.get_stream(cue)
	var voices:Array=g._resource_voices.filter(func(v):return v.playing and v.stream==clip)
	assert(clip!=null and not voices.is_empty())
	var b:=AudioServer.bus_count;AudioServer.add_bus();AudioServer.set_bus_name(b,"ActualTruckLoad"+str(at_count))
	var cap:=AudioEffectCapture.new();cap.buffer_length=1.5;AudioServer.add_bus_effect(b,cap)
	var bus:String=voices[-1].bus
	voices[-1].bus=AudioServer.get_bus_name(b)
	var peak:=0.;var audible:=0;var frames:=0
	var until:=Time.get_ticks_msec()+520
	while Time.get_ticks_msec()<until:
		await physics_frame
		var n:=cap.get_frames_available()
		if n<=0:continue
		for p in cap.get_buffer(n):
			var amp:=maxf(absf(p.x),absf(p.y));peak=maxf(peak,amp);frames+=1
			if amp>.00005:audible+=1
	voices[-1].bus=bus
	AudioServer.remove_bus(b)
	assert(peak>.0005 and peak<.5 and audible>100 and cap.get_discarded_frames()==0)
	print("TRUCK_LOAD_MIX ",cue," peak=",peak," audible=",audible," total=",frames)
