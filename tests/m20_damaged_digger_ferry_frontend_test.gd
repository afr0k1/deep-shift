extends "res://tests/m20_digger_rock_contact_frontend_test.gd"
# Supplement the actual loss/foot ending with an independent ferry ending.
const NEAR_SHORE:=Vector2i(22,14)
const FERRY_SPAWN:=Vector2i(23,14)
const WATER_END:=Vector2i(24,14)
const BEACH:=Vector2i(25,14)
func boat_order(dest:Vector2i):
	pick(1);var sent:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(dest,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(dest)
		if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
		right_click(at);await process_frame
		if g.sim.workers[1].state!="idle" or not g.sim.workers[1].has("carrier_passenger"):sent=true;break
	assert(sent,str([dest,g.sim.workers[1].state,g.sim.message]))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args();var slot:=Save.read_slot()
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[0]
	assert(g.current_id=="m20" and s.elapsed_ticks==slot.state.elapsed_ticks and s.monsters==slot.state.monsters and w==slot.state.workers[0] and w.vehicle=="small_digger" and not s.failed and not s.finished and s.crystals==0 and s.delivered_crystals==0)
	if "old" in a:
		assert(not s.resource_priority.has("gauntlet_rock_chassis") and w.pos==s.monsters[0].pos and not w.has("gauntlet_hull_integrity"))
		var tick:int=s.elapsed_ticks
		for i in 45:g._process(1./30.)
		assert(s.elapsed_ticks>tick+25 and w.pos==s.monsters[0].pos and not w.has("gauntlet_hull_integrity") and not w.has("gauntlet_strike_ticks"));save_152()
		print("M20_OLD_COLD_SAME_ROCK_SAME_HULL_NO_DAMAGE ",[tick,s.elapsed_ticks,w.cell]);quit();return
	assert(s.resource_priority.get("gauntlet_rock_chassis",false))
	if "approach" in a:
		assert(w.cell==SAFE_WEST and not w.has("gauntlet_hull_integrity"))
		await drive_152(DEN)
		clock_until("natural rock windup before first hit",func():return w.get("gauntlet_strike_ticks",0)>=5,4.)
		assert(w.get("gauntlet_strike_ticks",0) in range(5,11) and not w.has("gauntlet_hull_integrity"));var count:int=w.gauntlet_strike_ticks;var ticks:int=s.elapsed_ticks
		key(KEY_SPACE)
		for i in 45:g._process(1./30.)
		assert(w.gauntlet_strike_ticks==count and s.elapsed_ticks==ticks);key(KEY_SPACE)
		save_152();print("M20_ROCK_PAUSED_AND_SAVED_REAL_WINDUP ",[s.elapsed_ticks,count,w.cell]);quit();return
	if "schema" in a:
		assert(w.has("gauntlet_strike_ticks"));var cases:=0
		for edit in ["absent","false","lost","lost_type","hp_type","hp_zero","hp_nonstep","hp_full","tick_zero","tick_end","tick_type","wrong_hull","wrong_den","distant"]:
			var v:=slot.duplicate(true);var q:Dictionary=v.state.workers[0]
			match edit:
				"absent":v.state.resource_priority.erase("gauntlet_rock_chassis")
				"false":v.state.resource_priority.gauntlet_rock_chassis=false
				"lost":v.state.resource_priority.gauntlet_digger_lost=true
				"lost_type":v.state.resource_priority.gauntlet_digger_lost=1
				"hp_type":q.gauntlet_hull_integrity="90"
				"hp_zero":q.gauntlet_hull_integrity=0
				"hp_nonstep":q.gauntlet_hull_integrity=89
				"hp_full":q.gauntlet_hull_integrity=100
				"tick_zero":q.gauntlet_strike_ticks=0
				"tick_end":q.gauntlet_strike_ticks=12
				"tick_type":q.gauntlet_strike_ticks=true
				"wrong_hull":q.vehicle="hover_scout"
				"wrong_den":v.state.monsters[0].den=Vector2i(17,6)
				"distant":v.state.monsters[0].pos=Vector2(20,6)
			assert(Save._prepare(v).is_empty(),edit);cases+=1
		assert(cases==14 and not Save._prepare(slot).is_empty() and Save.read_slot()==slot);print("M20_ROCK_SCHEMA_REJECTS_COPIES_AND_PRESERVES_REAL_SLOT ",cases);quit();return
	if "hit" in a:
		var old:int=s.elapsed_ticks;var wind:int=w.gauntlet_strike_ticks
		clock_until("same saved windup reaches physical first hit",func():return w.get("gauntlet_hull_integrity",100)<100,4.)
		assert(w.gauntlet_hull_integrity==90 and s.elapsed_ticks-old==12-wind)
		await drive_152(SAFE_EAST);assert(w.gauntlet_hull_integrity==90 and not w.has("gauntlet_strike_ticks"))
		save_152();print("M20_WOUNDED_DIGGER_ESCAPED_ROCK ",[s.elapsed_ticks,w.cell,s.oxygen_remaining]);quit();return
	if "shore" in a:
		assert(w.cell==SAFE_EAST and w.gauntlet_hull_integrity==90 and s.cells[WEST_GATE]=="wall")
		await point_lake(WEST_GATE,KEY_1);clock_until("wounded Digger opens western wharf entrance",func():return s.cells[WEST_GATE] in ["floor","rubble"],50.)
		await drive_152(NEAR_SHORE);assert(s.workers.size()==2 and s.workers[1].vehicle=="cargo_carrier" and s.workers[1].cell==FERRY_SPAWN)
		pick(1);var load_btn:Button=g.hud._carrier_load;assert(load_btn.is_visible_in_tree() and not load_btn.disabled)
		input_click(load_btn.get_global_rect().get_center());await process_frame
		assert(w.state=="carrier_stowed" and w.gauntlet_hull_integrity==90 and s.workers[1].carrier_passenger==0)
		await boat_order(WATER_END)
		clock_until("real wounded hull travels on the carrier deck",func():return s.workers[1].pos.distance_to(Vector2(FERRY_SPAWN))>.12,5.)
		assert(w.state=="carrier_stowed" and w.pos==s.workers[1].pos and w.gauntlet_hull_integrity==90 and not w.has("gauntlet_strike_ticks"))
		save_152();print("M20_DAMAGED_DIGGING_RIG_COLD_MOVING_FERRY ",[s.elapsed_ticks,w.pos,w.gauntlet_hull_integrity,s.oxygen_remaining]);quit();return
	assert("land" in a and w.state=="carrier_stowed" and w.gauntlet_hull_integrity==90)
	clock_until("loaded carrier reaches surveyed opposite shore",func():return s.workers[1].cell==WATER_END and s.workers[1].state=="idle",10.)
	var malformed:=slot.duplicate(true);malformed.state.workers[0].gauntlet_strike_ticks=2;assert(Save._prepare(malformed).is_empty())
	await boat_order(BEACH)
	assert(w.state=="idle" and w.cell==BEACH and w.gauntlet_hull_integrity==90 and not s.workers[1].has("carrier_passenger") and not s.finished and s.crystals==0 and s.delivered_crystals==0)
	save_152();print("M20_DAMAGED_DIGGING_RIG_UNLOADED_SAME_HP ",[s.elapsed_ticks,w.cell,w.gauntlet_hull_integrity,s.oxygen_remaining]);quit()
