extends "res://tests/m13_group_meal_frontend_test.gd"
# The station and armed guard were obtained through the genuine earlier
# M13 course/meal loadout. Start from that F5, not a test mutation.
const POST:=Vector2i(5,6)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var watch:Dictionary=s.workers[0]
	assert(g.current_id=="m13" and s.structures[AIR].powered and s.workers.size()==6 and s._guard_on_duty(watch) and watch.cell==POST and watch.state=="idle" and watch.nutrition<.183 and watch.tools.has("freezer"))
	assert(s.group_food_state(0)=="busy" and s.may_offer_food(0),"only a deliberate single-miner order can release this guard")
	var count:=[s.crystals,s.ore,s.delivered_crystals];var first:int=s.elapsed_ticks
	if not "cold" in OS.get_cmdline_user_args():
		# Four recently fed people share a station bay, where the model
		# obscures most actors. Move a real miner out via an ordinary task,
		# then cancel the cut at its face before drawing the selection.
		var rock:=Vector2i(7,6)
		g.world.focus_cell(rock,8.,-.7);g.world.render(s,0.);cell(rock,KEY_1)
		clock_until("worker comes out to the eastern side of the guard",func():return s.workers.any(func(w):return w.state=="digging" and w.target==rock and w.progress>0.),22.)
		var partner:int=s.workers.find_custom(func(w):return w.state=="digging" and w.target==rock)
		assert(partner>0);g.world.focus_cell(rock,8.,-.7);g.world.render(s,0.);cell(rock,KEY_1)
		assert(s.workers[partner].state=="idle" and watch.cell==POST and s._guard_on_duty(watch))
		var group:=drag_group([0,partner],-1);assert(0 in group and partner in group)
		first=s.elapsed_ticks;count=[s.crystals,s.ore,s.delivered_crystals]
		var roster:Array=[];for i in group:
			if s.group_food_state(i)=="ready" and s.can_feed_worker(i):roster.append(i)
		assert(not roster.is_empty() and 0 not in roster and g.hud._food_action.is_visible_in_tree() and not g.hud._food_action.disabled)
		assert(g._group_meal_ready==roster.size() and g.hud._food_action.tooltip_text.contains("Заняты"))
		var before:Array=s.workers.duplicate(true);input_click(g.hud._food_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(s.elapsed_ticks==first and s.workers[0]==before[0] and s._guard_on_duty(watch) and s.defense_alert_active)
		for i in s.workers.size():
			if i in roster:assert(s.workers[i].state=="feeding" and s.workers[i].target==AIR)
			else:assert(s.workers[i]==before[i])
		assert(g.hud._food_action.disabled and g._group_meal_ready==0)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[0]==watch and roster.all(func(i):return slot.state.workers[i].state=="feeding"))
		print("M13_GROUP_GUARD_F5_OK roster=",roster," of ",group,"; hungry armed leader ",watch.nutrition," stays at ",POST," alert/stocks/tick fixed");quit();return
	var already_eating:Array=[];var others:Dictionary={}
	for i in range(1,s.workers.size()):
		if s.workers[i].state=="feeding":already_eating.append(i)
		else:others[i]=s.workers[i].nutrition
	assert(1 in already_eating and not others.is_empty())
	clock_until("selected and previously serving workers eat while post remains manned",func():return already_eating.all(func(i):return s.workers[i].state=="idle" and s.workers[i].nutrition>.98),16.)
	for i in others:assert(s.workers[i].state=="idle" and s.workers[i].nutrition<=others[i])
	assert(s._guard_on_duty(watch) and watch.state=="idle" and watch.cell==POST and watch.nutrition<.183)
	assert([s.crystals,s.ore,s.delivered_crystals]==count and s.defense_alert_active)
	# Individual feeding is still an explicit override. No group action
	# silently cleared the guard order or changed a setting.
	assert(select_worker(0) and g.hud._food_action.is_visible_in_tree() and not g.hud._food_action.disabled)
	input_click(g.hud._food_action.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(watch.state=="feeding" and watch.target==AIR and s.defense_alert_active)
	clock_until("named defender's own explicit meal",func():return watch.state=="idle" and watch.nutrition>=.995,25.)
	assert(watch.tools.has("freezer") and s.defense_alert_active and s.oxygen_remaining>0.)
	print("M13_GROUP_GUARD_COLD_OK only personal order releases the armed defender after the group ate, food=",watch.nutrition," air=",s.oxygen_remaining);quit()
