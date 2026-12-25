extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const KINDS=["small_digger","small_truck","granite_grinder","chrome_crusher","loader_dozer","small_laser_cutter","large_laser_cutter","rapid_rider","cargo_carrier","hover_scout","tunnel_scout"]
func _initialize():
	var s=Sim.new()
	var observed:Array=[]
	s.vehicle_route_motion.connect(func(i:int,kind:String):observed.append([i,kind]))
	var segments:Array=[]
	s.vehicle_route_segment.connect(func(i,kind,from,to):segments.append([i,kind,from,to]))
	for kind in KINDS:
		s.load_mission({"rows":[".......",".BW....","..~~~..","......."],"goal":99,"crystals":10})
		var w:Dictionary=s.workers[0]
		var water:bool=kind in ["rapid_rider","cargo_carrier"]
		var start:=Vector2i(2,2) if water else Vector2i(2,1)
		var dest:=start+Vector2i.RIGHT
		# Focused deterministic route physics fixture, not a campaign vehicle
		# receipt or ordinary build/boarding evidence.
		w.cell=start;w.pos=Vector2(start);w.vehicle=kind
		w.state="rider_manual_move" if kind=="rapid_rider" else "direct_move"
		w.target=dest;w.path=[dest]
		observed.clear();segments.clear()
		s.advance(Sim.STEP)
		assert(w.pos.distance_to(Vector2(start))>.0001 and observed==[[0,kind]],kind)
		assert(segments==[[0,kind,Vector2(start),w.pos]])
		# Position relocation with no physical move step is never a route
		# event. Stowed bodies remain quiet while a parent carries them.
		w.state="idle";w.path.clear();w.pos=Vector2(dest);w.cell=dest
		observed.clear();segments.clear();s.advance(Sim.STEP)
		assert(observed.is_empty() and segments.is_empty(),kind)
		w.state="carrier_stowed";w.pos=Vector2(start);w.cell=start
		s.advance(Sim.STEP)
		assert(observed.is_empty() and segments.is_empty(),kind)
	print("VEHICLE_ROUTE_MOTION_11_OK actual route physics events for each engine kind, no idle/stowed reposition event")
	quit()
