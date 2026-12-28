extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const Game=preload("res://game/main.tscn")
const NEW={"m07":Vector2i(3,11),"m09":Sim.NONE,"m11":Sim.NONE,"m12":Vector2i(2,8),"m14":Vector2i(23,11),"m25":Vector2i(3,9)}
var logic

func _initialize()->void:
	call_deferred("_test")

func _survey(s)->void:
	var original=logic.sim
	logic.sim=s
	var starts:Array[Vector2i]=[]
	for w in s.workers:
		if w.state!="evacuated":starts.append(w.cell)
	logic._reveal_region(starts,["floor","base","rubble"],{})
	s.finish_expedition_opening_survey()
	logic.sim=original

func _load(s,data:Dictionary)->void:
	s.load_mission(data)
	s.fog_enabled=bool(data.get("fog",false))
	s.revealed.clear()
	s.start_expedition_area_history()
	_survey(s)

func _until(s,condition:Callable,limit:int)->void:
	for i in limit:
		if condition.call():return
		s.advance(1./30.)
		if i%10==0:_survey(s)
	_survey(s)
	assert(condition.call(),str([s.elapsed_ticks,s.message,s.workers,s.failed]))

func _escape_budget(s)->void:
	assert(not s.revealed.has(s.base) and s.crystals==0 and s.ore==5)
	# Real physical escape: all five miners receive normal movement orders
	# before the starting passage floods, then two actual drilling jobs.
	s.auto_collect=false
	for i in s.workers.size():s.request_move(i,Vector2i(7,7))
	_until(s,func():return s.workers.all(func(w):return w.cell==Vector2i(7,7) and w.state=="idle"),310)
	_until(s,func():return s.cells[Vector2i(2,10)]=="lava",310)
	assert(not s.revealed.has(s.base))
	for gate in [Vector2i(10,7),Vector2i(19,6)]:
		assert(s.revealed.has(gate))
		s.action_at(gate,"dig")
		_until(s,func():return s.cells[gate] in ["floor","rubble"],950)
		_survey(s)
	assert(s.revealed.has(s.base) and s._route(s.workers[0].cell,s.base,false,false,false,true)!=null)
	var i:int=s.workers.find_custom(func(w):return w.state=="idle" and s._route(w.cell,Vector2i(22,11),false,false,false,true)!=null)
	assert(i>=0)
	s.request_move(i,Vector2i(22,11))
	_until(s,func():return s.workers[i].cell==Vector2i(22,11) and s.workers[i].state=="idle",950)
	assert(s.resource_priority.passage_lava==2 and s.monsters.size()==2)
	# Actual near-worker wall and physical depot receipt; no minted budget.
	var options:Array=s.revealed.keys().filter(func(p):return s.cells.get(p)=="crystal" and s._route(s.workers[i].cell,p,true,false,false,true)!=null)
	options.sort_custom(func(a,b):return a.distance_squared_to(s.workers[i].cell)<b.distance_squared_to(s.workers[i].cell))
	assert(not options.is_empty())
	var deposit:Vector2i=options[0]
	s.action_at(deposit,"dig")
	_until(s,func():return s.piles.get(deposit,{}).get("crystal",0)>0,950)
	s.action_at(deposit,"collect")
	_until(s,func():return s.crystals==1,1400)
	assert(s.delivered_crystals==1 and not s.finished)
	print("M14_REAL_PRE_RETURN_ROUTE t=",s.elapsed_ticks," base=",s.base," near miner=",s.workers[i].cell," deposit=",deposit," stock=",s.crystals," gates=",s.resource_priority.passage_lava)

func _test()->void:
	logic=Game.instantiate()
	root.add_child(logic)
	await process_frame
	logic.set_process(false)
	var s=Sim.new();var other=Sim.new()
	for id in NEW:
		var data:Dictionary=Campaign.mission(id)
		var legacy:=data.duplicate(true);legacy.erase("field_building_return")
		_load(s,data)
		assert(s.field_building_return() and not s.classic_building_return() and s.structures.values().all(func(b):return not b.has("building_paid")),id)
		assert(Save.restore(other,Save.capture(id,s)),id)
		_load(other,legacy)
		assert(Save.restore(other,Save.capture(id,other)) and not other.field_building_return(),id)
		if NEW[id]==Sim.NONE:continue # Two separate native routes.
		s.auto_collect=false
		if id=="m14":_escape_budget(s)
		var loc:Vector2i=NEW[id]
		assert(s.revealed.has(loc) and s.building_return_value(s.base)==Vector2i.ZERO,id)
		var funds:=Vector2i(s.ore,s.crystals)
		var history:=[s.expedition_ore_delivered(),s.delivered_crystals,s.expedition_buildings_completed()]
		s.action_at(loc,"power_station")
		assert(s.structures.has(loc) and s.building_return_value(loc)==Vector2i(2,1),str([id,s.message,loc]))
		assert(Vector2i(s.ore,s.crystals)==funds-Vector2i(2,1),id)
		var snap:=Save.capture(id,s)
		assert(Save.restore(other,snap) and other.building_return_value(loc)==Vector2i(2,1),id)
		for kind in ["missing","wrong_type","wrong_paid","wrong_goal"]:
			var bad:=snap.duplicate(true)
			match kind:
				"missing":bad.state.resource_priority.erase("field_building_return")
				"wrong_type":bad.state.resource_priority.field_building_return=1
				"wrong_paid":bad.state.structures[loc].building_paid=Vector2i(4,1)
				"wrong_goal":bad.state.goal+=1
			assert(not Save.restore(Sim.new(),bad),str([id,kind]))
		assert(other.request_return_building(loc),str([id,other.message]))
		assert(not other.structures.has(loc) and other.piles[loc]=={"ore":2,"crystal":1,"return_crystal":1},id)
		assert(Vector2i(other.ore,other.crystals)==funds-Vector2i(2,1),id)
		assert(other.expedition_ore_delivered()==history[0] and other.delivered_crystals==history[1] and other.expedition_buildings_completed()==history[2]+1,id)
		assert(other.expedition_economy_history.return_piles.get(loc)==2,id)
		assert(Save.restore(s,Save.capture(id,other)) and not s.request_return_building(loc),id)
		# Same budget, same order on genuinely pre-feature scenario.
		_load(s,legacy);s.auto_collect=false
		if id=="m14":_escape_budget(s)
		s.action_at(loc,"power_station")
		assert(s.structures.has(loc) and s.building_return_value(loc)==Vector2i.ZERO and not s.request_return_building(loc),str([id,s.message]))
		assert(Save.restore(other,Save.capture(id,s)) and not other.field_building_return(),id)
		print("REMAINING_RETURN_MISSION_OK ",id," exact 2+1 paid/refunded ground, cold validation and legacy no return")
	print("REMAINING_RETURN_FIXTURE_OK six fresh tags and four actual purchase/return routes; no fabricated map, money, or receipt")
	logic.queue_free()
	await process_frame
	quit()
