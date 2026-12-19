extends SceneTree
# Original Windows start/steady/melt phases, actual T08 tool and alarm.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
var g
var freezes:Array=[]
var contacts:Array=[]
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("t08");g.set_process(false)
	g.sim.defense_freeze_started.connect(func(c):freezes.append(c))
	g.sim.defense_freeze_contact.connect(func(w,m):contacts.append([w,m]))
	act("road",Vector2i(4,7));act("power_station",Vector2i(4,6));act("energy_fence",Vector2i(5,7))
	assert(g.sim.structures[Vector2i(5,7)].powered)
	var post:=Vector2i(10,7)
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0)
	g.hud._miner_buttons["freezer"][0].pressed.emit()
	assert(until(func():return g.sim.workers[0].get("tools",[]).has("freezer"),11.))
	g.world.ground_command.emit(post)
	assert(until(func():return g.sim.workers[0].cell==post,12.))
	g.hud.defense_alert_requested.emit()
	assert(until(func():return g.sim.monsters[0].state=="roaming",18.))
	assert(until(func():return g.sim.monsters[0].has("defense_frozen"),18.))
	assert(freezes.size()==1)
	var held:Vector2=g.sim.monsters[0].pos
	var stock:int=g.sim.crystals
	var ore:int=g.sim.ore
	render()
	var fx:Node3D=g.world._monster_models[0].get_node("ToyFrost")
	var ice:Node3D=fx.get_node("IceBlock")
	assert(fx.visible and ice.scale.y<.40 and fx.get_meta("thaw")==0.)
	assert(g.sim.monsters[0].defense_frozen>1.3)
	assert(contacts==[[0,0]])
	g.sim.advance(.08);g._update_fog();render()
	var pulse:Node3D=g.world._freezer_pulses[0].node
	var ribbon:Node3D=pulse.get_node("Ribbon")
	var tool:Node3D=g.world.miners[0].get_node("Suit/ArmRight/GripRight/FreezerTool")
	assert(pulse.visible and ribbon.visible and tool.visible)
	var beam_transform:=ribbon.transform
	g._open_pause_menu()
	for i in 4:g.world.render(g.sim,.1)
	assert(ribbon.transform.is_equal_approx(beam_transform) and contacts==[[0,0]])
	g._close_pause_menu()
	await capture("pulse",held-Vector2(.6,0))

	g.sim.advance(.05);g._update_fog();render()
	assert(ice.scale.y>.15 and ice.scale.y<.85)
	await capture("start",held)
	g.hud.defense_alert_requested.emit()
	g.sim.advance(.38);g._update_fog();render()
	assert(g.world._freezer_pulses.is_empty() and not pulse.visible)
	assert(is_equal_approx(ice.scale.y,1.) and is_equal_approx(fx.get_meta("growth"),1.) and fx.get_meta("thaw")==0.)
	await capture("held",held)
	var frozen_state:Dictionary=g.sim.monsters[0].duplicate(true)
	var transform:=ice.transform
	var facing:float=g.world._monster_models[0].rotation.y
	var pose:Transform3D=g.world._monster_models[0].get_node("Body").transform
	g._open_pause_menu()
	for i in 5:g.world.render(g.sim,.1)
	assert(ice.transform.is_equal_approx(transform) and g.sim.monsters[0]==frozen_state)
	g._close_pause_menu()
	g.hud.save_requested.emit();assert(Save.read_slot().state.monsters[0]==frozen_state)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	render()
	fx=g.world._monster_models[0].get_node("ToyFrost")
	ice=fx.get_node("IceBlock")
	assert(g.sim.monsters[0]==frozen_state and ice.transform.is_equal_approx(transform) and freezes.size()==1 and g.world._freezer_pulses.is_empty() and contacts==[[0,0]])
	assert(is_equal_approx(g.world._monster_models[0].rotation.y,facing) and g.world._monster_models[0].get_node("Body").transform.is_equal_approx(pose))
	assert(until(func():return g.sim.monsters[0].get("defense_frozen",0.)<=.24,2.))
	render()
	assert(fx.visible and ice.scale.y<.6 and fx.get_meta("thaw")>.3 and fx.get_node("IceChip0").visible)
	assert(g.sim.monsters[0].pos==held and g.sim.crystals==stock and g.sim.ore==ore)
	await capture("melt",held)
	var thaw_transform:=ice.transform
	assert(is_equal_approx(g.world._monster_models[0].rotation.y,facing))
	var chip:Transform3D=fx.get_node("IceChip0").transform
	g.hud.save_requested.emit()
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	render()
	fx=g.world._monster_models[0].get_node("ToyFrost")
	ice=fx.get_node("IceBlock")
	assert(ice.transform.is_equal_approx(thaw_transform) and fx.get_node("IceChip0").transform.is_equal_approx(chip))
	assert(until(func():return not g.sim.monsters[0].has("defense_frozen") and g.sim.monsters[0].pos!=held,2.))
	render()
	assert(not fx.visible and g.sim.crystals==stock and freezes.size()==1 and not g.sim.finished and g.sim.monsters_repelled==0)
	assert(until(func():return g.sim.finished,30.) and g.sim.monsters_repelled==1)
	print("FREEZE_SHELL_FRONTEND_OK actual T08 start, hold, pause, two restores, melt, resume and fence victory")
	quit()
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func render():g.world.render(g.sim,.05);g.hud.render(g.sim)
func capture(label:String,at:Vector2):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var center:=Vector3(at.x,.5,at.y)
	g.world.cam.position=center+Vector3(-3.5,4.65,.10)
	g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)
