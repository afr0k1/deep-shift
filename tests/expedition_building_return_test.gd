extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const Game=preload("res://game/main.tscn")
var logic
const ENABLED={"m13":Vector2i(2,8),"m15":Vector2i(2,7),"m17":Vector2i(3,7),"m18":Vector2i.ZERO,"m22":Vector2i(3,9)}

func _load(sim,data:Dictionary)->void:
	sim.load_mission(data)
	sim.fog_enabled=bool(data.get("fog",false))
	sim.revealed.clear()
	sim.start_expedition_area_history()

# This is the game's actual dry-flood routine using the real starter crew,
# without needing to create a visible scene or changing the initial roster.
func _survey(sim)->void:
	var original=logic.sim
	logic.sim=sim
	var starts:Array[Vector2i]=[]
	for w in sim.workers:starts.append(w.cell)
	logic._reveal_region(starts,["floor","base","rubble"],{})
	sim.finish_expedition_opening_survey()
	logic.sim=original

func _initialize()->void:
	call_deferred("_test")

func _test()->void:
	logic=Game.instantiate()
	root.add_child(logic)
	await process_frame
	logic.set_process(false)
	var sim=Sim.new()
	var restored=Sim.new()
	for id in ENABLED:
		var data:Dictionary=Campaign.mission(id)
		_load(sim,data)
		assert(sim.field_building_return() and not sim.classic_building_return(),id)
		assert(sim.structures.values().all(func(b):return not b.has("building_paid")),id)
		assert(Save.restore(restored,Save.capture(id,sim)),id)
		var legacy:Dictionary=data.duplicate(true)
		legacy.erase("field_building_return")
		_load(restored,legacy)
		assert(not restored.field_building_return() and Save.restore(restored,Save.capture(id,restored)),id)
		assert(not restored.field_building_return(),id)
		if id=="m18":continue # Native refinery and stud paths cover this mission.
		var loc:Vector2i=ENABLED[id]
		# Ordinary initial worker visibility, no added minerals or altered grid.
		sim.auto_collect=false
		sim.advance(.5)
		_survey(sim)
		var funds:=Vector2i(sim.ore,sim.crystals)
		assert(sim.building_return_value(sim.base)==Vector2i.ZERO and not sim.request_return_building(sim.base),id)
		sim.action_at(loc,"power_station")
		assert(sim.structures.has(loc) and sim.building_return_value(loc)==Vector2i(2,1),str([id,sim.message,loc,sim.workers]))
		assert(Vector2i(sim.ore,sim.crystals)==funds-Vector2i(2,1),id)
		var snap:=Save.capture(id,sim)
		assert(Save.restore(restored,snap) and restored.building_return_value(loc)==Vector2i(2,1),id)
		var invalid:=snap.duplicate(true)
		invalid.state.resource_priority.erase("field_building_return")
		assert(not Save.restore(Sim.new(),invalid),id)
		invalid=snap.duplicate(true);invalid.state.resource_priority.field_building_return=1
		assert(not Save.restore(Sim.new(),invalid),id)
		invalid=snap.duplicate(true);invalid.state.structures[loc].building_paid=Vector2i(8,3)
		assert(not Save.restore(Sim.new(),invalid),id)
		assert(restored.request_return_building(loc),str([id,restored.message]))
		assert(not restored.structures.has(loc) and restored.piles[loc]=={"ore":2,"crystal":1,"return_crystal":1},id)
		assert(Vector2i(restored.ore,restored.crystals)==funds-Vector2i(2,1),id)
		assert(restored.expedition_buildings_completed()==1 and restored.expedition_ore_delivered()==0,id)
		assert(restored.expedition_economy_history.return_piles=={loc:2},id)
		assert(Save.restore(sim,Save.capture(id,restored)) and sim.piles[loc].return_crystal==1,id)
		assert(not sim.request_return_building(loc) and sim.piles[loc].ore==2,id)
		# The same real purchase on an authored pre-feature mission has no receipt.
		_load(sim,legacy);sim.auto_collect=false;sim.advance(.5);_survey(sim)
		sim.action_at(loc,"power_station")
		assert(sim.structures.has(loc) and sim.building_return_value(loc)==Vector2i.ZERO,id)
		assert(not sim.request_return_building(loc),id)
		assert(Save.restore(restored,Save.capture(id,sim)) and not restored.field_building_return(),id)
		print("EXPEDITION_RETURN_MISSION ",id," paid generator 2R+1EC; exact ground refund, save and old purchase unchanged")
	# An actual base-material receipt survives an upgrade but does not grow.
	_load(sim,Campaign.mission("m15"));sim.auto_collect=false;sim.advance(.5);_survey(sim)
	var station:=Vector2i(2,6)
	sim.action_at(Vector2i(2,7),"power_station");sim.action_at(station,"support_station")
	assert(sim.structures[station].powered and sim.building_return_value(station)==Vector2i(2,1))
	var before_upgrade:=Vector2i(sim.ore,sim.crystals)
	sim.action_at(station,"upgrade")
	assert(sim.structures[station].level==2 and Vector2i(sim.ore,sim.crystals)==before_upgrade-Vector2i(5,0))
	assert(sim.expedition_buildings_completed()==2 and sim.building_return_value(station)==Vector2i(2,1))
	assert(Save.restore(restored,Save.capture("m15",sim)))
	assert(restored.request_return_building(station) and restored.piles[station]=={"ore":2,"crystal":1,"return_crystal":1})
	assert(Vector2i(restored.ore,restored.crystals)==before_upgrade-Vector2i(5,0) and restored.expedition_buildings_completed()==2)
	print("EXPEDITION_RETURN_UPGRADE_CONTROL_OK five extra ore spent, only original 2R+1EC returned")
	# No automatic global promotion. Existing designated return capabilities stay separate.
	for id in Campaign.PLAYABLE:
		if id in ENABLED:continue
		sim.load_mission(Campaign.mission(id))
		var existing:bool=id in ["m02","m04","m06","m07","m09","m11","m12","m14","m16","m19","m21","m23","m24","m25","t03"]
		assert((sim.classic_building_return() or sim.field_building_return())==existing,id)
	print("EXPEDITION_RETURN_FIXTURE_OK five fresh capabilities; old purchase/initial/duplicate/invalid receipt controls; existing missions unchanged")
	logic.queue_free()
	await process_frame
	quit()
