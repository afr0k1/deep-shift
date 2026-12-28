extends "res://tests/truck_pick_specific_mineral_frontend_test.gd"
# Companion startup: dozer_cargo_frontend_test -- field-equipped (or field-bare).
const RECEIPT:=Vector2i(11,5)
const ORE_FACE:=Vector2i(25,8)
func target(c:Vector2i):
	var hit:Array=[];var callback:=func(v):hit.append(v)
	g.world.truck_target_pressed.connect(callback)
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(c,8.,angle);g.world.render(g.sim,0.)
		var p:=screen_cell(c)
		if p.is_finite() and not g.world._is_crew_pointer_blocked(p):
			input_click(p)
			if not hit.is_empty():break
	g.world.truck_target_pressed.disconnect(callback)
	assert(hit==[c],str([c,hit]))
func freight(i:int)->Array:
	var kit:Node3D=g.world.fleets[i].get_node("DozerCargoKit")
	var kinds:Array=[]
	for j in 2:
		var obj:=kit.get_node_or_null("DozerFreight%d"%j)
		if obj!=null and obj.is_visible_in_tree():kinds.append(obj.get_meta("resource_kind"))
	return kinds
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	var history:int=s.expedition_ore_delivered();var buildings:int=s.expedition_buildings_completed()
	assert(history>=0 and buildings>0)
	if "returned-bank" in a:
		assert(not s.auto_collect)
		var sites:Array=s.piles.keys().filter(func(p):return s.piles[p].get("ore",0)==1 and s.piles[p].get("return_crystal",0)==5)
		assert(sites.size()==1,str(s.piles))
		var point:Vector2i=sites[0]
		var stock:=[s.ore,s.crystals,s.delivered_crystals]
		g.world.focus_cell(point,8.,-.7);g.world.render(s,0.);g.hud.select_mode("collect");cell(point,KEY_NONE)
		clock_until("returned chassis and cargo physically taken into depot",func():return s.ore==stock[0]+1 and s.crystals==stock[1]+5,100.)
		assert(s.expedition_ore_delivered()==history+1 and s.expedition_buildings_completed()==buildings and s.delivered_crystals==stock[2] and not s.piles.has(point))
		key(KEY_F5)
		print("M24_DOZER_ORE_RETURNED_DEPOT_OK returned chassis +4 EC, prior returned crystal +1 EC, one new ore receipt ",history," → ",s.expedition_ore_delivered()," building count ",buildings);quit();return
	var i:int=s.workers.find_custom(func(k):return k.vehicle=="loader_dozer");assert(i>=0)
	var w:Dictionary=s.workers[i];assert(g.current_id=="m24" and not s.auto_collect and w.driver)
	await select_truck(i)
	if "bare" in a or "legacy" in a:
		assert(s.dozer_has_cargo_kit(w)==("legacy" in a))
		assert(not g.hud._truck_load_ore.is_visible_in_tree() and s.truck_pickup_status(i)=="" and s.truck_field_unload_status(i)=="")
		assert(not s.request_truck_pickup(i,RECEIPT,"crystal") and not s.request_truck_field_unload(i))
		key(KEY_F5);assert(Save.read_slot().state.resource_priority.has("dozer_field_bins")==("bare" in a))
		print("DOZER_BINS_GATED_OK ",a);quit();return
	assert(s.dozer_has_cargo_kit(w) and s.resource_priority.get("dozer_field_bins",false))
	var stock:=[s.ore,s.crystals,s.delivered_crystals];var events:Array=[]
	s.resource_handled.connect(func(c,p):events.append([c,p]))
	if "setup" in a:
		assert(s.cells[ORE_FACE]=="ore" and s.revealed.has(ORE_FACE) and s.piles[RECEIPT].return_crystal==2)
		g.world.focus_cell(ORE_FACE,8.,-.7);g.world.render(s,0.);cell(ORE_FACE,KEY_1)
		clock_until("worker mines one real ore deposit, with auto-collect off",func():return s.piles.get(ORE_FACE,{}).get("ore",0)>0,50.)
		await select_truck(i);await arm("ore");target(RECEIPT)
		assert(g.world.truck_load_aim and not w.has("truck_pickup_order"))
		await arm("crystal");target(RECEIPT)
		assert(w.get("truck_pickup_order",false) and w.pile_kind=="crystal" and s.piles[RECEIPT].return_crystal==2)
		clock_until("southern Loader drives toward selected receipt",func():return w.pos.distance_to(Vector2(w.cell))>.12,10.)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.workers[i]==w)
		for issue in ["no_kit","no_marker","too_many","false_marker"]:
			var x:=slot.duplicate(true);var q:Dictionary=x.state.workers[i]
			match issue:
				"no_kit":q.erase("vehicle_upgraded")
				"no_marker":x.state.resource_priority.erase("dozer_field_bins")
				"too_many":q.cargo="ore";q.cargo_units=["ore","ore"]
				"false_marker":x.state.resource_priority.dozer_field_bins=false
			assert(Save._prepare(x).is_empty(),issue)
		assert(s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
		print("M24_DOZER_ORE_ORDER_F5_OK stock=",stock," count=",history," buildings=",buildings," position=",w.pos);quit();return
	if "second" in a:
		assert(w.get("truck_pickup_order",false) and w.pos==old.state.workers[i].pos and w.pile_kind=="crystal")
		clock_until("one actual refund crystal enters first side bin",func():return w.cargo_units==["crystal"] and w.pos.distance_to(Vector2(w.cell))>.12,25.)
		assert(w.refund_crystals==1 and s.piles[RECEIPT].return_crystal==1 and freight(i)==["crystal"])
		var step:Vector2i=w.path.front();var pos:Vector2=w.pos
		await arm("ore");target(ORE_FACE)
		assert(w.pile_kind=="ore" and w.pos==pos and w.path.front()==step and [s.ore,s.crystals,s.delivered_crystals]==stock)
		key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
		assert(s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
		print("M24_DOZER_ORE_ORDER_SECOND_OK mixed cargo requested count=",history);quit();return
	if "collect" in a or "cancel" in a or "return" in a:
		assert(w.pile_kind=="ore" and w.refund_crystals==1 and w.get("truck_pickup_order",false) and w.pos==old.state.workers[i].pos)
		if "cancel" in a:
			assert(g.hud._truck_load_ore.text=="Отмена")
			input_click(g.hud._truck_load_ore.get_global_rect().get_center());await process_frame;g._process(0.)
			assert(w.cargo_units==["crystal"] and not w.has("truck_pickup_order"))
			clock_until("cancelled ore stays in field; previous receipt delivered once",func():return w.state=="idle" and w.cargo_units.is_empty(),55.)
			assert(s.crystals==stock[1]+1 and s.delivered_crystals==stock[2] and s.ore==stock[0] and s.piles[ORE_FACE].ore>0)
			print("DOZER_BINS_CANCEL_OK one receipt no mining credit");quit();return
		clock_until("both physical side bins filled and leaving the ore face",func():return w.cargo_units==["crystal","ore"] and w.pos.distance_to(Vector2(w.cell))>.12 and s.truck_field_unload_status(i)=="ready",65.)
		assert(w.refund_crystals==1 and freight(i)==["crystal","ore"] and g.hud._truck_load_ore.disabled and g.hud._truck_load_crystal.disabled)
		assert(g.hud._vehicle_info.text.ends_with("2/2") and g.hud._vehicle_action.text=="Выгрузить")
		assert(s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
		if "return" in a:
			clock_until("loaded paid loader reaches an eligible stopping edge",func():return s.can_return_vehicle(i),8.)
			input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
			assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("руда: 1, кристаллы: 1"))
			var d:Window=g._evacuation_dialog;var ok:Button=d.get_ok_button()
			input_click(Vector2(d.position)+ok.get_global_transform_with_canvas()*(ok.size/2.));await process_frame;await process_frame
			clock_until("paid loaded loader returns, driver left with loose cargo",func():return w.vehicle=="",8.)
			assert(w.driver and [s.ore,s.crystals,s.delivered_crystals]==stock and s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
			assert(s.piles[w.cell].get("ore",0)==1 and s.piles[w.cell].get("return_crystal",0)==5,str(s.piles.get(w.cell)))
			key(KEY_F5)
			print("M24_DOZER_ORE_RETURN_FIELD_OK paid hull and ore remain on ground at ",w.cell," unchanged receipt count ",history," buildings ",buildings);quit();return
		if "layouts" in a:
			var before:=[w.duplicate(true),s.revealed.duplicate(),s.elapsed_ticks]
			for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
				root.size=size
				for density in ["compact","auto","large"]:
					g.hud.set_ui_scale(density);await process_frame;g._process(0.)
					var rects:Array=[]
					for ctl:Control in g.hud._inspection.get_children():
						if not ctl is Button or not ctl.is_visible_in_tree():continue
						var r:=ctl.get_global_rect()
						assert(g.hud._inspection.get_global_rect().grow(.7).encloses(r) and root.get_visible_rect().grow(.7).encloses(r) and rects.all(func(other):return not r.intersects(other)),str([size,density,ctl.text,r]))
						rects.append(r)
					assert(g.hud._vehicle_action.text=="Выгрузить" and not g.hud._vehicle_action.disabled and g.hud._truck_load_ore.disabled and g.hud._truck_load_crystal.disabled)
			assert(before==[w,s.revealed,s.elapsed_ticks])
			print("DOZER_BINS_LAYOUT_OK 18 loaded Dozer layouts, all visible actions within panel and clickable")
			quit();return
		var pos:Vector2=w.pos;var next:Vector2i=w.path.front()
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(w.state=="truck_field_unload" and w.pos==pos and w.path==[next] and [s.ore,s.crystals,s.delivered_crystals]==stock)
		key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
		assert(s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
		print("M24_DOZER_ORE_DROP_PENDING_F5_OK count ",history," next=",next);quit();return
	assert("drop" in a or "redeliver" in a)
	var drop:Vector2i=w.target if "drop" in a else w.cell
	if "drop" in a:
		assert(w.state=="truck_field_unload" and w.pos==old.state.workers[i].pos and freight(i)==["crystal","ore"])
		var initial:Dictionary=s.piles.get(drop,{"ore":0,"crystal":0}).duplicate()
		clock_until("side bins empty on dry ground, not at depot",func():return w.state=="idle" and w.cargo_units.is_empty(),8.)
		assert(w.cell==drop and freight(i).is_empty() and not w.has("refund_crystals") and not w.has("field_dump_contents") and [s.ore,s.crystals,s.delivered_crystals]==stock)
		assert(s.piles[drop].ore==initial.ore+1 and s.piles[drop].crystal==initial.crystal+1 and s.piles[drop].return_crystal==int(initial.get("return_crystal",0))+1)
		assert(events.count(["deposit_crystal",drop])==1)
		key(KEY_F5);assert(Save.read_slot().state.piles[drop]==s.piles[drop]);assert(s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
		print("M24_DOZER_ORE_DROP_OK ground=",drop," count=",history);quit();return
	assert(w.state=="idle" and s.piles[drop].ore>0 and s.piles[drop].return_crystal>0)
	await arm("ore");target(drop);clock_until("recover normal ore alone",func():return w.cargo_units==["ore"],15.)
	await arm("crystal");target(drop);clock_until("recover receipt in second bin",func():return w.cargo_units==["ore","crystal"],12.)
	assert(w.refund_crystals==1 and freight(i)==["ore","crystal"])
	clock_until("two-bin Loader actually reaches depot",func():return w.state=="idle" and w.cargo_units.is_empty(),80.)
	assert(s.ore==stock[0]+1 and s.crystals==stock[1]+1 and s.delivered_crystals==stock[2] and freight(i).is_empty())
	assert(s.expedition_ore_delivered()==history+1 and s.expedition_buildings_completed()==buildings)
	print("M24_DOZER_ORE_REDELIVER_OK mixed side bins, ore history ",history," → ",s.expedition_ore_delivered()," buildings ",buildings);quit()
