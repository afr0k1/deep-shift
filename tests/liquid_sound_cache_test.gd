extends SceneTree
# Pre-cache mixer oracle: recompute through the same actual source/attenuation rules,
# never through a warmed cache. Tests the complete mixer records, not just keys.
const Mix=preload("res://game/audio/mine_environment_audio.gd")
const Sim=preload("res://game/mine_sim.gd")
var mixer=Mix.new()
var checks:=0
func check(sim,cam:Camera3D)->Dictionary:
	var oracle:Dictionary={}
	var center:=cam.get_viewport().get_visible_rect().size*.5
	for cell in sim.cells:
		if sim.cells[cell] not in ["water","lava"] or (sim.fog_enabled and not sim.revealed.has(cell)):continue
		var cue:="cavern_water_loop" if sim.cells[cell]=="water" else "cavern_lava_loop"
		mixer._add(oracle,cue,Vector3(cell.x,.02,cell.y),cam,center)
	for cue in oracle:
		var r:Dictionary=oracle[cue];r.position=r.sum/r.weight;r.level=Mix.TARGET_GAIN[cue]*r.strongest
	var warm=mixer.sample(sim,cam)
	assert(warm==oracle and mixer.sample(sim,cam)==oracle,str([warm,oracle]))
	checks+=1;return warm
func _initialize():call_deferred("test")
func test():
	var cam:=Camera3D.new();root.add_child(cam);cam.current=true
	root.size=Vector2i(800,600)
	cam.position=Vector3(3,5,6);cam.look_at(Vector3(3,0,2))
	await process_frame
	var sim=Sim.new()
	var map={"rows":["SSSSSSS","SB....S","SW....S","S.....S","SSSSSSS"],"goal":99}
	sim.load_mission(map)
	var c:=Vector2i(3,2);var d:=Vector2i(4,2)
	sim.fog_enabled=true;assert(check(sim,cam).is_empty())
	sim.cells[c]="water";assert(check(sim,cam).is_empty())
	sim.revealed[c]=true;assert(check(sim,cam).has("cavern_water_loop"))
	sim.cells[c]="lava";assert(not check(sim,cam).has("cavern_water_loop") and check(sim,cam).has("cavern_lava_loop"))
	sim.cells[d]="water";assert(not check(sim,cam).has("cavern_water_loop"))
	sim.fog_enabled=false;assert(check(sim,cam).size()==2)
	var baseline:Dictionary=check(sim,cam).duplicate(true)
	cam.fov=55;assert(check(sim,cam)!=baseline)
	root.size=Vector2i(1130,650);await process_frame
	check(sim,cam)
	cam.set_orthogonal(7.,.1,100.);check(sim,cam)
	cam.h_offset=.4;check(sim,cam)
	cam.position.x+=1.3;check(sim,cam)
	cam.look_at(Vector3(100,5,0));assert(check(sim,cam).is_empty())
	cam.position=Vector3(3,5,6);cam.look_at(Vector3(3,0,2));assert(check(sim,cam).size()==2)
	var mutated:Dictionary=mixer.sample(sim,cam);mutated["cavern_lava_loop"].level=99.0
	assert(check(sim,cam)["cavern_lava_loop"].level<1.0)
	sim.fog_enabled=true;sim.revealed.clear();assert(check(sim,cam).is_empty())
	sim.load_mission(map);sim.fog_enabled=false;assert(check(sim,cam).is_empty())
	sim=Sim.new();sim.load_mission(map);sim.cells[d]="lava"
	assert(check(sim,cam).keys()==["cavern_lava_loop"])
	print("LIQUID_SOUND_CACHE_OK ",checks," exact warm/cold comparisons")
	cam.free();quit()
