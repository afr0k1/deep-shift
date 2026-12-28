extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const Campaign=preload("res://missions/campaign.gd")
const FIRST:=Vector2i(3,2)
const SECOND:=Vector2i(4,2)

func place(w:Dictionary,p:Vector2i)->void:
	w.cell=p;w.pos=Vector2(p)

func _initialize()->void:
	var sim=Sim.new()
	var data:Dictionary=Campaign.mission("m25")
	sim.load_mission(data);sim.fog_enabled=true
	for p:Vector2i in sim.cells:
		if p.x<8 and p.y<12:sim.revealed[p]=true
	assert(sim.light_guard_available())
	var w:Dictionary=sim.workers[0]
	sim.request_tool(0,"light_guard")
	assert(w.state=="fetching_tool" and not w.tools.has("light_guard"))
	for n in 300:
		sim.advance(1./30.)
		if w.tools.has("light_guard"):break
	assert(w.tools.has("light_guard") and w.state=="idle" and not w.get("light_guard_spent",false))
	# Controlled positions and actual game states, not a native route.
	var first:Dictionary=sim.monsters[sim.monsters.find_custom(func(m):return m.den==FIRST)]
	var second:Dictionary=sim.monsters[sim.monsters.find_custom(func(m):return m.den==SECOND)]
	first.state="roaming";first.warning=0.
	second.state="roaming";second.warning=0.
	place(w,Vector2i(3,3))
	assert(not sim._try_light_guard(first))
	assert(sim.toggle_defense_alert())
	sim.revealed.erase(FIRST)
	assert(not sim._try_light_guard(first))
	sim.revealed[FIRST]=true
	place(w,Vector2i(4,3));assert(not sim._try_light_guard(first))
	place(w,Vector2i(3,3));sim.cells[FIRST]="wall"
	assert(not sim._try_light_guard(first));sim.cells[FIRST]="floor"
	w.stun=1.;assert(not sim._try_light_guard(first));w.stun=0.
	var events:Array=[];sim.defense_light_contact.connect(func(worker,monster,at):events.append([worker,monster,at]))
	var credit:=[sim.crystals,sim.ore,sim.delivered_crystals,sim.monsters_repelled]
	assert(sim._try_light_guard(first) and first.state=="gone" and first.light_guard_dispersed_by==0 and w.light_guard_spent)
	assert(events==[[0,sim.monsters.find(first),FIRST]] and credit==[sim.crystals,sim.ore,sim.delivered_crystals,sim.monsters_repelled])
	place(w,Vector2i(4,3));assert(not sim._try_light_guard(second) and second.state=="roaming" and events.size()==1)
	var slot:=Save.capture("m25",sim)
	assert(Save.restore(Sim.new(),slot))
	for problem in ["tag","spent","tool","marker","twice","gone"]:
		var broken:=slot.duplicate(true)
		var first_index:int=sim.monsters.find(first);var second_index:int=sim.monsters.find(second)
		match problem:
			"tag": broken.state.resource_priority.erase("field_light_guard")
			"spent": broken.state.workers[0].erase("light_guard_spent")
			"tool": broken.state.workers[0].tools.erase("light_guard")
			"marker": broken.state.monsters[first_index].erase("light_guard_dispersed_by")
			"twice": broken.state.monsters[second_index].state="gone";broken.state.monsters[second_index].light_guard_dispersed_by=0
			"gone": broken.state.monsters[first_index].state="roaming"
		assert(not Save.restore(Sim.new(),broken),problem)
	var old:=data.duplicate(true);old.erase("field_light_guard")
	sim.load_mission(old);sim.request_tool(0,"light_guard")
	assert(not sim.light_guard_available() and not sim.workers[0].tools.has("light_guard") and sim.workers[0].state!="fetching_tool")
	print("LIGHT_GUARD_GAME_RULE_OK physical pickup, disabled alarm/hidden/diagonal/wall/stun, one fictional pulse, no mineral/fence credit, invalid schema and legacy rejected")
	quit()
