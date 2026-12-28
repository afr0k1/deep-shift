extends "res://tests/m17_m19_standard_camera_routes.gd"
const GATE:=Vector2i(10,5)
const STORE:=Vector2i(17,11)
const FRONT:=Vector2i(17,10)
const TARGET:=Vector2i(18,11)
func cmd(mode:String,p:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(p);g._process(0.)
func move(i:int,p:Vector2i):
	g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g.world.ground_command.emit(p);g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(18,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m19")
	var hint:String=preload("res://missions/fire_n_water.gd").PATCH_NOTE;assert(g._continued_briefing(Campaign.mission("m19").briefing).ends_with(hint)==s.resource_priority.has("shore_patch_supply"))
	if "historic" in a:
		assert(s.resource_priority.has("shore_port_crew") and not s.resource_priority.has("erosion_patch_locks") and not s.resource_priority.has("shore_patch_supply"))
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("shore_patch_supply"));print("M19_PATCH_HISTORIC_OK prior shore arrivals preserved without retrospective repair/briefing");quit();return
	assert(s.resource_priority.has("shore_patch_supply") and s.resource_priority.has("erosion_patch_locks"))
	if "fresh" in a:
		cmd("dig",GATE);move(1,Vector2i(9,4));move(2,Vector2i(9,6))
		clock_until("ordinary gate from starting bank",func():return s.cells[GATE] in ["floor","rubble"],30.)
		assert(s.revealed.has(TARGET) and s.active_worker_count()==6 and s.ore==14)
		if "mainland" in a:
			clock_until("last local floor genuinely cracking",func():return s.erosion_cracks.has(TARGET),20.)
			cmd("dig",TARGET);assert(g.hud._erosion_patch_button.visible);input_click(g.hud._erosion_patch_button.get_global_rect().get_center())
			clock_until("two from mainland store en route",func():return s.workers.filter(func(k):return k.get("patch_depot")==s.base and k.supply_site==TARGET and k.cargo=="ore").size()==2,15.)
			assert(not s.structures.has(STORE));key(KEY_F5);assert(Save.read_slot().state.construction_sites[TARGET].delivered==0)
			print("M19_PATCH_MAINLAND_LOAD_OK same legal choice without forward base: two real carriers only from original store, no early patch");quit();return
		cmd("tool_store",STORE);assert(s.construction_sites[STORE].field_store_front+STORE==FRONT)
		clock_until("founder chosen",func():return s.workers.any(func(k):return k.state=="building_field_store"),4.)
		var i:int=s.workers.find_custom(func(k):return k.state=="building_field_store");move(1 if i!=1 else 2,Vector2i(18,10))
		clock_until("authentic forward source before final erosion",func():return s.structures.has(STORE),35.)
		assert(s.structures[STORE].powered)
		assert(s.erosion_cracks.has(TARGET) and s.cells[TARGET]=="floor" and s.structures[STORE].field_store_front+STORE==FRONT and s.active_worker_count()==6)
		var chart:Dictionary=s.revealed.duplicate();cmd("dig",TARGET);assert(g.hud._erosion_patch_button.is_visible_in_tree() and not g.hud._erosion_patch_button.disabled)
		input_click(g.hud._erosion_patch_button.get_global_rect().get_center());g.hud.erosion_patch_requested.emit();assert(s.construction_sites[TARGET].surface_patch and s.ore==12)
		clock_until("both genuine shore carriers assigned to same local door",func():return s.workers.filter(func(k):return k.get("patch_depot")==STORE and k.supply_site==TARGET).size()==2,5.)
		assert(chart==s.revealed and s.construction_sites[TARGET].delivered==0)
		var carriers:Array=s.workers.filter(func(k):return k.get("patch_depot")==STORE)
		assert(carriers.all(func(k):return k.cell.distance_squared_to(FRONT)<=2 and (k.target==FRONT if k.state=="supply_pickup" else k.target==TARGET)))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m19" and slot.state.workers.filter(func(k):return k.get("patch_depot")==STORE).size()==2)
		for issue in ["floor","route","rear"]:
			var x:=slot.duplicate(true);var w:Dictionary=x.state.workers.filter(func(k):return k.get("patch_depot")==STORE and k.state=="supply_pickup")[0]
			match issue:
				"floor":w.patch_depot=Vector2i(9,4)
				"route":w.patch_depot=s.base
				"rear":w.target=STORE
			assert(Save._prepare(x).is_empty())
		print("M19_PATCH_SHORE_PICKUP_OK field store at ",STORE,", two actual workers at its real door ",FRONT,", paid ore 14->12 at tick ",s.elapsed_ticks," before untouched 540 deadline");quit();return
	if "loss" in a:
		assert(s.construction_sites[TARGET].delivered==0 and not s.structures.has(STORE))
		clock_until("distant site burns while original-store ore in transit",func():return s.cells[TARGET]=="lava",20.)
		assert(s.elapsed_ticks==540 and not s.construction_sites.has(TARGET) and s.resource_priority.erosion_patch_locks.is_empty() and not s.failed)
		print("M19_PATCH_MAINLAND_FAIL_OK origin too distant, original erosion at 540 with no fictitious repair");quit();return
	if "work" in a:
		assert(s.construction_sites[TARGET].delivered==0 and s.workers.filter(func(k):return k.get("patch_depot")==STORE).size()==2)
		var dual:=false;var one:=false
		for n in 360:
			g._process(1./30.);frame+=1
			if s.workers.filter(func(k):return k.get("patch_depot")==STORE and k.cargo=="ore").size()==2:dual=true
			if s.construction_sites.has(TARGET) and s.construction_sites[TARGET].delivered==1:one=true
			if s.workers.any(func(k):return k.state=="patching_erosion" and k.progress>.2):break
		assert(dual and one and s.construction_sites[TARGET].delivered==2 and s.elapsed_ticks<540)
		var i:int=s.workers.find_custom(func(k):return k.state=="patching_erosion");assert(i>=0 and s.workers[i].cell==TARGET and not s.workers[i].has("patch_depot"))
		key(KEY_F5);assert(Save.read_slot().state.workers[i].state=="patching_erosion");print("M19_PATCH_SHORE_WORK_OK both carried distinct ore from same local depot, 1/2 then 2/2; real miner shovelling at ",TARGET," tick ",s.elapsed_ticks);quit();return
	assert(s.workers.any(func(k):return k.state=="patching_erosion" and k.cell==TARGET));clock_until("finish physical shore repair",func():return s.resource_priority.erosion_patch_locks.has(TARGET),5.)
	assert(s.resource_priority.erosion_patch_locks[TARGET]==180 and s.cells[TARGET]=="floor" and not s.roads.has(TARGET) and not s.erosion_cracks.has(TARGET))
	var finish:int=s.elapsed_ticks;clock_until("old loss time",func():return s.elapsed_ticks==540,15.)
	assert(s.resource_priority.erosion_patch_locks.has(TARGET) and s.structures[STORE].powered and s.cells[TARGET]=="floor" and s.ore==12)
	clock_until("temporary protection ends and lava eventually returns",func():return s.cells[TARGET]=="lava",30.)
	assert(s.elapsed_ticks==finish+360 and not s.structures.is_empty() and s.structures[STORE].powered and not s.failed and s.water_rescued==0)
	if "finish" in a:
		point(Vector2i(2,7),KEY_5);assert(s.structures[Vector2i(2,7)].powered)
		point(Vector2i(20,5));clock_until("ordinary second dry bridge for full mission",func():return s.cells[Vector2i(20,5)] in ["floor","rubble"],90.)
		await collect(35)
		assert(near_end and s.crystals==35 and not s.failed and s.water_rescued==0 and s.active_worker_count()==6 and s.structures[STORE].powered)
		print("M19_PATCH_DRY_FULL_WIN_OK exposed floor re-eroded naturally, repaired crew opens eastern dry sector, 34 cold ->35/35 retaining both stores and six crew without fabricated rescues.");quit();return
	print("M19_PATCH_SHORE_COLD_OK no road, patch complete at ",finish,", survived original 540-tick deadline, actual lava after the genuine renewed interval at ",s.elapsed_ticks,"; both resources spent once, adjacent depot still powered");quit()
