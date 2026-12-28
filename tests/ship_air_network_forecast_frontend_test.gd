extends "res://tests/m21_air_port_capacity_frontend_test.gd"

func projected(expected:String):
	var s=g.sim;var state:=[s.elapsed_ticks,s.workers.duplicate(true),s.revealed.duplicate(true),s.pending_reinforcement.duplicate(true),s.oxygen_remaining,s.crystals,s.ore]
	var body:String=g._reinforcement_forecast()
	if expected=="":
		assert(not body.contains("После прибытия:"),body)
	else:assert(body.contains(expected),str([body,expected]))
	key(KEY_F4);assert(g.pause_menu.reading_brief)
	if expected=="":assert(not g.pause_menu._brief_text.text.contains("После прибытия:"))
	else:assert(g.pause_menu._brief_text.text.contains(expected))
	key(KEY_F4)
	var b:Button=g.hud._main_recruit_button
	if b.is_visible_in_tree():
		var txt:=b.get_tooltip().replace("\n"," ")
		if expected=="":assert(not txt.contains("После прибытия:"))
		else:assert(txt.contains(expected),str([txt,expected]))
	assert(state==[s.elapsed_ticks,s.workers,s.revealed,s.pending_reinforcement,s.oxygen_remaining,s.crystals,s.ore])
	print("AIR_NETWORK_FORECAST ",[g.current_id,s.active_worker_count(),s.oxygen_remaining,s.oxygen_rate(),expected])
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	if "legacy" in a or "limit" in a:
		assert(g.current_id=="m15")
		if "limit" in a:assert(s.active_worker_count()==10 and s.reinforcement_capacity()==10 and g.hud._main_recruit_button.disabled)
		else:assert(not s.reinforcements_enabled and not g.hud._main_recruit_button.is_visible_in_tree())
		projected("");print("SHIP_FORECAST_NO_IMPOSSIBLE_ARRIVAL ",a);quit();return
	assert(g.current_id=="m21" and not s.finished and s.oxygen_remaining>=0.)
	if "fresh" in a:
		assert(s.active_worker_count()==7 and not s.structures[AIR].powered)
		projected("После прибытия: 7 → 8 чел., воздух −1 → −1,14")
		point(GAP,KEY_1);clock_until("shovellers clear real broken network gap",func():return s.cells[GAP]=="floor",24.)
		var ore:int=s.ore;point(GAP,KEY_2)
		assert(s.roads.has(GAP) and s.ore==ore-1 and s.structures[AIR].powered and s.structures[PORT].powered and s.oxygen_remaining<80.)
		projected("После прибытия: 7 → 8 чел., воздух +0,43 → +0,29")
		key(KEY_1);g._process(0.);if g.hud._main_recruit_button.disabled:await clear_exit()
		recruit();projected("После прибытия: 7 → 8 чел., воздух +0,43 → +0,29")
		assert(is_equal_approx(s.oxygen_rate(),3./7.) and s.active_worker_count()==7 and not s.pending_reinforcement.is_empty())
		key(KEY_F5);assert(Save.read_slot().state.pending_reinforcement==s.pending_reinforcement);print("POSITIVE_NETWORK_FORECAST_PENDING_F5");quit();return
	assert(s.active_worker_count()==7 and not s.pending_reinforcement.is_empty())
	var bank:=[s.ore,s.crystals];projected("После прибытия: 7 → 8 чел., воздух +0,43 → +0,29")
	clock_until("eighth miner arrives, reserve is still refilling",func():return s.active_worker_count()==8,8.)
	assert(is_equal_approx(s.oxygen_rate(),2./7.) and s.oxygen_remaining<80. and bank==[s.ore,s.crystals])
	projected("После прибытия: 8 → 9 чел., воздух +0,29 → +0,14")
	clock_until("full reserve actually clips production",func():return is_equal_approx(s.oxygen_remaining,s.oxygen_capacity),24.)
	projected("После прибытия: 8 → 9 чел., воздух 0 → 0")
	assert(g._reinforcement_forecast().contains("запас полон"))
	print("SHIP_FORECAST_ACTUAL_RATE_AND_FULL_CAP_OK ",[s.oxygen_rate(),s.oxygen_remaining,s.ore,s.crystals]);quit()
