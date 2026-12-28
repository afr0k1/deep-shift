extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const MIXED:=Vector2i(4,1)

func _initialize()->void:
	var sim=Sim.new()
	sim.load_mission({"rows":["B......",".W.....","......."],"goal":99,"ore":12,"collect_piles":true,"auto_collect":false,"initial_piles":[{"cell":MIXED,"ore":1,"crystal":0}]})
	assert(sim.expedition_ore_delivered()==0 and sim.expedition_buildings_completed()==0)
	# This is the exact physical return helper used by interrupted repairs.
	# Mixed pile: two returned ore and one untouched ore.
	sim._drop_shore_ore(MIXED,2)
	assert(sim.piles[MIXED].ore==3 and sim.expedition_economy_history.return_piles[MIXED]==2)
	sim.action_at(MIXED,"collect")
	for i in 1000:
		sim.advance(1./30.)
		if sim.workers[0].cargo=="ore":break
	assert(sim.workers[0].cargo=="ore" and sim.expedition_economy_history.return_cargo=={"0":1} and sim.expedition_ore_delivered()==0)
	var snap:=Save.capture("economy-fixture",sim)
	var other:=Sim.new()
	assert(Save.restore(other,snap) and other.expedition_economy_history==sim.expedition_economy_history)
	# Drop this actual carried return unit onto the ground; provenance
	# follows the resource, including a cold save before pickup.
	assert(sim.request_drop_miner_cargo(0))
	assert(sim.expedition_economy_history.return_cargo.is_empty() and sim.expedition_ore_delivered()==0)
	assert(sim.expedition_economy_history.return_piles.values().reduce(func(a,b):return a+b,0)==2)
	assert(Save.restore(other,Save.capture("economy-fixture",sim)))
	for point in other.piles.keys():other.action_at(point,"collect")
	other.advance(35.)
	assert(other.ore==15 and other.expedition_ore_delivered()==1 and other.expedition_economy_history.return_piles.is_empty() and other.expedition_economy_history.return_cargo.is_empty())
	var bad:=snap.duplicate(true);bad.state.expedition_economy_history.ore=-1
	assert(not Save.restore(other,bad))
	bad=snap.duplicate(true);bad.state.expedition_economy_history.builds={"road":1}
	assert(not Save.restore(other,bad))
	bad=snap.duplicate(true);bad.state.expedition_economy_history.return_piles[MIXED]=99
	assert(not Save.restore(other,bad))
	bad=snap.duplicate(true);bad.state.expedition_economy_history.return_cargo["0"]=2
	assert(not Save.restore(other,bad))
	bad=snap.duplicate(true);bad.state.expedition_economy_history.return_cargo["01"]=1
	assert(not Save.restore(other,bad))
	bad=snap.duplicate(true);bad.state.expedition_economy_history["score"]=100
	assert(not Save.restore(other,bad))
	var legacy:=snap.duplicate(true);legacy.state.erase("expedition_economy_history")
	assert(Save.restore(other,legacy) and other.expedition_walls_opened()==0 and other.expedition_ore_delivered()==-1 and other.expedition_buildings_completed()==-1)
	# Real ordinary play after legacy continue cannot fabricate a total.
	other.advance(30.)
	assert(other.expedition_ore_delivered()==-1)
	# A controlled far-shore road order physically takes marked ore off
	# the ground without a warehouse receipt. Actual cancel drops it again.
	sim.load_mission({"rows":["B......",".W.....","......."],"goal":99,"collect_piles":true,"auto_collect":false})
	sim.fog_enabled=true
	for p in sim.cells:sim.revealed[p]=true
	var road:=Vector2i(4,2)
	sim._drop_shore_ore(MIXED,2)
	sim.construction_sites[road]={"kind":"road","shore_road":true,"ore":2,"crystals":0,"total":2,"delivered":0}
	assert(sim._dispatch_shore_road(road))
	for i in 450:
		sim.advance(1./30.)
		if sim.workers[0].cargo=="ore":break
	assert(sim.workers[0].cargo=="ore" and sim.expedition_economy_history.return_piles[MIXED]==1)
	assert(sim.expedition_ore_delivered()==0)
	sim._cancel_site(road)
	assert(not sim.construction_sites.has(road) and sim.expedition_economy_history.return_piles.values().reduce(func(a,b):return a+b,0)==2)
	assert(Save.restore(other,Save.capture("economy-fixture",sim)))
	# Exercise the same erosion branch as the authored M24 lava pocket:
	# controlled placement of return ore on a lane actually submerged.
	var rows:Array=[]
	for y in 17:rows.append(".".repeat(26))
	rows[0]="BW"+".".repeat(24)
	rows[14]=".".repeat(23)+"LE."
	sim.load_mission({"rows":rows,"goal":99,"collect_piles":true,"auto_collect":false,"erosion_seconds":1.0})
	var drowned:=Vector2i(24,14)
	sim.resource_priority["lava_pocket_seam"]=Sim.LAVA_POCKET_CAP
	sim._drop_shore_ore(drowned,2)
	for i in 31:sim._tick_erosion()
	assert(sim.cells[drowned]=="lava" and not sim.piles.has(drowned) and not sim.expedition_economy_history.return_piles.has(drowned))
	assert(sim.expedition_ore_delivered()==0)
	print("EXPEDITION_ECONOMY_FIXTURE_OK mixed 2 returned +1 new ore, physically dropped and picked up across save/restore, depot total +3 but history +1, legacy unknown, invalid schema rejected, shore cancel and actual ore submergence")
	quit()
