extends "res://tests/m25_cavern_floor_cache_frontend_test.gd"
# There is an independent soft lower approach: merely opening its first tile
# must neither spawn the far group nor tell the player what the fog conceals.
const LOWER:=Vector2i(23,14)
const TURN:=Vector2i(24,13)
const LOCAL:=preload("res://missions/rocky_horror.gd").PATROL_DENS
func local_rocks()->Array:return g.sim.monsters.filter(func(m):return m.den in LOCAL)
func save_patrol():
	key(KEY_F5);var slot:=Save.read_slot();var s=g.sim
	assert(slot.get("mission_id")=="m25" and slot.state.elapsed_ticks==s.elapsed_ticks and slot.state.monsters==s.monsters and slot.state.workers==s.workers and slot.state.resource_priority==s.resource_priority and slot.state.piles==s.piles)
func report_patrol(known:bool):
	var before:int=g.sim.elapsed_ticks;key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("В дальней пещере замечены каменные монстры")==known)
	key(KEY_F4);assert(g.sim.elapsed_ticks==before)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(24,true)
	else:
		var old:=Save.read_slot();g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
		assert(g.sim.workers==old.state.workers and g.sim.monsters==old.state.monsters and g.sim.elapsed_ticks==old.state.elapsed_ticks)
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m25" and s.resource_priority.has("finale_cavern_patrol") and not s.finished and not s.failed and s.cells[MOUTH]=="hard_rock" and s.blast_count==0)
	if "fresh" in a:
		assert(not s.resource_priority.finale_cavern_patrol and local_rocks().is_empty() and s.monsters.size()==3);report_patrol(false)
		await auto(false)
		for p in [Vector2i(11,14),LOWER]:
			assert(s.revealed.has(p) and s.cells[p]=="wall",str([p,s.revealed.has(p)]))
			await point_lake(p,KEY_1);clock_until("native lower mouth "+str(p),func():return s.cells[p] in ["floor","rubble"],90.)
		assert(s.revealed.has(TURN) and not s.resource_priority.finale_cavern_patrol and local_rocks().is_empty() and LOCAL.all(func(p):return not s.revealed.has(p)) and FLOOR.all(func(p):return not s.revealed.has(p)))
		report_patrol(false);save_patrol();print("M25_FALSE_ALARM_FREE_LOWER_POCKET_F5 ",[s.elapsed_ticks,s.cells[LOWER],s.cells[TURN],s.monsters.size(),s.crystals,s.delivered_crystals]);quit();return
	if "explore" in a:
		assert(s.cells[LOWER] in ["floor","rubble"] and s.cells[TURN]=="wall" and not s.resource_priority.finale_cavern_patrol)
		var upper:int=s.monsters.size();var before:int=s.crystals
		await point_lake(TURN,KEY_1);clock_until("ordinary worker opens lower side into actual far reserve",func():return s.resource_priority.finale_cavern_patrol,65.)
		assert(s.cells[MOUTH]=="hard_rock" and s.cells[TURN] in ["rubble","floor"] and s.blast_count==0 and s.monsters.size()==upper+5 and s.crystals==before and LOCAL.all(func(p):return s.revealed.has(p)) and counts()==[2,3,2,3])
		assert(s.message.contains("патруль каменных монстров") and g._threat_notices.has("monster"))
		var rocks:=local_rocks();var origins:Array=rocks.map(func(m):return m.den)
		assert(rocks.size()==5 and LOCAL.all(func(p):return origins.count(p)==1) and rocks.all(func(m):return m.kind=="rock" and m.state=="roaming" and m.cell==m.den))
		report_patrol(true);save_patrol();print("M25_UNBLASTED_LOWER_ROUTE_EXPOSES_FIVE_DISTINCT_ROCKS ",[s.elapsed_ticks,origins,counts(),s.crystals,s.blast_count]);quit();return
	if "schema" in a:
		var genuine:=Save.read_slot();var source:=local_rocks();assert(source.size()==5 and counts()==[2,3,2,3])
		for issue in ["duplicate","missing","wrong_kind","false","no_tag","number","unseen","wall_actor"]:
			var v:=genuine.duplicate(true);var idx:int=v.state.monsters.find_custom(func(m):return m.den==LOCAL[0])
			assert(idx>=0)
			match issue:
				"duplicate":v.state.monsters[idx].den=LOCAL[1]
				"missing":v.state.monsters.remove_at(idx)
				"wrong_kind":v.state.monsters[idx].kind="lava"
				"false":v.state.resource_priority.finale_cavern_patrol=false
				"no_tag":v.state.resource_priority.erase("finale_cavern_patrol")
				"number":v.state.resource_priority.finale_cavern_patrol=1
				"unseen":v.state.revealed.erase(LOCAL[0])
				"wall_actor":v.state.monsters[idx].emerge_wall=Vector2i(8,3)
			assert(Save._prepare(v).is_empty(),issue)
		assert(not Save._prepare(genuine).is_empty() and Save.read_slot()==genuine);print("M25_CAVERN_EIGHT_FALSE_PATROL_COPIES_REFUSED");quit();return
	assert("watch" in a and s.resource_priority.finale_cavern_patrol and s.monsters.size()>=8 and counts()==[2,3,2,3])
	var tick:int=s.elapsed_ticks;var before:Array=local_rocks().duplicate(true);var lost:Array=[];var fn:=func(cell,stock,bank):lost.append([s.elapsed_ticks,cell,stock,bank])
	s.crystal_lost.connect(fn);key(KEY_SPACE)
	for f in 30:g._process(1./30.)
	assert(s.elapsed_ticks==tick and before==local_rocks() and lost.is_empty());key(KEY_SPACE)
	clock_until("local patrol physically reaches an actual loose crystal",func():return lost.any(func(e):return e[1] in FLOOR and is_same(e[2],false)),30.)
	var moving:=local_rocks().filter(func(m):return Vector2(m.den).distance_to(m.pos)>.01).size()
	assert(moving>=3 and lost.any(func(e):return e[1] in FLOOR and is_same(e[2],false)) and counts().reduce(func(x,y):return x+y)==9 and s.delivered_crystals==0 and s.crystals==4 and not s.failed and not s.finished and s.cells[MOUTH]=="hard_rock" and s.blast_count==0 and local_rocks().size()==5,str([moving,lost,counts(),s.crystals,s.delivered_crystals,s.monsters]))
	s.crystal_lost.disconnect(fn);save_patrol();print("M25_LOWER_FIVE_ROCKS_PHYSICAL_PILE_LOSS_NO_BANK_LOSS ",[s.elapsed_ticks,lost,moving,counts(),s.crystals]);quit()
