extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const Dock=Vector2i(3,1)
const Wet=Vector2i(4,1)
const Far=Vector2i(5,2)
const Shore=Vector2i(3,2)
const Slot="user://water-return.rrs"
func _initialize()->void:
	for kind in ["rapid_rider","cargo_carrier"]:
		var sim=_fixture()
		var before:int=sim.crystals
		sim.action_at(Dock,"vehicle_rider" if kind=="rapid_rider" else "vehicle_cargo_carrier")
		sim.advance(5.0)
		var ix:int=sim.workers.find_custom(func(w):return w.vehicle==kind)
		assert(ix>=0)
		var cost:int=Sim.WATER_RETURNABLE[kind]
		assert(sim.crystals==before-cost and sim.vehicle_return_value(ix)==cost)
		var slot:Dictionary=Save.capture("m-water-return",sim)
		assert(slot.version==Save.WATER_RETURN_VERSION)
		assert(Save.write_slot("m-water-return",sim,Slot)==OK and Save.restore(sim,Save.read_slot(Slot)))
		var corrupt:=slot.duplicate(true)
		corrupt.state.workers[ix].water_paid_crystals=cost+1
		assert(not Save.restore(sim,corrupt))
		corrupt=slot.duplicate(true)
		corrupt.version=Save.VERSION
		assert(not Save.restore(sim,corrupt))
		var legacy:=slot.duplicate(true)
		legacy.state.workers[ix].erase("water_paid_crystals")
		legacy.version=Save.VERSION
		assert(Save.restore(sim,legacy) and sim.vehicle_return_value(ix)==0 and not sim.request_return_vehicle(ix))
		assert(Save.restore(sim,slot))
		if kind=="rapid_rider":
			assert(sim.set_rapid_rider_manual(ix,true))
			assert(sim.request_rapid_rider_move(ix,Far))
		else:sim.request_move(ix,Far)
		sim.advance(3.0)
		assert(sim.workers[ix].cell==Far and not sim.can_return_vehicle(ix))
		assert(not sim.request_return_vehicle(ix))
		if kind=="rapid_rider":
			assert(sim.request_rapid_rider_move(ix,Wet))
		else:sim.request_move(ix,Wet)
		sim.advance(3.0)
		assert(sim.workers[ix].cell==Wet)
		var other:=1-ix
		if kind=="cargo_carrier":
			sim.request_move(other,Shore)
			sim.advance(5.0)
			# Boat is next to dock, other raider can board from adjacent dry shore
			# Shore at (3,1) is the building, so use another water tile adjacent to (3,2).
			sim.request_move(ix,Vector2i(4,2))
			sim.advance(2.0)
			assert(sim.can_carrier_load(ix,other))
			sim.request_carrier_load(ix,other)
			sim.request_move(ix,Wet)
			sim.advance(2.0)
			assert(not sim.request_return_vehicle(ix))
			sim.request_move(ix,Vector2i(4,2))
			sim.advance(2.0)
			sim.request_carrier_unload_foot(ix,Shore)
			assert(not sim.workers[ix].has("carrier_foot_passenger"))
			sim.request_move(ix,Wet)
			sim.advance(2.0)
		else:
			# Real exit/reboard and receipt across a moored save.
			sim.request_rapid_rider_move(ix,Vector2i(4,2))
			sim.advance(2.0)
			assert(sim.request_rapid_rider_exit(ix,Shore))
			assert(sim.vehicle_return_value(ix)==cost and not sim.can_return_vehicle(ix))
			assert(Save.write_slot("m-water-return",sim,Slot)==OK and Save.restore(sim,Save.read_slot(Slot)))
			assert(sim.request_reboard_rapid_rider(ix))
			assert(sim.request_rapid_rider_move(ix,Wet))
			sim.advance(2.0)
		sim.structures[Dock].powered=false
		assert(not sim.request_return_vehicle(ix))
		sim.structures[Dock].powered=true
		assert(sim.can_return_vehicle(ix),str(sim.workers))
		var site:Dictionary=sim._water_return_site(sim.workers[ix])
		var pile:Vector2i=site.land
		var delivered:int=sim.delivered_crystals
		assert(sim.request_return_vehicle(ix) and not sim.request_return_vehicle(ix))
		assert(sim.workers[ix].vehicle=="" and sim.workers[ix].cell==Dock and sim.workers[ix].sailor)
		assert(sim.piles[pile].return_crystal==cost and sim.crystals==before-cost)
		assert(Save.write_slot("m-water-return",sim,Slot)==OK and Save.restore(sim,Save.read_slot(Slot)))
		assert(not sim.request_return_vehicle(ix))
		sim.action_at(pile,"collect")
		sim.advance(30.0)
		assert(sim.crystals==before and sim.delivered_crystals==delivered and sim.piles.is_empty(),str([sim.crystals,before,sim.piles,sim.delivered_crystals]))
	# Recovered campaign carrier has no commission receipt and remains protected.
	var recovered=Sim.new()
	recovered.load_mission({"rows":["BW..~~","....~~","....~~"],"goal":99,"cargo_carrier_cell":Vector2i(4,1)})
	recovered.request_move(0,Vector2i(3,1))
	recovered.advance(6.0)
	var found:int=recovered.workers.find_custom(func(w):return w.vehicle=="cargo_carrier")
	assert(found>=0 and recovered.cargo_carrier_recovered)
	assert(recovered.vehicle_return_value(found)==0 and not recovered.request_return_vehicle(found))
	Save.delete_slot(Slot)
	print("WATER_RETURN_OK: paid 2/4, departure at dock only, carrier passenger gate, moored save, v40 validation, legacy no credit, dry physical crystals and no double credit")
	quit(0)

func _fixture():
	var sim=Sim.new()
	sim.load_mission({"rows":["BW..~~","....~~","W...~~"],"goal":99,"ore":23,"crystals":12,"collect_piles":true,"auto_collect":false,"strict_sailor":true})
	sim.action_at(Vector2i(0,1),"power_station")
	sim.action_at(Vector2i(1,1),"teleport_pad")
	sim.action_at(Vector2i(2,1),"road")
	sim.action_at(Dock,"docks")
	sim.action_at(Dock,"train_sailor")
	sim.advance(10.0)
	assert(sim.structures[Dock].powered and sim.workers.any(func(w):return w.get("sailor",false)))
	return sim
