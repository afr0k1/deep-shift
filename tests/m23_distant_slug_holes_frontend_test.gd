extends "res://tests/m23_life_support_frontend_test.gd"

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m23" and s.resource_priority.get("basics_five_holes",false) and s.active_worker_count()==9 and s.crystals>10 and s.crystals<=20 and s.oxygen_remaining<30. and not s.failed)
	var known:Array=s.stock_slug.dens.filter(func(c):return s.revealed.has(c))
	assert(known==[DEN] and s.stock_slug.dens.size()==5 and not s.revealed.has(Vector2i(26,9)) and not s.revealed.has(Vector2i(20,16)),str(known))
	assert(s.monsters.all(func(m):return m.kind!="slug"))
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("разных разведанных нор"));key(KEY_F4)
	var state:Dictionary=s.stock_slug.duplicate(true);steps(30);assert(s.stock_slug==state and s.oxygen_remaining<30.)
	await power_air(true)
	clock_until("oxygen actually recovers before the first eligible wave",func():return s.oxygen_remaining>=30.,180.)
	assert(s.oxygen_remaining>=30. and not s.failed and s.stock_slug.dens.filter(func(c):return s.revealed.has(c))==known)
	step_until_slug(s);assert(s.monsters.filter(func(m):return m.kind=="slug" and m.state!="gone").size()==1)
	for i in 490:
		steps(1)
		var active:Array=s.monsters.filter(func(m):return m.kind=="slug" and m.state!="gone")
		assert(active.size()<=1 and active.all(func(m):return m.den==DEN and s.revealed.has(m.cell)))
	assert(s.stock_slug.dens.filter(func(c):return s.revealed.has(c))==known and not s.failed)
	print("M23_FIVE_HOLES_ONE_SURVEYED_LOW_STOCK_ONE_REAL_ACTOR ",[s.crystals,known,s.oxygen_remaining,s.monsters.size(),s.elapsed_ticks]);quit()
