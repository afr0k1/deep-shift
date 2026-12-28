extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const WALL=Vector2i(4,4)
const SEAM=Vector2i(4,7)
var game
var s
func _initialize():call_deferred("go")
func tick():game._process(1./30.)
func watch(p:Callable,n:int)->bool:
	for k in n:
		if p.call():return true
		tick()
	return p.call()
func check(label:String,data:Dictionary,expected:bool)->bool:
	var got=not Save._prepare(data).is_empty();print("SAVE ",label," ",got)
	if got!=expected:printerr("BAD ",label);quit(2);return false
	return true
func pose(i:int)->Array:
	var miner:Node3D=game.world.miners[i];var suit:Node3D=miner.get_node("Suit")
	return [miner.transform,suit.transform,suit.get_node("ArmLeft").transform,suit.get_node("ArmRight").transform,suit.get_node("ArmRight/GripRight/DrillTool").transform,suit.get_node("ArmRight/GripRight/DrillTool/Striker").transform]
func dig(p:Vector2i):game.hud.select_mode("dig");game.world.tile_pressed.emit(p)
func go():
	root.size=Vector2i(1280,720);game=Game.instantiate();root.add_child(game);await process_frame;game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	for id in ["m03","m01"]:
		game.menu.mission_selected.emit(id);game.set_process(false);game._process(0.);s=game.sim
		var f=Save.capture(id,s);print("FRESH ",id," size ",[s.width,s.height]," fog=",s.fog_enabled," collect=",s.collect_piles," crew=",s.workers.size()," modes ",s.allowed_modes)
		assert(f.state.resource_priority.get("selection_hold",false) and check(id+" fresh marker",f,true))
		var prior56=f.duplicate(true);prior56.state.resource_priority.erase("personal_wall_order");assert(check(id+" historical #56 selection hold only",prior56,true))
		var old=prior56.duplicate(true);old.state.resource_priority.erase("selection_hold");assert(check(id+" historic markers absent",old,true))
		for reason in ["non_bool","cross_id","wrong_geometry","wrong_mode","transient_worker","transient_state"]:
			var x=f.duplicate(true)
			match reason:
				"non_bool":x.state.resource_priority.selection_hold=1
				"cross_id":x.mission_id="m02"
				"wrong_geometry":x.state.base=Vector2i(1,1)
				"wrong_mode":x.state.allowed_modes.append("road")
				"transient_worker":x.state.workers[0]["selection_hold"]=true
				"transient_state":x.state["selected_driller"]=0
			assert(check(id+" "+reason,x,false))
	# M01 actual two live excavation contacts on independent walls.
	dig(WALL);assert(watch(func():return s.workers.any(func(w):return w.target==WALL and w.state=="digging" and w.progress>.36),350));dig(SEAM)
	assert(watch(func():return s.workers.any(func(w):return w.target==SEAM and w.state=="digging" and w.progress>.03),150))
	var i:int=s.workers.find_custom(func(w):return w.target==WALL and w.state=="digging")
	var j:int=s.workers.find_custom(func(w):return w.target==SEAM and w.state=="digging")
	assert(i>=0 and j>=0 and i!=j)
	game.world.render(s,.01);assert(game.world._miner_drill_fx._active.has(i) and game.world._miner_drill_fx._active.has(j))
	var cut:float=s.workers[i].progress;var other:float=s.workers[j].progress
	game.world.miner_pressed.emit(i);game._process(0.);assert(s.is_selected_driller_held(i))
	assert(not game.world._miner_drill_fx._active.has(i) and game.world._miner_drill_fx._active.has(j))
	assert(game.world._wall_stress.has(WALL) and not game.world._wall_stress[WALL].grit.visible)
	var held_pose=pose(i);assert(game.world.miners[i].get_node("Suit/ArmRight/GripRight/DrillTool/Striker").position.z==0.)
	for k in 18:tick();assert(pose(i)==held_pose)
	assert(s.workers[i].progress==cut and s.workers[j].progress>other and not game.world._miner_drill_fx._active.has(i) and game.world._miner_drill_fx._active.has(j))
	game.world.focus_cell(Vector2i(5,6),8.,1.4);game.world.render(s,0.);assert(pose(i)==held_pose)
	var held=Save.capture("m01",s);assert(check("actual cut held but no serialized selection",held,true) and held.state.workers[i].progress==cut)
	s.release_selected_driller();game.world.render(s,0.);assert(not game.world._miner_drill_fx._active.has(i))
	assert(watch(func():return game.world._miner_drill_fx._active.has(i),50) and s.workers[i].progress>cut and pose(i)!=held_pose)
	print("M01_SELECTION56_SCENE_CONTACT_OK stable selected actor transform, own drill/glitter stopped, other actual driller continued, unchanged static crack, camera orbit, resumed at next real strike");quit()
