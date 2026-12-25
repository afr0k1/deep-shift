extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const Crew=preload("res://game/campaign_crew.gd")
func setup():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
func select_worker(i:int)->bool:
	key(KEY_1)
	var m:Node3D=g.world.miners[i]
	for view in 10:
		g.world.render(g.sim,0.)
		var center:Vector2=g.world.cam.unproject_position(m.global_position+Vector3.UP*.38)
		for y in range(-24,25,2):
			for x in range(-20,21,2):
				var at:=center+Vector2(x,y)
				if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(at):continue
				g.world._pick(at)
				if g.world._pick_miner(at,g.world._pick_distance_sq)==i:
					input_click(at)
					if g._selected_miner==i:return true
		key(KEY_Q)
	return false
func upgrade(i:int):
	assert(select_worker(i))
	var button:Button=g.hud._belt_action
	assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame
	assert(g.sim.workers[i].state=="upgrading_belt")
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		g.completed=["m01"];g._show_menu();await process_frame;await launch_row(2);g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
		assert(select_worker(0))
		assert(g.hud._belt_action.text.begins_with("1/2"))
		var shovel:Button=g.hud._miner_buttons["shovel"][0]
		input_click(shovel.get_global_rect().get_center());await process_frame
		assert(g.sim.workers[0].state=="fetching_tool")
		clock_until("actual second tool",func():return g.sim.workers[0].tools.has("shovel"),30.)
		assert(select_worker(0))
		assert(g.hud._belt_action.text.begins_with("2/2") and g.hud._miner_buttons["hammer"][0].disabled)
		input_click(g.hud._miner_buttons["hammer"][0].get_global_rect().get_center());await process_frame
		assert(not g.sim.workers[0].tools.has("hammer") and g.sim.workers[0].state=="idle")
		await upgrade(0)
		clock_until("depot exercise in progress",func():return g.sim.workers[0].progress>.25,20.)
		assert(g.sim.workers[0].cell==g.sim.base and g.sim.workers[0].belt_level==0)
		key(KEY_F5)
		var slot:Dictionary=Save.read_slot()
		assert(not slot.is_empty() and slot.state.workers[0].state=="upgrading_belt")
		for invalid in ["level","flag","overflow"]:
			var bad:Dictionary=slot.duplicate(true)
			match invalid:
				"level":bad.state.workers[0].belt_level=4
				"flag":bad.state.resource_priority.field_belt=false
				"overflow":bad.state.workers[0].tools.append("hammer")
			assert(Save._prepare(bad).is_empty())
		print("CAMPAIGN_BELT_SAVED actual 2/2 limit, physical training, malformed data rejected")
		quit();return
	if "graduate" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g.sim.workers[0].state=="upgrading_belt" and g.sim.workers[0].belt_level==0)
		clock_until("first physical belt upgrade",func():return g.sim.workers[0].belt_level==1,20.)
		var selected:=select_worker(0)
		print("BELT_RESELECT ",selected," idx=",g._selected_miner," label=",g.hud._belt_action.text," hammer=",g.hud._miner_buttons["hammer"][0].disabled," pos=",g.sim.workers[0].pos," orbit=",g.world.orbit)
		assert(selected and g.hud._belt_action.text.begins_with("2/3") and not g.hud._miner_buttons["hammer"][0].disabled)
		input_click(g.hud._miner_buttons["hammer"][0].get_global_rect().get_center());await process_frame
		clock_until("third actual tool",func():return g.sim.workers[0].tools.has("hammer"),15.)
		for level in [2,3]:
			await upgrade(0)
			clock_until("upgrade "+str(level),func():return g.sim.workers[0].belt_level==level,30.)
		assert(select_worker(0) and g.hud._belt_action.text.begins_with("3/5") and g.hud._belt_action.disabled)
		assert(g.crew_service.earned[0]==3<<Crew.BELT_SHIFT)
		for c in [Vector2i(3,7),Vector2i(10,1),Vector2i(8,3),Vector2i(12,3),Vector2i(13,4)]:cell(c,KEY_1)
		clock_until("five crystals",func():return g.sim.finished,180.)
		assert(g.sim.crystals==5 and g.crew_service.roster.get("m03:0",0)==3<<Crew.BELT_SHIFT and g.crew_service.roster.size()==1)
		print("CAMPAIGN_BELT_GRADUATED 2->3->4->5 physical upgrades, M03 5/5, one genuine veteran")
		quit();return
	if "deploy" in args:
		await launch_row(3);g.set_process(false);g._process(0.)
		assert(g.current_id=="m04" and g.sim.workers.all(func(w):return w.belt_level==0))
		assert(g.crew_service.roster.get("m03:0",0)==3<<Crew.BELT_SHIFT)
		var n:int=g.sim.workers.size()
		cell(g.sim.base,KEY_1);await process_frame
		var b:Button=g.hud._reinforcement_button
		assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("actual veteran arrival",func():return g.sim.workers.size()==n+1,20.)
		assert(g.sim.workers[n].belt_level==3 and g.sim.workers[n].tools==["drill"] and g.crew_service.assigned[n]=="m03:0")
		key(KEY_F5)
		assert(not Save.read_slot().is_empty())
		print("CAMPAIGN_BELT_VETERAN_SAVED actual new arrival, five slots but only starting drill")
		quit();return
	if "deployed-read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m04" and g.crew_service.assigned.size()==1)
		var ix:int=g.crew_service.assigned.keys()[0]
		assert(g.sim.workers[ix].belt_level==3 and g.sim.workers[ix].tools==["drill"] and g.crew_service.assigned[ix]=="m03:0")
		var n:int=g.sim.workers.size()
		cell(g.sim.base,KEY_1);await process_frame
		var b:Button=g.hud._reinforcement_button;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("ordinary next arrival",func():return g.sim.workers.size()==n+1,20.)
		assert(g.sim.workers[n].belt_level==0 and g.crew_service.assigned.size()==1 and g.crew_service.roster.size()==1)
		print("CAMPAIGN_BELT_VETERAN_COLD_OK one five-slot veteran, ordinary next worker has two slots")
		quit();return
	assert(false,"required test mode")
