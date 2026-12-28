extends "res://tests/m02_staged_crystal_frontend_test.gd"

func check_counts(ore_count:int,build_count:int):
	var s=g.sim
	assert(s.expedition_ore_delivered()==ore_count and s.expedition_buildings_completed()==build_count,str([s.elapsed_ticks,s.expedition_ore_delivered(),s.expedition_buildings_completed(),ore_count,build_count]))
	print("M02_ECONOMY_HISTORY t=",s.elapsed_ticks," ore=",ore_count," completed=",build_count," stock=",s.ore)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:await launch_row(1,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m02" and not s.revealed.has(POOL))
	if "fresh" in args:
		assert(s.ore==30 and s.structures.size()==1 and s.structures.has(s.base));check_counts(0,0)
		await no_auto();await click_map(TARGET)
		clock_until("real four seam chunks",func():return s.staged_seam_remaining(TARGET)==0,180.)
		assert(crystals_on_face()==4);check_counts(0,0)
		await use_mode(FACE,KEY_G)
		clock_until("all actual loose crystals received by store",func():return s.crystals==4 and s.delivered_crystals==4,230.);check_counts(0,0)
		await use_mode(HOME_ORE,KEY_G)
		clock_until("real initial eight loose ore delivered",func():return s.ore==38,180.);check_counts(8,0)
		clock_until("crew free",func():return s.workers.all(func(w):return w.state=="idle"),40.)
		await use_mode(s.base,KEY_7);assert(s.structures[s.base].level==2);check_counts(8,0)
		await use_mode(ROAD,KEY_2)
		clock_until("physical first power path",func():return s.roads.get(ROAD,false),100.);check_counts(8,0)
		await use_mode(PAD,KEY_4)
		assert(s.construction_sites.has(PAD));check_counts(8,0)
		clock_until("actual paid teleport pad",func():return s.structures.has(PAD),165.);check_counts(8,1)
		await use_mode(PAD,KEY_7);assert(s.structures[PAD].level==2);check_counts(8,1)
		var next_road:=visible_site("road",Vector2i(2,5));assert(next_road!=Vector2i(-1,-1))
		await use_mode(next_road,KEY_2)
		clock_until("physical second power path",func():return s.roads.get(next_road,false),120.);check_counts(8,1)
		var plant:=visible_site("power_station",Vector2i(2,6));assert(plant!=Vector2i(-1,-1))
		await use_mode(plant,KEY_3);assert(s.construction_sites.has(plant) and not s.finished);check_counts(8,1)
		clock_until("actual ore carrier and partial generator build",func():return s.construction_sites.get(plant,{}).get("delivered",0)>0 and s.workers.any(func(w):return w.supply_site==plant and w.state=="supply_deliver" and w.cargo=="ore"),180.)
		assert(not s.structures.has(plant));check_counts(8,1)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m02" and slot.state.construction_sites.has(plant) and slot.state.workers.any(func(w):return w.supply_site==plant and w.state=="supply_deliver" and w.cargo=="ore"))
		print("M02_ECONOMY_HISTORY_PARTIAL_F5_OK one completed pad, two roads and two upgrades not buildings; eight ore deposited once; construction carrier uncredited");quit();return
	assert("finish" in args and not s.finished and not s.failed)
	assert(s.structures.get(PAD,{}).get("level",0)==2 and s.construction_sites.values().any(func(site):return site.kind=="power_station" and site.delivered>0))
	check_counts(8,1)
	clock_until("cold generator completion and actual victory",func():return s.finished,180.)
	for n in 75:g._process(1./30.)
	assert(not s.failed and s.crystals==2 and s.delivered_crystals==4 and not s.revealed.has(POOL))
	check_counts(8,2)
	assert(g.hud._victory.visible)
	input_click(g.hud._ledger_button.get_global_rect().get_center());await process_frame
	assert(g.hud._ledger.visible and g.hud._ledger.text.contains("Руды принято складом: 8") and g.hud._ledger.text.contains("Строек завершено: 2"))
	print("M02_ECONOMY_HISTORY_COLD_WIN_OK eight depot ore receipts, two buildings, two upgrades and two roads excluded; report: ",g.hud._ledger.text)
	quit()
