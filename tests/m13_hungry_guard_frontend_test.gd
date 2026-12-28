extends "res://tests/m13_recruit_air_frontend_test.gd"
const POST:=Vector2i(5,6)
func go():
	await setup();var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var w:Dictionary=g.sim.workers[0]
	assert(g.current_id=="m13" and g.sim.structures[AIR].powered and g.sim.active_worker_count()==6)
	if "prep" in args:
		clock_until("first meal finishes",func():return w.state=="idle" and w.nutrition>=.995,5.)
		assert(select_worker(0));var b:Button=g.hud._miner_buttons["freezer"][0];assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("guard fetches defensive tool at the store",func():return w.tools.has("freezer") and w.state=="idle",20.)
		await step_aside(0,POST);b=g.hud._defense_button;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame;assert(g.sim._guard_on_duty(w))
		# The station's normal oxygen rate covers six. Leave the shift running
		# in real game time; do not write hunger, station, alert or worker state.
		var other_meal:=false
		for i in 900:
			g._process(.5)
			if g.sim.workers.slice(1).any(func(k):return k.state=="feeding"):other_meal=true
			if w.nutrition<.183:break
		assert(other_meal and w.nutrition>.18 and w.nutrition<.183 and w.cell==POST and w.state=="idle" and not g.sim.finished and not g.sim.failed and g.sim.oxygen_remaining==165.)
		key(KEY_F5);assert(Save.read_slot().state.workers[0].cell==POST)
		print("M13_GUARD_AT_MEAL_THRESHOLD real on-duty defender, others ate naturally, food=",w.nutrition," air=",g.sim.oxygen_remaining);quit();return
	assert(w.nutrition>.18 and w.nutrition<.183 and w.cell==POST and w.tools.has("freezer") and g.sim._guard_on_duty(w))
	if "before" in args:
		clock_until("automatic meal pulls defender off post",func():return w.state=="feeding" and Vector2(w.pos).distance_to(Vector2(POST))>.1,8.)
		assert(g.sim.defense_alert_active and w.target==AIR)
		print("M13_HUNGRY_GUARD_ABANDONED ",POST," -> ",w.pos);quit();return
	clock_until("natural food remains below threshold across multiple scheduling passes",func():return w.nutrition<=.166,10.)
	assert(w.state=="idle" and w.cell==POST and w.pos==Vector2(POST) and g.sim.defense_alert_active and g.sim.oxygen_remaining==165.)
	if "end-watch" in args:
		var b:Button=g.hud._defense_button;input_click(b.get_global_rect().get_center());await process_frame
		assert(not g.sim.defense_alert_active)
	else:
		assert(select_worker(0) and g.hud._food_action.is_visible_in_tree() and not g.hud._food_action.disabled)
		input_click(g.hud._food_action.get_global_rect().get_center());await process_frame
		assert(w.state=="feeding" and g.sim.defense_alert_active)
	clock_until("actual lunch beside the station after explicit release",func():return w.state=="feeding" and w.progress>.2,24.)
	assert((w.cell-AIR).length_squared()==1 and w.tools.has("freezer") and w.cell!=POST)
	clock_until("refed defender still qualified and armed",func():return w.state=="idle" and w.nutrition>=.995,4.)
	print("M13_HUNGRY_GUARD_ACTUAL_OK ",args," explicit meal or alarm off; still armed, reserve=",g.sim.oxygen_remaining);quit()
