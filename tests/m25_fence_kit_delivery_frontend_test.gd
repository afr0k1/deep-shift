extends "res://tests/m17_fence_kit_delivery_frontend_test.gd"
const North:=Vector2i(4,5)
const South:=Vector2i(5,8)
const Roads:=[Vector2i(4,8),Vector2i(4,7),Vector2i(4,6)]
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "before" in a or "start" in a:
		assert(Campaign.entry("m25",g.completed).unlocked);await launch_row(24,true);g.set_process(false);g._process(0.)
		assert(g.sim.ore==10 and g.sim.crystals==4 and not g.sim.structures.has(North))
		input_click(g.hud._auto_button.get_global_rect().get_center());assert(not g.sim.auto_collect)
		point(Vector2i(3,9),KEY_3)
		assert(g.sim.structures[Vector2i(3,9)].powered and g.sim.ore==8 and g.sim.crystals==3)
		for tile in Roads:point(tile,KEY_2);assert(g.sim.roads.has(tile))
		assert(g.sim.ore==5)
		if "before" in a:
			key(KEY_F5);assert(not SaveFile.read_slot().state.resource_priority.has("field_fence_kit"))
			await order_post(North);assert(g.sim.structures[North].powered and g.sim.ore==3)
			print("M25_FENCE_BEFORE_INSTANT_OK elapsed=",g.sim.elapsed_ticks);quit();return
		await order_post(North);assert(not g.sim.structures.has(North) and g.sim.construction_sites[North].portable_fence and g.sim.ore==3)
		await order_post(South);assert(not g.sim.structures.has(South) and g.sim.construction_sites[South].portable_fence and g.sim.ore==1)
		clock_until("different porters carrying separate kits",func():return hauling(North)>=0 and hauling(South)>=0,10.)
		var n:=hauling(North);var s:=hauling(South);assert(n!=s);check_bundle(n);check_bundle(s)
		clock_until("short delivery made, distant one still travelling",func():return g.sim.structures.get(South,{}).get("powered",false) and hauling(North)==n and g.sim.workers[n].pos.distance_to(Vector2(g.sim.base))>1.3,15.)
		assert(not g.sim.structures.has(North) and g.sim.crystals==3 and g.sim.monsters_repelled==0)
		key(KEY_F5);var slot:=SaveFile.read_slot();assert(slot.mission_id=="m25" and slot.state.workers[n].cargo=="fence_kit" and slot.state.structures[South].powered and slot.state.construction_sites[North].delivered==0)
		print("M25_TWO_KITS_INDEPENDENT_OK carriers=",[n,s]," northern_pos=",g.sim.workers[n].pos," tick=",g.sim.elapsed_ticks);quit();return
	var previous:=SaveFile.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	if "old" in a:
		assert(not g.sim.resource_priority.has("field_fence_kit"));await order_post(North);assert(g.sim.structures[North].powered and g.sim.ore==3 and not g.sim.construction_sites.has(North))
		print("M25_OLD_FENCE_COLD_OK no retroactive logistics");quit();return
	var n:=hauling(North);assert(n>=0 and g.sim.workers[n].pos==previous.state.workers[n].pos and g.sim.structures[South].powered and not g.sim.structures.has(North));check_bundle(n)
	if "cancel" in a:
		point(North,KEY_1);await process_frame;assert(g.hud._site_cancel.is_visible_in_tree() and g.hud._site_materials=="Готовая секция: в пути")
		input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame
		assert(g.sim.ore==3 and g.sim.crystals==3 and not g.sim.construction_sites.has(North) and g.sim.structures[South].powered and hauling(North)<0)
		clock_until("no installation after cancellation",func():return g.sim.elapsed_ticks>=200,12.);assert(not g.sim.structures.has(North) and g.sim.structures[South].powered)
		print("M25_CANCEL_ONE_OF_TWO_OK 2 ore refunded, near post undisturbed");quit();return
	clock_until("long delivery completed",func():return g.sim.structures.get(North,{}).get("powered",false),15.)
	var installed:int=g.sim.elapsed_ticks;assert(hauling(North)<0 and g.sim.construction_sites.is_empty() and g.sim.ore==1 and g.sim.crystals==3 and g.sim.structures[South].powered)
	clock_until("existing three patrol encounters",func():return g.sim.monsters_repelled==3,65.)
	assert(g.sim.ore==1 and g.sim.crystals==3 and g.sim.roads.has(Roads.back()))
	print("M25_COLD_FENCE_AND_PATROL_OK far installed=",installed," patrol returned=",g.sim.elapsed_ticks)
	if "win" in a:
		input_click(g.hud._auto_button.get_global_rect().get_center());assert(g.sim.auto_collect)
		for tile in [Vector2i(11,14),Vector2i(23,14)]:
			point(tile);clock_until("gallery opened "+str(tile),func():return g.sim.cells[tile] in ["floor","rubble"],50.)
		await collect(50)
		assert(g.sim.crystals==50 and g.hud._victory.visible and g.hud._finale_epilogue.visible and g.sim.structures[North].powered and g.sim.structures[South].powered)
		input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame
		assert(is_instance_valid(g.hud._homecoming) and g.hud._homecoming.crew.size()==3)
		print("M25_TWO_KIT_REAL_FINALE_OK crew=",g.sim.active_worker_count()," stock=",g.sim.crystals," delivered=",g.sim.delivered_crystals," tick=",g.sim.elapsed_ticks)
	quit()
