extends SceneTree
# Actual M24 paid generator/support, starting Tool Store, no synthetic power state.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const POWER:=Vector2i(3,7)
const AIR:=Vector2i(2,7)
var g
func _initialize():call_deferred("go")
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func rig(c:Vector2i)->Node3D:
	return g.world.buildings.get(c,{}).get("mechanism")
func start():
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m24");g.set_process(false)
	var stock:int=g.sim.ore
	act("power_station",POWER);act("support_station",AIR)
	g._process(0.)
	assert(stock>g.sim.ore and g.sim.structures.get(POWER,{}).get("powered",false) and g.sim.structures.get(AIR,{}).get("powered",false),g.sim.message)
	for i in 120:
		if g.world._assembly_jobs.is_empty():break
		g._process(.05)
	assert(g.world._assembly_jobs.is_empty())
	for c in [g.sim.base,POWER,AIR]:
		assert(rig(c)!=null and rig(c).name=="IndustrialMotion" and not rig(c).is_processing() and rig(c).is_visible_in_tree(),str(c))
func sites()->Array:return [g.sim.base,POWER,AIR]
func state(c:Vector2i)->Dictionary:
	return rig(c).checkpoint()
func poses(c:Vector2i)->Array:
	var r=rig(c)
	return [r.rotors.map(func(n):return n.transform),r.vapor.map(func(n):return [n.transform,n.visible,n.material_override.albedo_color])]
func same(a:Dictionary,b:Dictionary)->bool:
	return a.kind==b.kind and a.powered==b.powered and absf(angle_difference(a.radians,b.radians))<.000001 and absf(a.velocity-b.velocity)<.000001 and absf(a.vapor_time-b.vapor_time)<.000001
func expected(c:Vector2i, before:Dictionary,dt:float):
	var r=rig(c)
	var goal:float=r.working_speed if before.powered else 0.
	var accel:float=9.4 if before.powered else 7.2
	var ramp:=minf(dt,absf(goal-before.velocity)/accel)
	var next:float=move_toward(before.velocity,goal,dt*accel)
	var distance:float=(before.velocity+next)*ramp/2.+goal*(dt-ramp)
	assert(absf(angle_difference(before.radians,r.radians)-fposmod(distance+PI,TAU)+PI)<.000001)
	assert(absf(r.velocity-next)<.000001)
	var vapor_expected:float=fposmod(before.vapor_time+dt,2.4) if c==AIR and before.powered else before.vapor_time
	assert(absf(r.vapor_time-vapor_expected)<.000001)
func process_sample(frames:int,delta:float)->int:
	var before:=sites().map(func(c):return state(c))
	var tick:int=g.sim.elapsed_ticks;var clock:float=g.sim.elapsed_active_seconds()
	for i in frames:g._process(delta)
	var dt:float=(g.sim.elapsed_active_seconds()-clock)/.8
	for i in sites().size():expected(sites()[i],before[i],dt)
	return g.sim.elapsed_ticks-tick
func toggle(c:Vector2i):
	act("dig",c);g.hud.structure_power_requested.emit();g._process(0.)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	if "read" in OS.get_cmdline_user_args():
		var saved:=Save.read_slot();assert(saved.has("industrial_motion") and saved.industrial_motion.size()==3)
		g.menu.continue_requested.emit();g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and not g.sim.structures[AIR].powered)
		for c in sites():assert(same(state(c),saved.industrial_motion[c]),str([c,state(c),saved.industrial_motion[c]]))
		assert(rig(AIR).velocity>0. and rig(AIR).velocity<7.7 and rig(AIR).vapor.all(func(n):return not n.visible))
		var snapshot:=ConfigFile.new();assert(snapshot.load("user://industrial-proof.cfg")==OK)
		for c in sites():assert(poses(c)==snapshot.get_value("proof",str(c)),str(c))
		process_sample(60,1./30.)
		assert(is_zero_approx(rig(AIR).velocity) and is_equal_approx(rig(AIR).vapor_time,saved.industrial_motion[AIR].vapor_time))
		var angle:float=rig(AIR).radians
		process_sample(8,.13)
		assert(rig(AIR).radians==angle)
		toggle(AIR);assert(g.sim.structures[AIR].powered and rig(AIR).velocity==0. and rig(AIR).radians==angle and rig(AIR).vapor.all(func(n):return n.visible))
		process_sample(6,.05);assert(rig(AIR).velocity>0. and rig(AIR).velocity<7.7)
		print("COMPACT_MACHINERY_COLD_OK: powered/disabled rotors, vapor transforms, mid-coast velocity exact; stops and genuine repower smoothly spins up")
		quit();return
	start()
	var ticks:=[];ticks.append(process_sample(5,.2));ticks.append(process_sample(30,1./30.))
	while g.speed<2.:g.hud.time_requested.emit("faster")
	ticks.append(process_sample(5,.1));assert(ticks==[24,24,24])
	while g.speed>1.:g.hud.time_requested.emit("slower")
	assert(rig(AIR).velocity==7.7 and rig(POWER).velocity==2.45 and rig(g.sim.base).velocity==4.6)
	var before:=sites().map(func(c):return state(c));var visual:=sites().map(func(c):return poses(c));var tick:int=g.sim.elapsed_ticks
	g._open_pause_menu()
	await create_timer(.137).timeout
	for i in 5:g._process(.1)
	assert(g.sim.elapsed_ticks==tick)
	for i in sites().size():assert(same(state(sites()[i]),before[i]) and poses(sites()[i])==visual[i])
	g._close_pause_menu()
	var previous:=rig(AIR);var powered:=state(AIR);var stock:int=g.sim.crystals
	toggle(AIR)
	assert(not g.sim.structures[AIR].powered and not previous.is_visible_in_tree() and rig(AIR).velocity==powered.velocity and rig(AIR).radians==powered.radians and rig(AIR).vapor.all(func(n):return not n.visible))
	assert(g.sim.structures[POWER].powered and g.sim.crystals==stock)
	process_sample(5,.05)
	assert(rig(AIR).velocity>0. and rig(AIR).velocity<7.7 and rig(AIR).vapor_time==powered.vapor_time)
	var snapshot:=ConfigFile.new()
	for c in sites():snapshot.set_value("proof",str(c),poses(c))
	assert(snapshot.save("user://industrial-proof.cfg")==OK)
	g.hud.save_requested.emit();var saved:=Save.read_slot()
	assert(saved.has("industrial_motion") and saved.industrial_motion.size()==3)
	for c in sites():assert(same(state(c),saved.industrial_motion[c]))
	for mode in ["wrong-kind","wrong-power","speed","nan","wrong-cell","extra-key","bad-phase"]:
		var corrupt:=saved.duplicate(true)
		var m:Dictionary=corrupt.industrial_motion[AIR]
		match mode:
			"wrong-kind":m.kind="tool_store"
			"wrong-power":m.powered=true
			"speed":m.velocity=999.
			"nan":m.radians=NAN
			"wrong-cell":corrupt.industrial_motion[Vector2i(16,5)]=m
			"extra-key":m.extra=1
			"bad-phase":m.vapor_time=2.5
		assert(Save._prepare(corrupt).is_empty(),mode)
	var legacy:=saved.duplicate(true);legacy.erase("industrial_motion");assert(not Save._prepare(legacy).is_empty())
	print("COMPACT_MACHINERY_WRITE_OK: 3 authentic machines driven at equal 24 ticks for 5/30fps and speed 2x; local pause/air-off coast, validated visual state without altering game")
	quit()
