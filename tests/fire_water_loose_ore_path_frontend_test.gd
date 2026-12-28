extends "res://tests/fire_water_forward_base_frontend_test.gd"
const PATH:=Vector2i(12,10)
const ORE1:=Vector2i(11,7)
const ORE2:=Vector2i(15,9)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var a:=OS.get_cmdline_user_args();var s=g.sim;assert(g.current_id=="m19")
	var id:int=s.workers.find_custom(func(k):return k.vehicle=="rapid_rider" or k.has("rapid_berth"));assert(id>=0);var w:Dictionary=s.workers[id]
	if "historic42" in a:
		assert(s.field_stores_enabled() and not s.resource_priority.has("shore_road_material") and not s._construction_terms(PATH,"road").has("shore_road"))
		print("M19_HISTORIC_SECOND_STORE_NO_PATH_OK existing free store permission preserved without retroactive loose-ore construction");quit();return
	assert(s.cells[GATE]=="wall" and s.resource_priority.get("shore_road_material",false) and s._route(s.base,PATH,false)==null and not s.structures.has(FIELD))
	if "land" in a:
		clock_until("boat arrives before survey",func():return w.cell==WATER and w.state=="idle",30.)
		assert(not s.single_cell_placement_preview(PATH,"road").has("role") or s.single_cell_placement_preview(PATH,"road").role=="invalid")
		g.world.vehicle_pressed.emit(id);g.world.ground_command.emit(SHORE);g._process(0.);g._update_fog()
		assert(w.cell==SHORE and s.revealed.has(PATH) and w.rapid_berth==WATER)
		clock_until("original shore mineral orders complete",func():return s.workers.all(func(k):return k.state=="idle") and s.queued.is_empty() and not s.piles.values().any(func(stock):return stock.ore>0 or stock.crystal>0),80.)
		var bank:int=s.ore;point(PATH,KEY_2);assert(s.construction_sites[PATH].shore_road and s.ore==bank and not s.roads.has(PATH))
		for j in 35:g._process(1./30.)
		assert(w.state=="idle" and s.construction_sites[PATH].delivered==0 and s.ore==bank)
		point(ORE1);clock_until("one local ore actually in hands",func():return w.state=="supply_deliver" and w.cargo=="ore" and w.supply_site==PATH and w.pos!=Vector2(w.cell),70.)
		assert(s.ore==bank and not s.piles.has(ORE1) and not s.roads.has(PATH) and s.construction_sites[PATH].delivered==0)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m19" and slot.state.workers[id].cargo=="ore")
		for issue in ["target","units","site","fee"]:
			var x:=slot.duplicate(true)
			match issue:
				"target":x.state.workers[id].target=s.base
				"units":x.state.workers[id].cargo_units=["ore"]
				"site":x.state.construction_sites[PATH].delivered=2
				"fee":x.state.construction_sites[PATH].ore=1
			assert(Save._prepare(x).is_empty())
		print("M19_SHORE_PATH_ORE_CARRY_OK no resource teleport from mainland, actual first loose ore en route, no power or road");quit();return
	var bank:int=s.ore
	if "abort" in a:
		var old_cell:Vector2i=w.cell;assert(w.cargo=="ore" and w.state=="supply_deliver");point(PATH,KEY_2)
		assert(s.ore==bank and not s.construction_sites.has(PATH) and not s.roads.has(PATH) and s.piles[old_cell].ore==1 and w.cargo=="")
		key(KEY_F5);assert(Save.read_slot().state.piles[old_cell].ore==1);print("M19_SHORE_PATH_CANCEL_CARGO_OK cancellation leaves one real ore under carrier, not in bank");quit();return
	if "second" in a:
		clock_until("first physical placement not yet a road",func():return s.construction_sites[PATH].delivered==1,40.)
		assert(s.ore==bank and not s.roads.has(PATH) and w.state=="idle")
		point(ORE2);clock_until("second local unit in flight",func():return w.state=="supply_deliver" and w.cargo=="ore" and w.supply_site==PATH,50.)
		assert(s.ore==bank and not s.roads.has(PATH))
		key(KEY_F5);assert(Save.read_slot().state.construction_sites[PATH].delivered==1);print("M19_SHORE_PATH_SECOND_ORE_OK two real seams; first on site, second in hands, original base still inaccessible");quit();return
	if "abort_two" in a:
		var held:Vector2i=w.cell;assert(w.state=="supply_deliver" and s.construction_sites[PATH].delivered==1);point(PATH,KEY_2)
		assert(s.ore==bank and s.piles[PATH].ore==1 and s.piles[held].ore==1 and not s.roads.has(PATH) and not s.construction_sites.has(PATH));key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("M19_SHORE_PATH_CANCEL_TWO_OK delivered ore left at worksite and second on carrier's tile, no additions to bank");quit();return
	assert("complete" in a and s.construction_sites[PATH].delivered==1 and w.cargo=="ore")
	clock_until("complete isolated road",func():return s.roads.has(PATH),40.)
	assert(not s.roads[PATH] and not s._connected.has(PATH) and s.ore==bank and s._route(w.cell,s.base,false)==null)
	await place_field();clock_until("field store powers existing first section",func():return s.structures.has(FIELD) and s.roads[PATH],30.)
	assert(s.structures[FIELD].field_store_front+FIELD==PATH and s._connected.has(PATH) and not s.revealed.has(Vector2i(28,9)))
	point(SEAM);clock_until("authentic credit to field store after constructing roadside headquarters",func():return w.cargo=="crystal" and w.get("field_store_receipt")==FIELD,50.)
	key(KEY_F5);assert(Save.read_slot().state.roads[PATH]);print("M19_SHORE_PATH_POWERED_OK isolated unlit road from two hand-carried ore -> real new Tool Store at that road -> powered and mined crystal in flight");quit()
