extends "res://tests/m19_shore_crew_return_frontend_test.gd"
const BERTH:=Vector2i(10,8)
const LAND:=Vector2i(8,8)
func pick_boat(i:int):
	key(KEY_F1);key(KEY_1)
	var w:Dictionary=g.sim.workers[i];var hit:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(w.cell,8.,yaw);g.world.render(g.sim,0.);var rig:Node3D=g.world.fleets.get(i)
		assert(rig!=null)
		for y in [.34,.52,.7,1.,.1]:
			for x in [0.,.22,-.22,.42,-.42]:
				for z in [0.,.22,-.22,.42,-.42]:
					var p:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3(x,y,z));var pt:Vector2i=g.world._pick(p)
					if not g.world._is_crew_pointer_blocked(p) and g.world._pick_vehicle(p,g.world._pick_distance_sq,pt)==i:
						input_click(p)
						if g._selected_vehicle==i:hit=true;break
				if hit:break
			if hit:break
		if hit:break
	assert(hit,str([i,w.cell,g._selected_vehicle]));g._process(0.)
func drive_boat(i:int,p:Vector2i):
	pick_boat(i)
	var clicked:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		clicked=true;break
	assert(clicked);await process_frame
	var w:Dictionary=g.sim.workers[i];assert(w.state=="rider_manual_move",str([w.state,g.sim.message]))
	clock_until("sail actual occupied rider to home berth",func():return w.state=="idle" and w.cell==p,35.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m19" and s.structures[SOUTH].powered and s.structures[FIELD].powered)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Оплаченные доки тоже")==("old" not in a));key(KEY_F4)
	if "old" in a:
		assert(s.active_worker_count()==7 and s.building_return_value(DOCK)==Vector2i.ZERO and s.building_return_value(SOUTH)==Vector2i(2,1))
		await look(DOCK);assert(not g.hud._return_action.is_visible_in_tree() and s.workers[founder_id()].rapid_berth==WATER);key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("shore_dock_return"));print("M19_HISTORIC_PAID_BOAT_NO_DOCK_RECEIPT");quit();return
	if "win" in a:
		assert(s.water_rescued==1 and s.active_worker_count()==8 and s.resource_priority.shore_port_crew==[6] and s.crystals==0 and s.building_return_value(DOCK)==Vector2i(8,1))
		for target in [GATE,EAST_GATE]:
			tile(target);clock_until("dry crossing after real landing at rebuilt dock",func():return s.cells[target] in ["floor","rubble"],90.)
		await collect(35)
		assert(s.finished and not s.failed and s.crystals==35 and g.hud._victory.visible and s.water_rescued==1 and s.active_worker_count()==8)
		print("M19_REBUILT_QUAY_35 one true boat rescue, one ship recruit and six starters, mining=",s.delivered_crystals," t=",s.elapsed_ticks);quit();return
	assert(s.resource_priority.get("shore_dock_return")==true and s.rescued==0 and s.active_worker_count()==7 and s.cells[GATE]=="wall")
	if "moored" in a:
		var i:=founder_id();var w:Dictionary=s.workers[i];assert(s.crystals==0 and s.ore==5 and s.building_return_value(DOCK)==Vector2i(8,1) and w.rapid_berth==WATER)
		await auto(false);await look(DOCK);var b:Button=g.hud._return_action
		assert(b.is_visible_in_tree() and b.disabled and b.tooltip_text.contains("катер"),str([b.visible,b.disabled,b.tooltip_text,s.building_return_error(DOCK)]))
		input_click(b.get_global_rect().get_center());await process_frame
		assert(not g._evacuation_dialog.visible and s.structures[DOCK].powered)
		assert(select_who(i));await click_action(g.hud._rapid_mode_button);assert(w.vehicle=="rapid_rider" and w.cell==WATER and s.rapid_rider_manual(i))
		var paid:int=s.vehicle_return_value(i);assert(paid>0 and not s.can_return_vehicle(i));await drive_boat(i,BERTH)
		await look(DOCK);assert(b.disabled and b.tooltip_text.contains("катер"));pick_boat(i);assert(b.is_visible_in_tree() and not b.disabled,str([w.cell,w.state,s._water_return_site(w)]));await click_action(b)
		assert(w.vehicle=="" and not w.has("rapid_berth") and s.piles[LAND]=={"ore":0,"crystal":paid,"return_crystal":paid} and s.ore==5 and s.crystals==0 and s.water_rescued==0)
		clock_until("landed sailor physically clears the structure footprint",func():return w.state=="idle" and w.cell==LAND,15.)
		await look(DOCK);assert(b.is_visible_in_tree() and not b.disabled,str([b.disabled,s.building_return_error(DOCK)]))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.structures[DOCK].building_paid==Vector2i(8,1))
		for error in ["amount","missing","wrongkind"]:
			var edit:=slot.duplicate(true)
			match error:
				"amount":edit.state.structures[DOCK].building_paid=Vector2i(8,2)
				"missing":edit.state.resource_priority.erase("shore_dock_return")
				"wrongkind":edit.state.structures[OLD_PAD].building_paid=Vector2i(2,1)
			assert(Save._prepare(edit).is_empty(),error)
		print("M19_DOCK_UNLOCKED_AFTER_RETURN_F5 hull paid=",paid," at=",LAND," dock still present, t=",s.elapsed_ticks);quit();return
	if "dock" in a:
		assert(s.crystals==0 and not s.auto_collect and s.piles[LAND].return_crystal>0 and not s.piles.has(DOCK))
		await look(DOCK);var b:Button=g.hud._return_action;var amount:int=s.piles[LAND].return_crystal;var before:=[s.crystals,s.ore,s.elapsed_ticks,s.oxygen_remaining,s.delivered_crystals]
		await click_action(b);assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("8 руды") and not g._evacuation_dialog.dialog_text.contains("снабжает воздухом"))
		await answer(g._evacuation_dialog.get_cancel_button());assert(s.structures[DOCK].powered and not s.piles.has(DOCK))
		await click_action(b);await answer(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(DOCK) and s._dock_berth_owner(BERTH)==s.NONE and s.piles[DOCK]=={"ore":8,"crystal":1,"return_crystal":1} and s.piles[LAND].return_crystal==amount)
		assert(before==[s.crystals,s.ore,s.elapsed_ticks,s.oxygen_remaining,s.delivered_crystals]);key(KEY_F5);assert(Save.read_slot().state.piles==s.piles)
		print("M19_SEPARATE_BOAT_DOCK_REFUNDS_F5 boat=",amount," dock=8+1, 0 bank, shore alive, t=",s.elapsed_ticks);quit();return
	assert("replace" in a)
	var amount:int=s.piles[LAND].return_crystal;var mined:int=s.delivered_crystals;var seen:Array=[]
	s.resource_handled.connect(func(c,p):if c in ["deposit_crystal","store_crystal_seat"]:seen.append(p))
	await auto(true);clock_until("all loose dock timber and chassis crystals reach actual stores",func():return s.crystals==amount+1 and s.ore==13 and not s.piles.has(DOCK) and not s.piles.has(LAND),95.)
	assert(s.delivered_crystals==mined and seen.size()==amount+1 and s.water_rescued==0)
	tile(DOCK,KEY_B);assert(s.construction_sites[DOCK].total==9 and s.crystals==amount and s.ore==5)
	clock_until("real nine-item replacement quay operational",func():return s.structures.get(DOCK,{}).get("powered",false),95.)
	assert(s.building_return_value(DOCK)==Vector2i(8,1) and s._dock_berth_owner(BERTH)==DOCK)
	clock_until("builders have physically stepped out of the rebuilt dock",func():return s.workers.any(func(w):return w.cell.x<10 and w.state=="idle" and w.vehicle=="" and s._route(w.cell,DOCK,false,false,false,true)!=null),25.)
	tile(DOCK,KEY_V);clock_until("replacement rider and sailor actually launched from rebuilt dry/wet pair",func():return s.workers.any(func(w):return w.vehicle=="rapid_rider"),90.)
	assert(s.crystals==0 and s.ore==5 and s.delivered_crystals==mined)
	clock_until("replacement craft picks up and lands real passenger",func():return s.water_rescued==1,100.)
	assert(s.active_worker_count()==8 and s.rescued==1 and s.stranded.is_empty() and s.cells[GATE]=="wall")
	key(KEY_F5);assert(Save.read_slot().state.water_rescued==1 and Save.read_slot().state.structures[DOCK].building_paid==Vector2i(8,1))
	print("M19_REBUILT_DOCK_RIDER_RESCUE real nine loads, same stock and mining, 8 crew, t=",s.elapsed_ticks);quit()
