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
	game.world.focus_cell(cell)
	game.world.render(game.sim)
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=game.world.cam.unproject_position(Vector3(cell.x,game.world._wall_height(cell)*.96,cell.y))
	root.push_input(click,true)
	assert(game.sim.queued.has(cell),"real viewport press marks this face")
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.queued.has(cell) and not game.sim.revealed.has(reserve),"start from pre-breach save")
	game.world.focus_cell(cell,3.3,-PI/2.0)
	var steps:=0
	while not game.sim.revealed.has(reserve) and steps<1600:
		advance(1)
		steps+=1
	assert(game.sim.revealed.has(reserve) and game.sim.cells[cell] in ["floor","rubble"])
	var effects:Array=game.world._collapse_bursts.filter(func(b):return b.cell==cell and b.node.get_meta("motion").mode=="wall")
	assert(effects.size()==1,"exactly one wall break")
	assert(game.sim.cells[cell]=="rubble" and game.sim.rubble_depth[cell]==1 and not game.sim.piles.has(cell),"passable, non-resource physical deposit")
	assert(game.sim._route(game.sim.base,reserve,false)!=null,"open entrance even without shovelling")
	var fx:Node3D=effects[0].node
	var motion:Dictionary=fx.get_meta("motion")
	assert(motion.bits.size()==34 and motion.plumes.size()==12)
	var large:Array=motion.bits.filter(func(b):return b.major)
	assert(large.size()==18 and large.any(func(b):return b.node.visible and b.size.x>.3))
	for fragment in large:
		var tint:Color=fragment.node.material_override.get_shader_parameter("stone_tint")
		assert(tint.r>tint.b,"the warm loose M02 wall cannot suddenly turn into blue rock when it falls")
	var anchored:=0
	for puff in motion.plumes:
		if not puff.has("impact_bit"):continue
		var b:Dictionary=motion.bits[puff.impact_bit]
		assert(is_equal_approx(puff.delay,b.delay+b.fall))
		assert(puff.contact.is_equal_approx(Vector3(b.end.x,motion.landing.y,b.end.z)) and not puff.node.visible)
		var chip:Dictionary=motion.bits[26+anchored]
		assert(chip.impact_bit==puff.impact_bit and chip.contact==puff.contact and is_equal_approx(chip.delay,puff.delay))
		anchored+=1
	assert(anchored==8)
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
	advance(5)
	game._sync_structure_inspection()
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
	assert(game.sim.cells[cell]=="rubble" and game.sim.rubble_depth.get(cell)==1)
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(cell)
	for i in 1600:
		if game.sim.cells.get(cell)=="floor":break
		game.sim.advance(.05)
		if i%4==0:game._update_fog()
	assert(game.sim.cells[cell]=="floor" and not game.sim.rubble_depth.has(cell) and not game.sim.piles.has(cell),"one shovelling order clears actual layer without producing minerals")
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.cells[cell]=="floor" and not game.sim.rubble_depth.has(cell) and game.world._collapse_bursts.is_empty(),"cleared entrance and no phantom wall effect on reload")
	print("M02_GROUNDED_COLLAPSE_OK: real click; 8 paired contact plumes/chips, passable single-layer rubble, shovelled to floor; before/after saves.")
	print("WALL_COLLAPSE_ANIMATION_OK 18 major, 16 chips, 12 dust, upper course ",start," -> ",mid,"; single reveal, pause, expiry and save")
	quit()
func advance(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim,.05)
		game.hud.render(game.sim)
