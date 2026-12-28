extends SceneTree
# Scene/geometry regression; never claim fixtures are campaign playthroughs.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Simulation=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
var g
func _initialize():call_deferred("go")
func fresh(id:String):
	var s=Simulation.new();var data:=Campaign.mission(id);s.load_mission(data)
	s.fog_enabled=data.get("fog",false);g.sim=s;g.current_id=id;g._last_fog_state=-1;g._update_fog();return s
func render(s):
	var before:Array=[s.workers.duplicate(true),s.structures.duplicate(true),s.parked_vehicles.duplicate(true),s.elapsed_ticks]
	g.world.render(s,0.)
	assert(before==[s.workers,s.structures,s.parked_vehicles,s.elapsed_ticks],"visual placement cannot rewrite simulation")
func at(s,i:int,c:Vector2i,state:="idle"):
	var w:Dictionary=s.workers[i];w.cell=c;w.pos=Vector2(c);w.state=state;w.path=[];w.target=s.NONE
func no_berth(s,i:int):
	var miner:Node3D=g.world.miners[i]
	assert(not miner.has_meta("depot_berth") and not miner.has_meta("foot_dock"))
func logical_center(s,i:int):
	var p:Vector2=s.workers[i].pos;var actual:Vector3=g.world.miners[i].position
	assert(Vector2(actual.x,actual.z).distance_to(p)<.001,str([actual,p]))
func wait(s,condition:Callable,max_ticks:=600,observe:=false)->bool:
	for n in max_ticks:
		if condition.call():return true
		s.advance(Simulation.STEP)
		if observe:render(s)
	return condition.call()
func cold(id:String,s):
	var path:="user://berth_scope_"+id+".rrs"
	assert(Save.write_slot(id,s,path)==OK)
	var data:=Save.read_slot(path);assert(data.mission_id==id)
	var out=Simulation.new();assert(Save.restore(out,data));return out
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var s=fresh("m03");assert(s.elapsed_ticks==0 and s.workers.size()==3);render(s)
	for i in s.workers.size():no_berth(s,i);logical_center(s,i)
	# Real walk order to store; cold restoration must retain all three distinct
	# deterministic slots, and repeated rendering must not reshuffle them.
	for i in s.workers.size():s.request_move(i,s.base)
	assert(wait(s,func():return s.workers.all(func(w):return w.cell==s.base and w.state=="idle"),600,true))
	var live_stops:Array=g.world.miners.map(func(m):return m.position)
	s=cold("m03",s);render(s)
	var stops:Array=[]
	for i in s.workers.size():
		var m:Node3D=g.world.miners[i];assert(m.get_meta("depot_berth",-1)==i)
		var expected:Vector3=Vector3(s.base.x,0,s.base.y)+g.world._depot_berth_point(i)
		assert(m.position.distance_to(expected)<.002 and m.position.distance_to(live_stops[i])<.002)
		for p in stops:assert(m.position.distance_to(p)>.27)
		stops.append(m.position)
	render(s)
	for i in stops.size():assert(g.world.miners[i].position==stops[i])
	print("DEPOT59_REAL_CLUSTER_OK slots=",stops)
	# Explicit pose fixtures: no claim that these modified states are valid saves.
	s=fresh("m03");at(s,0,s.base);render(s);no_berth(s,0);logical_center(s,0)
	s=fresh("m01");assert(not s.revealed.has(s.base));s.elapsed_ticks=1;at(s,0,s.base);render(s);no_berth(s,0);logical_center(s,0);assert(not g.world.miners[0].visible)
	s=fresh("m03");s.elapsed_ticks=1;at(s,0,s.base,"direct_move");s.workers[0].path=[s.base+Vector2i.RIGHT];s.workers[0].target=s.base+Vector2i.RIGHT;render(s);no_berth(s,0);logical_center(s,0)
	s=fresh("m03");s.elapsed_ticks=1;at(s,0,s.base,"guarding");render(s);no_berth(s,0);logical_center(s,0)
	s=fresh("m03");s.elapsed_ticks=1;at(s,0,s.base,"hauling");s.workers[0].cargo="ore";s.workers[0].target=s.base;render(s)
	assert(g.world.miners[0].has_meta("depot_berth"),"existing physical hauling approach remains")
	s=fresh("m03");s.elapsed_ticks=1;at(s,0,s.base);s.workers[0].vehicle="small_digger";var park:Vector2i=s.base+Vector2i.RIGHT
	s.parked_vehicles[park]={"kind":"small_truck","yaw_deg":90};render(s);no_berth(s,0)
	var parked:Node3D=g.world.parked[park];var parked_pose:=parked.transform;render(s);assert(parked.transform==parked_pose and parked.get_meta("vehicle")=="small_truck")
	assert(absf(parked.position.x-park.x)<.001 and absf(parked.position.z-park.y)<.001)
	print("DEPOT59_NEGATIVE_POSES_OK tick-zero, hidden, walking, special, existing haul, driver and parked rig")
	# M10 real early forward store and physical transfer, no synthetic stock.
	s=fresh("m10");var anchor:=Vector2i(4,7)
	s.action_at(anchor,"tool_store");assert(s.construction_sites.has(anchor))
	assert(wait(s,func():return s.structures.has(anchor)))
	assert(s.request_primary_relocation(anchor))
	var door:Vector2i=s.primary_depot_door();assert(door!=s.base and s.structures[s.base].has("field_store_front"))
	var ix:int=s.workers.find_custom(func(w):return w.state=="idle")
	s.request_move(ix,door);assert(wait(s,func():return s.workers[ix].state=="idle" and s.workers[ix].cell==door))
	s=cold("m10",s);render(s);no_berth(s,ix);logical_center(s,ix)
	print("DEPOT59_REAL_M10_FORWARD_OK relocated anchor=",s.base," actual door=",door)
	# Optional genuine historical shore archive (read only). This verifies
	# remote geometry on its authored M19 map without constructing a new save.
	for path in OS.get_cmdline_user_args():
		var slot:=Save.read_slot(path);assert(slot.mission_id=="m19")
		s=Simulation.new();assert(Save.restore(s,slot))
		var field:Vector2i=s.structures.keys().filter(func(c):return c!=s.base and s.structures[c].has("field_store_front"))[0]
		door=field+s.structures[field].field_store_front;assert(s.revealed.has(door))
		# Explicit position fixture on a real earned field store; no validation
		# of a forged save or proof of actual travel by changing a worker.
		ix=s.workers.find_custom(func(w):return w.vehicle.is_empty())
		assert(ix>=0);at(s,ix,door);render(s);no_berth(s,ix);logical_center(s,ix)
		print("DEPOT59_M19_ARCHIVE_DOOR_FIXTURE_OK anchor=",field," door=",door)
	print("DEPOT59_SCOPE_OK");quit()
