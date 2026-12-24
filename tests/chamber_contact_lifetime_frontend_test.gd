extends SceneTree
# Standard native menu, orders, clock, M key and HUD radar button. No edits to save/sim state.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var g
var changes:Array=[]
var observed_closed:=0.
func _initialize():call_deferred("go")
func key(code:Key)->void:
	var event:=InputEventKey.new()
	event.keycode=code;event.pressed=true
	g._unhandled_key_input(event)
func drill(cell:Vector2i)->void:
	g.hud.select_mode("dig");g.world.tile_pressed.emit(cell)
	for i in 2000:
		if g.sim.cells[cell] in ["floor","rubble"]:break
		g.sim.advance(.05);g._update_fog()
	g._process(0.)
	assert(g.sim.cells[cell] in ["floor","rubble"] and not g.sim.finished and not g.sim.failed)
func grab(label:String):
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():return
	g.world.render(g.sim);g.light_rig.render(g.sim,g.world.terrain_revision());g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]+"/"+label+".png")==OK)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.menu.mission_selected.emit("m01")
	var r=g.radar
	r.discovery_pending_changed.connect(func(v):changes.append(v))
	var first:=Vector2i(4,4);var second:=Vector2i(11,2);var secret:=Vector2i(17,10)
	assert(not r.visible and not g.hud._radar_unread and not g.sim.revealed.has(secret))
	drill(first);assert(g.hud._radar_unread and not r.visible and r._discovered.size()>=3)
	var initial:Dictionary=r._discovered.duplicate()
	for i in 45:g._process(.1)
	observed_closed=4.5
	assert(is_equal_approx(r._sweep,2.2) and r._discovered==initial and changes==[true])
	assert(not r._discovered.has(secret) and not g.sim.revealed.has(secret))
	# A second physical breach replaces the pending first one; no queue, no fog leaks.
	drill(second);assert(g.hud._radar_unread and changes==[true])
	assert(r._discovered.has(Vector2i(15,4)) and not r._discovered.has(secret))
	for c in r._discovered:assert(not initial.has(c) and g.sim.revealed.has(c))
	g.world.focus_cell(second,7.2,2.4)
	await grab("closed")
	var pan:Vector3=g.world.pan
	key(KEY_M);assert(r.visible and not g.hud._radar_unread and changes==[true,false])
	assert(is_equal_approx(r._sweep,2.2) and not r._tracking and g.world.pan.is_equal_approx(pan))
	await grab("open")
	# The normal pause menu freezes a visible pulse; closing the map doesn't reset or replay it.
	g._open_pause_menu()
	for i in 35:g._process(.1)
	assert(is_equal_approx(r._sweep,2.2));g._close_pause_menu()
	for i in 7:g._process(.1)
	assert(is_equal_approx(r._sweep,1.5))
	g.hud._radar_key.pressed.emit();assert(not r.visible and not g.hud._radar_unread)
	for i in 30:g._process(.1)
	assert(is_equal_approx(r._sweep,1.5))
	g.hud._radar_key.pressed.emit();assert(r.visible and is_equal_approx(r._sweep,1.5))
	for i in 18:g._process(.1)
	assert(r._discovered.is_empty() and r._sweep==0. and changes==[true,false])
	g.hud._radar_key.pressed.emit()
	drill(Vector2i(19,8));assert(g.sim.revealed.has(secret) and g.hud._radar_unread)
	g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.revealed.has(secret) and not g.hud._radar_unread and r._discovered.is_empty())
	# M02 stock reserve is actionable only after actually mining that wall.
	g.hud.menu_requested.emit();g.completed=["m01"];g.menu.mission_selected.emit("m02")
	assert(g.current_id=="m02" and not r.visible and not g.hud._radar_unread)
	assert(not g.sim.revealed.has(Campaign.PATH_TO_POWER_RESERVE))
	drill(Campaign.PATH_TO_POWER_GATE);assert(g.sim.revealed.has(Campaign.PATH_TO_POWER_RESERVE))
	assert(g.hud._radar_unread and r._discovered.has(Campaign.PATH_TO_POWER_RESERVE))
	assert(g.sim._route(g.sim.base,Campaign.PATH_TO_POWER_RESERVE,false)!=null)
	print("CHAMBER_CONTACT_OK: M01 three real openings; M02 actual reachable reserve; 4.5s hidden, 3.5s pause, 2.2s visible, no fog leaks, unchanged camera, no replay after save.")
	quit()
