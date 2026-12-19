extends SceneTree
## Actual gameplay at 1x. Before recording, order real wall mining and let it reach 60%;
## captured portion shows late contact/cracks, collapse and new gallery, then a real natural slide.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
const FPS:=15
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(960,540)
	game=Game.instantiate();root.add_child(game)
	await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":75,"sound_volume":75,"quality":"low"})
	var gate:=Campaign.PATH_TO_POWER_GATE;var reserve:=Campaign.PATH_TO_POWER_RESERVE
	game.hud.select_mode("dig");game.world.tile_pressed.emit(gate)
	for i in 1500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers.any(func(w):return w.target==gate and w.state=="digging" and float(w.progress)>.58):break
	assert(not game.sim.revealed.has(reserve) and game.sim.workers.any(func(w):return w.target==gate and float(w.progress)>.58))
	game.world.focus_cell(gate,3.8,-PI/2.)
	game.world.render(game.sim,.05);game.hud.render(game.sim)
	var start:float=game.sim.elapsed_active_seconds()
	game.set_process(true)
	var showed_cracks:=false;var cut_frame:=-1;var showing_dust:=false
	for f in FPS*11:
		await process_frame
		showed_cracks=showed_cracks or game.world._wall_stress.has(gate)
		if cut_frame<0 and game.sim.revealed.has(reserve):
			cut_frame=f;print("M02_BREAK_FRAME ",f)
		if cut_frame>=0:
			for b in game.world._collapse_bursts:
				if b.cell==gate and b.node.get_meta("motion").plumes.any(func(p):return p.node.visible):showing_dust=true
	assert(showed_cracks and cut_frame>=0 and showing_dust and game.speed==1.0)
	print("M02_RECORD_OK seconds=",game.sim.elapsed_active_seconds()-start," cut=",cut_frame)
	game.set_process(false)
	game.menu.mission_selected.emit("m03")
	var source:=Vector2i(6,3);var target:=Vector2i(6,4)
	game.world.focus_cell(target,4.0,-PI/2.)
	game.world.miner_pressed.emit(1);game.world.ground_command.emit(target)
	game.set_process(true)
	var warning:=false;var hit:=false;var fall:=false
	for f in FPS*11:
		await process_frame
		warning=warning or game.world._wall_stress.has(source)
		fall=fall or game.world._collapse_bursts.any(func(b):return b.cell==target and b.node.get_meta("motion").mode=="slide")
		for m in game.world.miners:
			if float(m.get_node("Suit").get_meta("rockfall_react_amount",0.))>.35 and not hit:
				hit=true;print("M03_CREW_REACTION_FRAME ",f+FPS*11)
		if f==FPS*9:
			assert(game.sim.rubble_depth.get(target,0)>0)
	assert(warning and fall and hit)
	print("WALL_COLLAPSE_RECORD_OK 330 frames actual 1x mining and natural landslide; genuine stun reaction")
	quit()
