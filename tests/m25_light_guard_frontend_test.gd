extends "res://tests/m25_eastern_rock_patrol_frontend_test.gd"
# A real fresh deployment: three ordinary workers pick up different one-use
# fantasy light tools, stand at visible northern approaches, and protect the
# same genuine loose-pile supply with and without the normal alarm.
const LIGHT_POSTS:=[Vector2i(3,3),Vector2i(4,3),Vector2i(5,3)]
const HOME_PILES:=[Vector2i(3,6),Vector2i(5,6)]
const LIGHT_IDS:=[0,1,2]
var contacts:Array=[]
var losses:Array=[]

func setup_light_observers():
	g.sim.defense_light_contact.connect(func(w:int,m:int,at:Vector2i):contacts.append([g.sim.elapsed_ticks,w,m,at]))
	g.sim.crystal_lost.connect(func(at:Vector2i,bank:bool,stock:int):losses.append([g.sim.elapsed_ticks,at,bank,stock]))
func home_piles()->Array:
	return HOME_PILES.map(func(p):return int(g.sim.piles.get(p,{}).get("crystal",0)))
func save_light()->void:
	key(KEY_F5);var save:=Save.read_slot();var s=g.sim
	assert(save.mission_id=="m25" and save.state.elapsed_ticks==s.elapsed_ticks)
	assert(save.state.workers==s.workers and save.state.monsters==s.monsters and save.state.piles==s.piles)
func measure_light(label:String)->void:
	print("M25_LIGHT_",label," tick=",g.sim.elapsed_ticks," stock=",g.sim.crystals," deposits=",g.sim.delivered_crystals," home=",home_piles()," contacts=",contacts," losses=",losses," creatures=",g.sim.monsters.map(func(m):return [m.den,m.state,m.get("light_guard_dispersed_by",-1)]))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:await launch_row(24,true)
	else:
		var old:=Save.read_slot()
		assert(old.get("mission_id")=="m25")
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		assert(g.sim.elapsed_ticks==old.state.elapsed_ticks and g.sim.workers==old.state.workers and g.sim.monsters==old.state.monsters)
	g._process(0.);var s=g.sim
	assert(g.current_id=="m25" and s.light_guard_available() and s.goal==50 and not s.failed and not s.finished)
	setup_light_observers()
	if "fresh" in args:
		assert(not s.defense_alert_active and s.monsters.size()==3 and s.workers.size()==6 and s.crystals==4 and s.delivered_crystals==0 and home_piles()==[1,1])
		await auto(false)
		for i in LIGHT_IDS:
			foot_pick_153(i)
			var b:Button=g.hud._miner_buttons["light_guard"][0]
			assert(b.is_visible_in_tree() and not b.disabled)
			input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
			assert(s.workers[i].state=="fetching_tool" and s.workers[i].tool_pending=="light_guard" and not s.workers[i].tools.has("light_guard"))
		for i in 8:g._process(1./30.)
		assert(LIGHT_IDS.all(func(i):return not s.workers[i].tools.has("light_guard") and s.workers[i].state=="fetching_tool") and contacts.is_empty())
		save_light()
		measure_light("FETCH_IN_TRANSIT_F5");quit();return
	if "prepare" in args:
		assert(LIGHT_IDS.all(func(i):return s.workers[i].state=="fetching_tool" and s.workers[i].tool_pending=="light_guard"))
		clock_until("all three actual tools fetched",func():return LIGHT_IDS.all(func(i):return s.workers[i].state=="idle" and s.workers[i].tools==["drill","light_guard"]),45.)
		for j in LIGHT_IDS:
			foot_pick_153(j);var b:Button=g.hud._miner_buttons["light_guard"][0]
			assert(b.disabled and g.hud._belt_action.text.begins_with("2/2") and g.hud._miner_buttons["hammer"][0].disabled)
			assert(LIGHT_POSTS[j].distance_squared_to(HOME_DENS[j])==1 and s.cells[LIGHT_POSTS[j]]=="floor" and s.revealed.has(LIGHT_POSTS[j]))
			await foot_order_153(j,LIGHT_POSTS[j])
		clock_until("three separately equipped stationary foot guards occupy actual visible posts",func():return LIGHT_IDS.all(func(i):return s.workers[i].cell==LIGHT_POSTS[i] and s.workers[i].state=="idle"),45.)
		assert(s.monsters.all(func(m):return m.state=="warning") and contacts.is_empty() and losses.is_empty() and not s.defense_alert_active and home_piles()==[1,1])
		save_light();measure_light("COMMON_ARMED_BEFORE_ALERT_F5");quit();return
	if "on" in args or "off" in args:
		assert(not s.defense_alert_active and s.monsters.all(func(m):return m.state=="warning") and LIGHT_IDS.all(func(i):return s.workers[i].cell==LIGHT_POSTS[i] and s.workers[i].tools.has("light_guard")))
		assert(home_piles()==[1,1] and s.crystals==4 and s.delivered_crystals==0)
		var initial_tick:int=s.elapsed_ticks;var initial_stock:int=s.crystals
		var enabled:bool="on" in args
		if enabled:await alert_153(true)
		var before:Array=s.monsters.duplicate(true);var before_workers:Array=s.workers.duplicate(true)
		key(KEY_SPACE)
		for i in 30:g._process(1./30.)
		assert(s.elapsed_ticks==initial_tick and s.monsters==before and s.workers==before_workers and contacts.is_empty())
		key(KEY_SPACE)
		clock_until("identical observation horizon",func():return s.elapsed_ticks>=1800,90.)
		assert(s.elapsed_ticks==1800 and s.crystals<=initial_stock and s.delivered_crystals==0 and s.monsters_repelled==0)
		if enabled:
			assert(contacts.size()==3 and s.monsters.all(func(m):return m.state=="gone") and LIGHT_IDS.all(func(i):return s.workers[i].get("light_guard_spent",false)))
			assert(contacts.map(func(c):return c[1]).count(0)==1 and contacts.map(func(c):return c[1]).count(1)==1 and contacts.map(func(c):return c[1]).count(2)==1)
			assert(contacts.all(func(c):return s.monsters[c[2]].get("light_guard_dispersed_by",-1)==c[1] and s.revealed.has(c[3])))
			assert(losses.is_empty() and home_piles()==[1,1] and s.crystals==initial_stock)
			measure_light("ON_PROTECTION")
			save_light()
			var good:=Save.read_slot();var bad:=good.duplicate(true);var hit:int=contacts[0][2]
			bad.state.monsters[hit].light_guard_dispersed_by=99;assert(Save._prepare(bad).is_empty())
			bad=good.duplicate(true);bad.state.workers[contacts[0][1]].erase("light_guard_spent");assert(Save._prepare(bad).is_empty())
			bad=good.duplicate(true);bad.state.resource_priority.erase("field_light_guard");assert(Save._prepare(bad).is_empty())
		else:
			assert(contacts.is_empty() and LIGHT_IDS.all(func(i):return not s.workers[i].get("light_guard_spent",false)))
			assert(losses.any(func(e):return e[1] in HOME_PILES and not e[2]) and home_piles()!=[1,1],str([losses,home_piles(),s.monsters]))
			measure_light("OFF_REAL_LOSS")
		quit();return
	assert("win" in args and s.monsters.all(func(m):return m.state=="gone") and LIGHT_IDS.all(func(i):return s.workers[i].get("light_guard_spent",false)))
	assert(s.defense_alert_active and home_piles()==[1,1] and s.delivered_crystals==0)
	for i in 40:g._process(1./30.)
	assert(contacts.is_empty() and losses.is_empty() and s.monsters_repelled==0)
	await alert_153(false);await auto(true)
	# Bank the safe starting and middle caverns before opening the far
	# reserve. All digs and collections use ordinary HUD world clicks.
	await point_lake(Vector2i(11,14),KEY_1)
	clock_until("open ordinary western-to-central path",func():return s.cells[Vector2i(11,14)] in ["floor","rubble"],60.)
	for wave in 145:
		if s.finished or s.failed:break
		var seams:Array=s.revealed.keys().filter(func(c):return c.x<23 and s.cells[c] in ["crystal","ore"] and not s.queued.has(c) and s._route(s.base,c,true)!=null)
		seams.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y))
		for c in seams.slice(0,maxi(0,7-s.queued.size())):await point_lake(c,KEY_1)
		for j in 100:g._process(1./30.);frame+=1
		if wave%15==0:print("M25_LIGHT_WEST_PROGRESS ",[wave,s.elapsed_ticks,s.crystals,s.delivered_crystals,seams.size()])
		if s.cells.keys().filter(func(c):return c.x<23 and s.cells[c]=="crystal").is_empty() and s.workers.all(func(w):return w.state=="idle") and s.piles.keys().all(func(c):return c.x>=23):break
	assert(s.crystals>=40 and not s.resource_priority.finale_cavern_patrol and not s.failed)
	# Three genuine protected home creatures may leave enough western
	# stock to satisfy the goal without risking the unvisited east patrol.
	if s.finished:
		assert(s.crystals>=50 and g.hud._victory.visible and g.hud._finale_epilogue.visible and contacts.is_empty() and losses.is_empty())
		measure_light("COLD_VICTORY_WEST_ONLY");quit();return
	await point_lake(Vector2i(23,14),KEY_1)
	clock_until("open lower access into real reserve",func():return s.cells[Vector2i(23,14)] in ["floor","rubble"],60.)
	# Existing geometry has the turn beyond this pocket. Open it only
	# when it is actually visible, then prioritise collected loose units.
	if s.cells.get(Vector2i(24,13))=="wall" and s.revealed.has(Vector2i(24,13)):
		await point_lake(Vector2i(24,13),KEY_1)
		clock_until("southern turning wall really opens",func():return s.resource_priority.finale_cavern_patrol,60.)
	for wave in 150:
		if s.finished or s.failed:break
		var seams:Array=s.revealed.keys().filter(func(c):return s.cells[c] in ["crystal","ore"] and not s.queued.has(c) and s._route(s.base,c,true)!=null)
		seams.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y))
		for c in seams.slice(0,maxi(0,7-s.queued.size())):await point_lake(c,KEY_1)
		for j in 100:g._process(1./30.);frame+=1
		if wave%15==0:print("M25_LIGHT_EAST_PROGRESS ",[wave,s.elapsed_ticks,s.crystals,s.delivered_crystals,seams.size()])
	assert(s.finished and not s.failed and s.crystals>=50 and g.hud._victory.visible and g.hud._finale_epilogue.visible and contacts.is_empty(),str([s.crystals,s.delivered_crystals,s.message]))
	measure_light("COLD_VICTORY");quit()
