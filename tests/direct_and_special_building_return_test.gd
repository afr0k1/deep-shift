extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const Game=preload("res://game/main.tscn")
const NEW={"m06":Vector2i(1,4),"m19":Vector2i(3,9),"m21":Vector2i(2,7)}
var logic
func _initialize()->void:
	call_deferred("_test")

func _survey(s)->void:
	var original=logic.sim
	logic.sim=s
	var starts:Array[Vector2i]=[]
	for w in s.workers:starts.append(w.cell)
	logic._reveal_region(starts,["floor","base","rubble"],{})
	s.finish_expedition_opening_survey()
	logic.sim=original

func _load(s,data:Dictionary)->void:
	s.load_mission(data);s.fog_enabled=true;s.revealed.clear();s.start_expedition_area_history();_survey(s)

func _until(s,condition:Callable,limit:int)->void:
	for i in limit:
		if condition.call():return
		s.advance(1./30.)
		if i%10==0:_survey(s)
	assert(condition.call(),str([s.message,s.elapsed_ticks,s.workers]))

func _vacate(s,loc:Vector2i,to:Vector2i)->void:
	for i in s.workers.size():
		if s.workers[i].cell!=loc:continue
		s.request_move(i,to)
		_until(s,func():return s.workers[i].cell==to and s.workers[i].state=="idle",800)

func _prepare(s,id:String)->void:
	s.auto_collect=false
	if id=="m06":
		s.auto_collect=true
		_until(s,func():return s.ore==20 and s.crystals==2 and s.workers.all(func(w):return w.state=="idle"),5000)
		s.auto_collect=false
	elif id=="m21":
		var gap:=Vector2i(2,8)
		assert(not s.structures[Vector2i(1,8)].powered and s.rubble_depth[gap]==2)
		s.action_at(gap,"dig")
		_until(s,func():return s.cells[gap]=="floor",850)
		_vacate(s,gap,Vector2i(1,10))
		s.action_at(gap,"road")
		assert(s.roads[gap] and s.structures[Vector2i(1,8)].powered and s.structures[Vector2i(1,9)].powered)
		assert(s.workers.any(func(w):return w.tools.has("shovel")))

func _purchase(s,id:String,loc:Vector2i)->Vector2i:
	if id=="m19":_vacate(s,loc,Vector2i(5,9))
	var bank:=Vector2i(s.ore,s.crystals)
	var kind:="support_station" if id=="m06" else "teleport_pad"
	assert(s.revealed.has(loc))
	s.action_at(loc,kind)
	if id=="m06":
		assert(s.construction_sites.has(loc) and not s.construction_sites[loc].has("field_bill") and s.building_return_value(loc)==Vector2i.ZERO)
		_until(s,func():return s.structures.get(loc,{}).get("powered",false),2200)
		_vacate(s,loc,Vector2i(2,5))
	assert(s.structures.has(loc) and Vector2i(s.ore,s.crystals)==bank-Vector2i(2,1),str([id,s.message,s.ore,s.crystals,bank]))
	return bank

func _test()->void:
	logic=Game.instantiate();root.add_child(logic);await process_frame;logic.set_process(false)
	# The terminal receipt guard is independent of mere requested recipe.
	# No field bill outside the actual terminal physical placement qualifies.
	var full:={"ore":2,"crystals":1,"delivered":3,"total":3,"field_bill":{"bank":Vector2i.ZERO,"ground":{},"placed":Vector2i(2,1),"stored_crystal":false}}
	assert(Sim.completed_field_bill_matches("support_station",full))
	full.field_bill.stored_crystal=true;assert(Sim.completed_field_bill_matches("support_station",full))
	for fault in ["bank","ground","placed","delivered","type","studs","size","numeric_type","vector_type"]:
		var bad:=full.duplicate(true)
		match fault:
			"bank":bad.field_bill.bank=Vector2i(1,0)
			"ground":bad.field_bill.ground={Vector2i(3,3):Vector2i(1,0)}
			"placed":bad.field_bill.placed=Vector2i(1,1)
			"delivered":bad.delivered=2
			"type":bad.field_bill.stored_crystal=1
			"studs":bad.studs=1
			"size":bad.field_bill.extra=true
			"numeric_type":bad.delivered=3.0
			"vector_type":bad.field_bill.bank=Vector2.ZERO
		assert(not Sim.completed_field_bill_matches("support_station",bad),fault)
	assert(not Sim.completed_field_bill_matches("power_station",full))
	var s=Sim.new();var other=Sim.new()
	for id in NEW:
		var data:Dictionary=Campaign.mission(id)
		var prior:=data.duplicate(true);prior.erase("field_building_return")
		_load(s,data)
		assert(is_same(s.resource_priority.get("field_building_return"),true) and Save.restore(other,Save.capture(id,s)),id)
		for anchor in data.initial_structures:
			assert(s.building_return_value(anchor.cell)==Vector2i.ZERO,id)
			var fake:=Save.capture(id,s);fake.state.structures[anchor.cell].building_paid=Vector2i(2,1)
			assert(not Save.restore(other,fake),str([id,anchor]))
		_prepare(s,id)
		var loc:Vector2i=NEW[id]
		var funds:=_purchase(s,id,loc)
		assert(s.building_return_value(loc)==Vector2i(2,1),id)
		var snap:=Save.capture(id,s)
		assert(Save.restore(other,snap) and other.building_return_value(loc)==Vector2i(2,1),id)
		var false_tag:=snap.duplicate(true);false_tag.state.resource_priority.field_building_return=1
		assert(not Save.restore(Sim.new(),false_tag),id)
		var absent:=snap.duplicate(true);absent.state.resource_priority.erase("field_building_return")
		assert(not Save.restore(Sim.new(),absent),id)
		assert(other.request_return_building(loc),str([id,other.message]))
		assert(other.piles[loc]=={"ore":2,"crystal":1,"return_crystal":1} and Vector2i(other.ore,other.crystals)==funds-Vector2i(2,1),id)
		assert(Save.restore(s,Save.capture(id,other)) and not s.request_return_building(loc),id)
		# Prior M19/M21 partial policies remain: new pads not returnable;
		# a newly paid support still gets the original air-only receipt.
		_load(s,prior);_prepare(s,id);_purchase(s,id,loc)
		assert(not s.resource_priority.has("field_building_return") and s.building_return_value(loc)==Vector2i.ZERO and not s.request_return_building(loc),id)
		assert(Save.restore(other,Save.capture(id,s)) and not other.resource_priority.has("field_building_return"),id)
		if id!="m06":
			var air:=Vector2i(2,7) if id=="m19" else Vector2i(2,6)
			var before:=Vector2i(s.ore,s.crystals)
			s.action_at(air,"support_station")
			assert(s.structures.get(air,{}).get("powered",false) and s.building_return_value(air)==Vector2i(2,1) and Vector2i(s.ore,s.crystals)==before-Vector2i(2,1),str([id,s.message]))
			assert(Save.restore(other,Save.capture(id,s)) and other.request_return_building(air),str([id,other.message]))
			assert(other.piles[air].return_crystal==1 and not other.resource_priority.has("field_building_return"))
		print("DIRECT_SPECIAL_RETURN_FIXTURE ",id," actual new paid ", "support" if id=="m06" else "pad",", old partial rules and initial anchor schema unchanged")
	# Physically placed virgin EC in an *incomplete* cancelled field bill
	# remains first-time raw cargo, unlike the completed recycled structure.
	_load(s,Campaign.mission("m06"));s.auto_collect=false
	var site:=Vector2i(1,4)
	s.action_at(site,"support_station")
	assert(s.construction_sites[site].field_bill.bank==Vector2i.ZERO)
	_until(s,func():return s.construction_sites.has(site) and s.construction_sites[site].field_bill.placed.y==1,600)
	assert(s.construction_sites[site].field_bill.placed!=Vector2i(2,1) and not s.construction_sites[site].field_bill.stored_crystal)
	assert(s.building_return_value(site)==Vector2i.ZERO and s.expedition_buildings_completed()==0 and s.delivered_crystals==0)
	assert(s.cancel_construction(site) and s.piles[site].crystal==1 and not s.piles[site].has("return_crystal"))
	assert(Save.restore(other,Save.capture("m06",s)))
	other.action_at(site,"collect")
	_until(other,func():return other.crystals==1,800)
	assert(other.delivered_crystals==1 and other.expedition_buildings_completed()==0 and not other.structures.has(site))
	print("DIRECT_CANCEL_RAW_CRYSTAL_OK incomplete placed EC cancelled, physical first bank receipt counts as fresh")
	print("DIRECT_SPECIAL_RETURN_FIXTURE_OK terminal bill guard; three fresh exact capabilities; old bank/air receipt policy preserved")
	logic.queue_free();await process_frame;quit()
