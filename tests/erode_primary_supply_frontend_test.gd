extends "res://tests/erode_field_store_frontend_test.gd"
# A distinct early, western relocation keeps the real erosion window open.
# Existing M10 road placement is instant; Repair Erosion is the actual
# two-material delivery and shovel cycle, not an invented staged-road rule.
const HOME:=Vector2i(3,9)
const LOCAL:=Vector2i(4,7)
const BANK:=Vector2i(4,9)
func inspect(p:Vector2i):
	g.hud.select_mode("dig");g.world.tile_pressed.emit(p);g._process(0.)
func request_relocate(p:Vector2i):
	inspect(p);assert(g.hud._return_action.is_visible_in_tree() and not g.hud._return_action.disabled and g.hud._return_action.text=="Перенести")
	input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
	assert(g._evacuation_dialog.visible)
	g._evacuation_dialog.get_ok_button().pressed.emit();await process_frame
	g._process(0.)
func endpoint(w:Dictionary)->Vector2i:
	return w.cell if w.path.is_empty() else w.path.back()
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:await launch_row(9,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m10")
	if "historic" in args:
		assert(s.resource_priority.has("erosion_patch_locks") and not s.resource_priority.has("primary_relocation") and s.base==HOME)
		inspect(HOME);assert(not g.hud._return_action.is_visible_in_tree())
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("primary_relocation"));print("M10_PRIMARY_SUPPLY_HISTORIC_OK prior repair-era slot does not acquire relocation");quit();return
	if "fresh" in args:
		assert(s.primary_relocation_enabled() and s.ore==1 and s.structures.has(HOME))
		click_tile(BANK,KEY_2);assert(s.roads.get(BANK,false) and s.ore==0)
		await press_store();view_tile(LOCAL);assert(s.construction_sites.has(LOCAL),s.message)
		for p in [Vector2i(4,4),Vector2i(2,4)]:click_tile(p,KEY_1)
		clock_until("real local forward warehouse and two mined ore",func():return s.structures.has(LOCAL) and s.ore==2 and s.workers.all(func(w):return w.state=="idle"),16.)
		assert(s.cells[BANK]=="floor" and s.erosion_cracks.has(BANK) and s.roads[BANK] and not s.recovered_hq)
		var door:Vector2i=LOCAL+s.structures[LOCAL].field_store_front
		var before:=[s.crystals,s.ore,s.workers.duplicate(true),s.revealed.duplicate(true),s.elapsed_ticks]
		await request_relocate(LOCAL)
		assert(s.base==LOCAL and s.primary_depot_door()==door and s.cells[HOME]=="floor" and not s.structures.has(HOME) and s.roads.has(BANK) and not s.roads[BANK])
		assert(before==[s.crystals,s.ore,s.workers,s.revealed,s.elapsed_ticks] and not s.recovered_hq)
		# Empty the real pickup door so the saved checkpoint records an outbound
		# unloaded worker, rather than a worker who loaded on the first tick.
		var away:=Vector2i(3,7) if door!=Vector2i(3,7) else Vector2i(3,6)
		for i in s.workers.size():
			if s.workers[i].cell!=door:continue
			g.world.miner_pressed.emit(i);g.world.ground_command.emit(away)
		clock_until("clear new primary door",func():return s.workers.all(func(w):return w.state=="idle" and w.cell!=door),5.)
		inspect(BANK);assert(g.hud._erosion_patch_button.visible and not g.hud._erosion_patch_button.disabled and s.ore==2)
		input_click(g.hud._erosion_patch_button.get_global_rect().get_center());assert(s.construction_sites[BANK].surface_patch and s.ore==0)
		clock_until("actual carrier approaching new primary empty",func():return s.workers.any(func(w):return w.state=="supply_pickup" and w.supply_site==BANK and w.cell!=door),2.)
		assert(s.workers.filter(func(w):return w.state=="supply_pickup").all(func(w):return w.target==door and endpoint(w)==door and w.cargo==""))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m10" and slot.state.base==LOCAL and slot.state.construction_sites[BANK].delivered==0)
		var index:int=slot.state.workers.find_custom(func(w):return w.state=="supply_pickup");assert(index>=0)
		var bad:=slot.duplicate(true);bad.state.workers[index].target=HOME;assert(Save._prepare(bad).is_empty())
		print("M10_PRIMARY_SUPPLY_PICKUP_OK genuine relocation, old road unpowered, shared stock paid 2 ore, empty carrier toward door ",door," tick ",s.elapsed_ticks);quit();return
	assert(s.base==LOCAL and s.ore==0 and s.resource_priority.primary_relocation=={"from":HOME,"to":LOCAL} and s.roads.has(BANK) and not s.roads[BANK])
	var door:Vector2i=s.primary_depot_door()
	if "deliver" in args:
		assert(s.construction_sites[BANK].delivered==0 and s.workers.any(func(w):return w.state=="supply_pickup" and endpoint(w)==door))
		var loaded:=[]
		for n in 180:
			g._process(1./30.);frame+=1
			for i in s.workers.size():
				var w:Dictionary=s.workers[i]
				if w.state=="supply_deliver" and i not in loaded:
					assert(w.cell==door and w.target==BANK and endpoint(w)==BANK and w.cargo=="ore");loaded.append(i)
			if loaded.size()==2:break
		assert(loaded.size()==2 and s.construction_sites.has(BANK));key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers.any(func(w):return w.state=="supply_deliver" and w.cargo=="ore"))
		print("M10_PRIMARY_SUPPLY_DELIVER_OK both actual carriers loaded from new door ",door," tick ",s.elapsed_ticks);quit();return
	assert("finish" in args and s.construction_sites.has(BANK) and s.workers.any(func(w):return w.state=="supply_deliver" and w.cargo=="ore"))
	clock_until("two ore physically laid and shovel work begins",func():return s.workers.any(func(w):return w.state=="patching_erosion" and w.cell==BANK and w.progress>0.),6.)
	assert(s.construction_sites[BANK].delivered==2 and s.erosion_cracks.has(BANK))
	clock_until("physical erosion repair completed from relocated primary store",func():return s.resource_priority.erosion_patch_locks.has(BANK),4.)
	assert(s.cells[BANK]=="floor" and s.roads.has(BANK) and not s.roads[BANK] and s.ore==0 and not s.failed and not s.recovered_hq and not s.construction_sites.has(BANK))
	key(KEY_F5);assert(Save.read_slot().state.resource_priority.erosion_patch_locks.has(BANK))
	print("M10_PRIMARY_SUPPLY_REPAIR_OK cold loaded material continued, real shovel repaired existing unpowered road at tick ",s.elapsed_ticks," from forward entrance ",door);quit()
