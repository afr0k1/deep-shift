extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
var g
var hits:Array=[]
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("t08");g.set_process(false)
	g.sim.defense_pusher_contact.connect(func(w,m,d):hits.append([w,m,d]))
	act("road",Vector2i(4,7));act("power_station",Vector2i(4,6));act("energy_fence",Vector2i(5,7))
	assert(g.sim.structures[Vector2i(5,7)].powered)
	var post:=Vector2i(10,7)
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0)
	var button:Button=g.hud._miner_buttons["pusher"][0]
	assert(button.visible and not button.disabled)
	button.pressed.emit()
	assert(g.sim.workers[0].state=="fetching_tool" and g.sim.workers[0].tool_pending=="pusher")
	g.hud.save_requested.emit();assert(Save.read_slot().state.workers[0].tool_pending=="pusher")
	assert(until(func():return g.sim.workers[0].get("tools",[]).has("pusher"),10.))
	g.world.ground_command.emit(post)
	assert(until(func():return g.sim.workers[0].cell==post,10.))
	assert(until(func():return g.sim.monsters[0].pos.x<12.15,30.))
	assert(hits.is_empty() and not g.sim.defense_alert_active)
	g.hud.defense_alert_requested.emit()
	assert(until(func():return not hits.is_empty(),4.))
	assert(hits.size()==1 and hits[0][0]==0 and hits[0][1]==0 and is_equal_approx(hits[0][2],.50))
	assert(g.sim.monsters[0].state=="roaming" and not g.sim.monsters[0].repelled and g.sim.monsters_repelled==0)
	assert(not g.sim.monsters[0].has("defense_frozen"))
	var held:Vector2=g.sim.monsters[0].pos
	var stock:int=g.sim.crystals
	g.sim.advance(.08);g._update_fog();render()
	var pulse:Node3D=g.world._freezer_pulses[0].node
	assert(pulse.get_node("Ribbon").visible and g.world.miners[0].get_node("Suit/ArmRight/GripRight/PusherTool").visible)
	var stage:Dictionary=g.sim.monsters[0].duplicate(true)
	var pose:Transform3D=pulse.get_node("Ribbon").transform
	g._open_pause_menu()
	for i in 4:g.world.render(g.sim,.1)
	assert(pulse.get_node("Ribbon").transform.is_equal_approx(pose) and g.sim.monsters[0]==stage)
	g._close_pause_menu()
	await capture(held-Vector2(.6,0))
	g.hud.defense_alert_requested.emit()
	g.hud.save_requested.emit()
	assert(Save.read_slot().state.monsters[0]==stage)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	render()
	assert(not g.sim.defense_alert_active and g.sim.monsters[0]==stage and g.world._freezer_pulses.is_empty())
	assert(until(func():return not g.sim.monsters[0].has("pusher_recovery") and g.sim.monsters[0].pos!=held,2.))
	assert(g.sim.crystals==stock and g.sim.monsters_repelled==0 and hits.size()==1)
	assert(until(func():return g.sim.finished,30.) and g.sim.monsters_repelled==1)
	print("T08_PUSHER_OK physical tool fetch, alert-only, bounded shove %.3f tiles, pause, Save/Continue, fence-only victory"%hits[0][2])
	quit()
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func render():g.world.render(g.sim,.05);g.hud.render(g.sim)
func capture(at:Vector2):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var center:=Vector3(at.x,.5,at.y)
	g.world.cam.position=center+Vector3(-3.5,4.65,.10)
	g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1])==OK)
