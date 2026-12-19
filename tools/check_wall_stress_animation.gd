extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game)
	await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	var gate:=Campaign.PATH_TO_POWER_GATE
	var reserve:=Campaign.PATH_TO_POWER_RESERVE
	game.world.focus_cell(gate,3.3,-PI/2.0)
	game.hud.select_mode("dig");game.world.tile_pressed.emit(gate)
	assert(until(func():return game.world._wall_stress.has(gate) and float(game.world._wall_stress[gate].mat.get_shader_parameter("stress"))>.60,1600))
	assert(not game.sim.revealed.has(reserve))
	var stress:Dictionary=game.world._wall_stress[gate]
	assert(stress.tile.material_overlay==stress.mat and stress.grit.get_children().any(func(g):return g.visible))
	var visible_bits:Array=stress.grit.get_children().filter(func(g):return g.visible)
	var position:Vector3=visible_bits[0].position
	game.world.animation_paused=true
	await create_timer(.2).timeout
	game.world.render(game.sim,.05)
	assert(visible_bits[0].position.is_equal_approx(position))
	game.world.animation_paused=false
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.world._wall_stress.has(gate) and not game.sim.revealed.has(reserve))
	assert(until(func():return game.sim.revealed.has(reserve),1500))
	assert(not game.world._wall_stress.has(gate) and game.world._collapse_bursts.any(func(b):return b.cell==gate))
	game.menu.mission_selected.emit("m03")
	var source:=Vector2i(6,3);var target:=Vector2i(6,4)
	game.world.focus_cell(target,3.3,-PI/2.0)
	game.world.miner_pressed.emit(1);game.world.ground_command.emit(target)
	assert(until(func():return game.world._wall_stress.has(source),200))
	assert(game.sim.collapse_sources[source].warning)
	assert(until(func():return game.sim.rubble_depth.get(target,0)>0,200))
	assert(not game.world._wall_stress.has(source))
	var hit:=false
	for i in 200:
		advance(1)
		for k in game.sim.workers.size():
			var suit:Node3D=game.world.miners[k].get_node("Suit")
			if float(suit.get_meta("rockfall_react_amount",0.))>.35:
				assert(game.sim.workers[k].stun>0. and suit.rotation.x>.15)
				hit=true
		if hit:break
	assert(hit,"worker genuinely hit by natural slide following movement order")
	advance(20)
	assert(game.world.miners.all(func(m):return float(m.get_node("Suit").get_meta("rockfall_react_amount",0.))<.01))
	print("WALL_STRESS_OK: actual progressive cracks and grit, pause, save/restore, reveal, natural slide and genuine nearby stun reaction plus recovery")
	quit()
func advance(n:int)->void:
	for i in n:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game.hud.render(game.sim)
func until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		advance(1)
	return check.call()
