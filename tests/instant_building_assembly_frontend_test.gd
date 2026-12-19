extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Save:=preload("res://game/mission_save.gd")
const POWER:=Vector2i(3,11)
const PAD:=Vector2i(4,11)
var game:Node

func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys();game.menu.mission_selected.emit("m07")
	assert(not game.sim.staged_build and game.world._assembly_jobs.is_empty())
	var before:Vector2i=Vector2i(game.sim.ore,game.sim.crystals)
	act("power_station",POWER);act("teleport_pad",PAD)
	assert(game.sim.structures[POWER].kind=="power_station" and game.sim.structures[PAD].kind=="teleport_pad")
	assert(game.sim.structures[POWER].powered and game.sim.structures[PAD].powered)
	assert(game.sim.construction_sites.is_empty() and Vector2i(game.sim.ore,game.sim.crystals)!=before)
	game.world.render(game.sim,.05)
	assert(game.world._assembly_jobs.has(POWER) and game.world._assembly_jobs.has(PAD))
	var power:Dictionary=game.world._assembly_jobs[POWER]
	var pad:Dictionary=game.world._assembly_jobs[PAD]
	assert(not power.model.visible and not pad.model.visible)
	for frame in 24:
		game.sim.advance(1./30.);game._update_fog()
		game.world.render(game.sim,1./30.)
	assert(power.node.find_child("Coil",true,false).visible and pad.node.find_child("Emitter2",true,false).visible)
	if DisplayServer.get_name()!="headless":
		var center:=Vector3(3.55,.87,10.94)
		game.hud.render(game.sim);game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		game.world.cam.position=center+Vector3(1.7,2.4,2.4);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(game.sim.structures[POWER].powered and game.sim.structures[PAD].powered)
	game.hud.save_requested.emit();assert(Save.read_slot().state.structures.has(PAD))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.world._assembly_jobs.is_empty() and game.world.buildings[PAD].node.get_child(0).visible)
	act("teleport_pad",PAD);game.world.render(game.sim,.05)
	assert(game.world._assembly_jobs.is_empty(),"duplicate placement is not a new event")
	print("INSTANT_BUILDING_ASSEMBLY_OK genuine M07 clicks and powered game state immediate while visuals build, no save replay")
	quit()
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)
