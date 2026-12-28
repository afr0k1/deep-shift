extends SceneTree
# Historical fixture restores plus isolated synthetic negative guards.
# The native tests separately prove actual boarding/loading/transport.
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
func _initialize():
	if not verify():quit(1);return
	print("WATER_FOLLOW_GUARDS_OK historical rider/carrier, only manual sailor idle, known unoccupied water, no dry/lava/Z-X, paid and moving berth reservations")
	quit()
func verify()->bool:
	for record in [["pre-t04-flight-pace-v51.rrs","rapid_rider",Vector2i.UP],["pre-gauntlet-shore-gallery-m20.rrs","cargo_carrier",Vector2i.UP]]:
		var q:=Save.read_slot("res://tests/fixtures/"+record[0]);assert(not q.is_empty())
		var sim=Sim.new();assert(Save.restore(sim,q))
		var i:int=sim.workers.find_custom(func(w):return w.vehicle==record[1])
		var w:Dictionary=sim.workers[i]
		var dest:Vector2i=w.cell+record[2]
		assert(sim.cells[dest]=="water" and sim.can_follow_drive(i) and not sim.can_follow_strafe(i))
		var old:=Save.capture(q.mission_id,sim)
		# Keep mode, cargo/roles, stock and position unchanged if unavailable.
		w.sailor=false
		assert(not sim.can_follow_drive(i) and not sim.request_follow_step(i,record[2]))
		w.sailor=true;w.stun=1.
		assert(not sim.can_follow_drive(i))
		w.stun=0.
		if w.vehicle=="rapid_rider":
			w.rider_manual=false
			assert(not sim.can_follow_drive(i) and not sim.request_follow_step(i,record[2]))
			w.rider_manual=true
		w.ferry_passenger=true
		assert(not sim.can_follow_drive(i))
		w.ferry_passenger=false
		w.cargo="ore";w.cargo_units=["ore"]
		assert(not sim.can_follow_drive(i))
		w.cargo="";w.cargo_units=[]
		var original_fog:bool=sim.fog_enabled;var original_revealed:Dictionary=sim.revealed.duplicate()
		sim.fog_enabled=true;sim.revealed[w.cell]=true;sim.revealed.erase(dest)
		assert(not sim.request_follow_step(i,record[2]) and not sim.revealed.has(dest))
		sim.fog_enabled=original_fog;sim.revealed=original_revealed
		for terrain in ["floor","lava","wall"]:
			sim.cells[dest]=terrain
			assert(not sim.request_follow_step(i,record[2]))
		sim.cells[dest]="water"
		var parked:Dictionary=sim.parked_vehicles.duplicate(true)
		sim.parked_vehicles[dest]={"kind":"rapid_rider"}
		assert(not sim.request_follow_step(i,record[2]))
		sim.parked_vehicles=parked
		var other:Dictionary=w.duplicate(true);other.cell=dest;other.pos=Vector2(dest)
		sim.workers.append(other)
		assert(not sim.request_follow_step(i,record[2]))
		other.cell=Vector2i(-8,-8);other.state="launching";other.ferry_home=dest
		assert(not sim.request_follow_step(i,record[2]))
		other.state="direct_move";other.ferry_home=Sim.NONE;other.path=[dest];other.target=dest
		assert(not sim.request_follow_step(i,record[2]))
		sim.workers.pop_back()
		assert(Save.capture(q.mission_id,sim)==old,"rejected orders mutate no gameplay state")
		# Restore the authentic fixture, then issue one real single-edge command.
		assert(Save.restore(sim,q));w=sim.workers[i]
		var stock:Vector2i=Vector2i(sim.ore,sim.crystals);var initial:Vector2=w.pos
		assert(sim.request_follow_step(i,record[2]) and w.target==dest and w.path==[dest] and w.pos==initial)
		assert(not sim.can_follow_drive(i) and not sim.request_follow_step(i,record[2]))
		sim.advance(1./30.)
		assert(Vector2(w.pos).distance_to(initial)>0. and Vector2(w.pos).distance_to(initial)<1. and Vector2i(sim.ore,sim.crystals)==stock)
	return true
