extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var g
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("t02");g.set_process(false)
	var depot:Vector2i=g.sim.base
	var start:=depot+Vector2i.UP
	g.world.miner_pressed.emit(0)
	g.world.ground_command.emit(start)
	assert(until(func():return g.sim.workers[0].cell==start and g.sim.workers[0].state=="idle",8.))
	g.world.miner_pressed.emit(0)
	var button:Button=g.hud._miner_buttons["drill"][0]
	assert(button.visible and not button.disabled)
	button.pressed.emit()
	refresh()
	assert(not g.world._depot_pickup_active(g.sim,g.sim.workers[0]))
	assert(until(func():return g.world._depot_pickup_active(g.sim,g.sim.workers[0]) and g.sim.workers[0].progress>=.50,8.))
	refresh()
	var drill:=hand("DrillTool")
	assert(drill.visible and not g.sim.workers[0].get("tools",[]).has("drill"))
	var before:float=g.sim.workers[0].progress
	var reach:float=g.world.miners[0].get_meta("handle_reach")
	assert(reach>.65 and is_equal_approx(g.world.miners[0].rotation.y,PI))
	g._open_pause_menu()
	for step in 3:refresh()
	assert(g.sim.workers[0].progress==before and drill.visible)
	g._close_pause_menu()
	await capture(depot)
	assert(g._save_current_mission())
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	refresh()
	assert(g.world.visible and g.sim.workers[0].progress==before and hand("DrillTool").visible)
	assert(until(func():return g.sim.workers[0].get("tools",[]).has("drill"),2.))
	assert(g.sim.workers[0].get("tools",[]).count("drill")==1 and not g.sim.workers[0].has("tool_pending"))
	refresh()
	assert(not g.world._depot_pickup_active(g.sim,g.sim.workers[0]))
	g.world.miner_pressed.emit(0)
	button=g.hud._miner_buttons["shovel"][0]
	assert(button.visible and not button.disabled)
	button.pressed.emit()
	assert(until(func():return g.world._depot_pickup_active(g.sim,g.sim.workers[0]) and g.sim.workers[0].progress>=.50,8.))
	refresh()
	assert(hand("ShovelTool").visible and not hand("DrillTool").visible)
	assert(until(func():return g.sim.workers[0].get("tools",[]).has("shovel"),2.))
	print("T02_TOOL_PICKUP_OK actual depot arrival, held drill and shovel, pause and Continue, one inventory update")
	quit()
func hand(name_:String)->Node3D:
	return g.world.miners[0].get_node("Suit/ArmRight/GripRight/"+name_)
func refresh():
	g.world.render(g.sim,.05);g._sync_structure_inspection();g.hud.render(g.sim)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func capture(cell:Vector2i):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var target:=Vector3(cell.x,.55,cell.y)
	g.world.cam.position=target+Vector3(-1.75,2.50,2.8)
	g.world.cam.look_at(target);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1])==OK)
