extends "res://tests/m17_m19_standard_camera_routes.gd"
const Plant:=Vector2i(3,7)
const Post:=Vector2i(4,8)
const SaveFile=preload("res://game/mission_save.gd")
func order_post(target:=Post):
	var page:Button=g.hud._page_buttons["build"]
	if not g.hud._tools["energy_fence"][0].is_visible_in_tree():input_click(page.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["energy_fence"][0]
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode=="energy_fence");point(target,KEY_NONE)
func hauling(target:=Post)->int:return g.sim.workers.find_custom(func(w):return w.cargo=="fence_kit" and w.state=="supply_deliver" and w.supply_site==target)
func check_bundle(i:int):
	g.world.render(g.sim,0.);var item:Node3D=g.world.miners[i].get_node_or_null("FenceKitCargo")
	assert(item!=null and item.visible and item.has_node("CeramicJacketLeft") and item.has_node("CeramicJacketRight") and not item.has_node("Arc"))
func switch_post(on:bool):
	point(Post,KEY_1);await process_frame
	var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled and g.sim.structures[Post].powered!=on)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.structures[Post].powered==on)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "before" in a or "start" in a or "busy" in a:
		assert(Campaign.entry("m17",g.completed).unlocked);await launch_row(16,true);g.set_process(false);g._process(0.)
		assert(g.sim.workers.size()==7 and g.sim.ore==7 and g.sim.crystals==2 and not g.sim.structures.has(Post))
		point(Plant,KEY_3);assert(g.sim.structures[Plant].powered and g.sim.ore==5 and g.sim.crystals==1)
		if "before" in a:
			key(KEY_F5);assert(SaveFile.read_slot().state.ore==5)
			await order_post();assert(not g.sim.construction_sites.has(Post) and g.sim.structures[Post].powered and g.sim.ore==3 and hauling()<0)
			print("M17_LEGACY_INSTANT_FENCE_OK after click, no simulation step/porter");quit();return
		if "busy" in a:
			for rock in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),Vector2i(3,4),Vector2i(5,4)]:
				point(rock)
			clock_until("seven genuine field tasks",func():return g.sim.workers.all(func(w):return w.state!="idle"),6.)
			var jobs:Array=g.sim.workers.map(func(w):return [w.state,w.target])
			await order_post();assert(not g.sim.structures.has(Post) and g.sim.construction_sites[Post].portable_fence and g.sim.workers.map(func(w):return [w.state,w.target])==jobs)
			var t:int=g.sim.elapsed_ticks
			clock_until("no teleport while crew busy",func():return g.sim.elapsed_ticks>=t+9,1.)
			assert(not g.sim.structures.has(Post) and hauling()<0)
			key(KEY_F5);var slot:=SaveFile.read_slot();assert(slot.state.construction_sites[Post].delivered==0 and slot.state.workers.all(func(w):return w.get("supply_site")!=Post))
			print("M17_WAITING_FOR_PORTER_OK seven real jobs, paid order held without interrupt");quit();return
		await order_post()
		assert(g.sim.ore==3 and g.sim.crystals==1 and not g.sim.structures.has(Post) and g.sim.construction_sites[Post].total==1)
		assert(g.sim.construction_sites[Post].delivered==0)
		g.construction.render(g.sim);assert(g.construction._nodes[Post].name=="DeliveryMark" and not g.construction._nodes[Post].has_node("BarrierLeft") and not g.construction._nodes[Post].has_node("Arc"))
		clock_until("single portable section lifted at depot",func():return hauling()>=0,10.)
		var i:=hauling();assert(g.sim.workers[i].cell==g.sim.base and not g.sim.structures.has(Post))
		check_bundle(i);var stock:=[g.sim.ore,g.sim.crystals]
		for frame_num in 4:g._process(1./30.)
		assert(hauling()==i and not g.sim.structures.has(Post))
		key(KEY_F5);var slot:=SaveFile.read_slot();assert(slot.mission_id=="m17" and slot.state.construction_sites[Post].portable_fence and slot.state.workers[i].cargo=="fence_kit")
		for issue in ["duplicate","wrong_cargo","wrong_target","false_cost","premature_delivery","missing_flag","wrong_kind"]:
			var edit:=slot.duplicate(true);var st:Dictionary=edit.state
			match issue:
				"duplicate":st.workers.append(st.workers[i].duplicate(true))
				"wrong_cargo":st.workers[i].cargo="ore"
				"wrong_target":st.workers[i].supply_site=Plant
				"false_cost":st.construction_sites[Post].ore=1
				"premature_delivery":st.construction_sites[Post].delivered=1
				"missing_flag":st.resource_priority.erase("field_fence_kit")
				"wrong_kind":st.construction_sites[Post].kind="road"
			assert(SaveFile._prepare(edit).is_empty())
		print("M17_FENCE_IN_HAND_OK stock=",stock," worker=",i," pos=",g.sim.workers[i].pos," tick=",g.sim.elapsed_ticks);quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	if "old" in a:
		assert(not g.sim.resource_priority.has("field_fence_kit"));await order_post();assert(g.sim.structures[Post].powered and not g.sim.construction_sites.has(Post))
		print("M17_OLD_FENCE_COLD_OK no retroactive logistics");quit();return
	if "wait-read" in a:
		assert(hauling()<0 and g.sim.construction_sites[Post].portable_fence and not g.sim.structures.has(Post))
		clock_until("free miner collects actual section",func():return hauling()>=0,45.)
		var porter:=hauling();check_bundle(porter)
		clock_until("waiting order installed",func():return g.sim.structures.get(Post,{}).get("powered",false),15.)
		assert(not g.sim.construction_sites.has(Post) and hauling()<0 and g.sim.ore==3)
		print("M17_QUEUED_FENCE_DONE_OK eventually supplied by worker ",porter," tick=",g.sim.elapsed_ticks);quit();return
	var i:=hauling();assert(i>=0 and g.sim.ore==3 and g.sim.crystals==1 and not g.sim.structures.has(Post));check_bundle(i)
	var player=g.sim.workers[i];var old_pos:Vector2=player.pos
	var received:Array=[];var initial_credit:int=g.sim.delivered_crystals
	g.sim.resource_handled.connect(func(cue,where):
		if cue in ["deposit_crystal","store_crystal_seat"]:received.append(where))
	key(KEY_SPACE);for j in 35:g._process(1./30.)
	assert(g.paused and player.pos==old_pos and hauling()==i);key(KEY_SPACE)
	point(Post,KEY_1);await process_frame
	assert(g.hud._site_materials=="Готовая секция: в пути" and g.hud._site_cancel.is_visible_in_tree() and not g.hud._site_materials.contains("Руда"))
	if "cancel" in a:
		input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame
		assert(not g.sim.construction_sites.has(Post) and not g.sim.structures.has(Post) and hauling()<0 and g.sim.ore==5 and g.sim.crystals==1)
		clock_until("no phantom section after refund",func():return g.sim.elapsed_ticks>110,10.);assert(g.sim.ore==5 and not g.sim.structures.has(Post))
		print("M17_FENCE_COLD_CANCEL_OK single 2-ore refund; no phantom unit or fence");quit();return
	clock_until("same porter places the section",func():return g.sim.structures.has(Post),20.)
	assert(hauling()<0 and not g.sim.construction_sites.has(Post) and g.sim.structures[Post].powered and g.sim.ore==3)
	assert(g.sim.crystals==1+received.size() and g.sim.delivered_crystals==initial_credit+received.size() and received.all(func(p):return p==Plant))
	g.world.render(g.sim,0.);assert(not g.world.miners[i].get_node("FenceKitCargo").visible)
	if "dark" in a:
		await switch_post(false)
		assert(hauling()<0 and not g.sim.construction_sites.has(Post) and g.sim.ore==3)
		key(KEY_F5);assert(not SaveFile.read_slot().state.structures[Post].powered)
		await switch_post(true);assert(g.sim.structures[Post].powered and not g.sim.construction_sites.has(Post))
	print("M17_FENCE_INSTALLED_OK dark_branch=","dark" in a," tick=",g.sim.elapsed_ticks," stock=",[g.sim.ore,g.sim.crystals]);quit()
