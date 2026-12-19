extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
func _initialize()->void: call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	var cell:Vector2i=Campaign.PATH_TO_POWER_GATE
	var reserve:Vector2i=Campaign.PATH_TO_POWER_RESERVE
	assert(not game.sim.revealed.has(reserve))
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(cell)
	var center:=Vector3(cell.x,.55,cell.y)
	game.world.focus_cell(cell,3.3,-PI/2.0)
	var steps:=0
	while not game.sim.revealed.has(reserve) and steps<1600:
		advance(1)
		steps+=1
	assert(game.sim.revealed.has(reserve) and game.sim.cells[cell] in ["floor","rubble"])
	var effects:Array=game.world._collapse_bursts.filter(func(b):return b.cell==cell and b.node.get_meta("motion").mode=="wall")
	assert(effects.size()==1,"exactly one wall break")
	var fx:Node3D=effects[0].node
	var motion:Dictionary=fx.get_meta("motion")
	assert(motion.bits.size()==34 and motion.plumes.size()==12)
	var large:Array=motion.bits.filter(func(b):return b.major)
	assert(large.size()==18 and large.any(func(b):return b.node.visible and b.size.x>.3))
	var start:float=large[15].node.position.y
	advance(9)
	var mid:float=large[15].node.position.y
	assert(mid<start-.15 and mid>.15,"upper part falls under gravity")
	var pose:Vector3=large[15].node.position
	game.world.animation_paused=true
	await create_timer(.2).timeout
	game.world.render(game.sim,.05)
	assert(large[15].node.position.is_equal_approx(pose),"pause holds the fragment")
	game.world.animation_paused=false
	game.world.focus_cell(cell,3.3,-PI/2.0)
	advance(2)
	assert(motion.plumes.any(func(p):return p.node.visible))
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	advance(48)
	assert(not game.world._collapse_bursts.any(func(b):return b.cell==cell and b.node.get_meta("motion").mode=="wall"))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.revealed.has(reserve) and game.world._collapse_bursts.is_empty())
	print("WALL_COLLAPSE_ANIMATION_OK 18 major, 16 chips, 12 dust, upper course ",start," -> ",mid,"; single reveal, pause, expiry and save")
	quit()
func advance(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim,.05)
		game.hud.render(game.sim)
