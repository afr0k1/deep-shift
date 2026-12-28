extends "res://tests/m03_pickup_card_frontend_test.gd"
const FIRST:=Vector2i(4,7)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var fresh:bool="fresh" in OS.get_cmdline_user_args()
	if fresh:
		assert(not g.completed.has("m01"));await launch_row(0)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;assert(g.sim.workers==Save.read_slot().state.workers)
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m01")
	if fresh:
		await no_auto();await select_person(1)
		assert(not key_for("crystal").is_visible_in_tree() and not key_for("ore").is_visible_in_tree() and not s.revealed.has(s.base))
		await click_map(Vector2i(4,4));clock_until("discover actual Tool Store",func():return s.revealed.has(s.base),80.)
		await click_map(FIRST);clock_until("one actual loose crystal",func():return s.piles.has(FIRST) and s.workers.all(func(w):return w.state=="idle"),75.)
		var ids:Array=range(s.workers.size());ids.sort_custom(func(i,j):return s.workers[i].cell.distance_squared_to(FIRST)>s.workers[j].cell.distance_squared_to(FIRST))
		var i:int=ids.front();await select_person(i);await aim_person("crystal");field_pixel(FIRST,true)
		var w:Dictionary=s.workers[i];assert(w.pile_kind=="crystal" and w.get("personal_pickup",false))
		clock_until("walk toward visible field crystal",func():return w.pos.distance_to(Vector2(w.cell))>.16,5.);key(KEY_F5)
		assert(Save.read_slot().state.workers==s.workers and s.crystals==0 and s.piles[FIRST].crystal==1);print("M01_FIRST_PERSONAL_CARD_F5 worker=",i," pos=",w.pos);quit();return
	assert(not s.auto_collect and s.crystals==0 and not g.completed.has("m01"))
	var w:Dictionary=s.workers[s.workers.find_custom(func(v):return v.get("personal_pickup",false))]
	clock_until("first carried crystal drops at the spider",func():return s.piles.has(Vector2i(4,3)) and not s.piles.has(FIRST),60.)
	assert(s.crystals==0 and s.delivered_crystals==0 and not s.auto_collect)
	var other:int=s.workers.find_custom(func(v):return not is_same(v,w) and s.can_order_pickup(v))
	assert(other>=0);await select_person(other);await aim_person("crystal");field_pixel(Vector2i(4,3),true)
	clock_until("second selected miner recovers dropped crystal for first actual receipt",func():return s.crystals==1,60.)
	assert(s.delivered_crystals==1 and not s.piles.has(FIRST) and w.cargo=="")
	if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;assert(s.auto_collect)
	for c in [Vector2i(3,2),Vector2i(8,3),Vector2i(11,2)]:await click_map(c)
	clock_until("open real east gallery",func():return s.revealed.has(Vector2i(15,2)),190.)
	for c in [Vector2i(15,2),Vector2i(16,5),Vector2i(18,3)]:await click_map(c)
	clock_until("first-win campaign unlock",func():return s.finished and g.completed.has("m01"),510.)
	assert(s.crystals==5 and s.delivered_crystals==5);print("M01_PERSONAL_PICKUP_FOLLOWED_BY_TRUE_WIN t=",s.elapsed_ticks);quit()
