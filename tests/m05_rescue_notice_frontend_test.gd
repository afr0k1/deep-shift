extends SceneTree
## Original-style dispatch is tied to actual evacuation, never signal replay on Continue.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const HAZARD := Vector2i(6,7)
var game

func _initialize(): call_deferred("_test")

func _test():
	root.size=Vector2i(1280,720)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m05")
	game.set_process(false)
	var hud=game.hud
	game.world.focus_cell(game.sim.base)
	assert(not hud._rescue_notice_badge.is_visible_in_tree())
	# Set the starting shield to the damage from one real rockfall.
	game.sim.workers[0].shield=25
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(HAZARD)
	for i in 300:
		game.sim.advance(.05)
		game._update_fog()
		if game.sim.workers[0].state=="evacuated": break
	assert(game.sim.workers[0].state=="evacuated" and game._unread_evacuations==1)
	assert(game._last_evacuation_site==HAZARD and game._last_evacuated_miner==0)
	game.world.render(game.sim,.05)
	hud.render(game.sim)
	await process_frame
	assert(hud._rescue_notice_badge.visible and not hud._rescue_notice_panel.visible)
	assert(_focus()==game.sim.base)
	_click(hud._rescue_notice_badge)
	assert(hud._rescue_notice_panel.visible and hud._rescue_notice_detail.text.contains("1 в безопасности"))
	assert(hud.blocks_crew_pointer(hud._rescue_notice_panel.get_global_rect().get_center()))
	var visible_before:Dictionary=game.sim.revealed.duplicate()
	game._open_pause_menu()
	hud._rescue_notice_focus.pressed.emit()
	assert(_focus()==game.sim.base)
	game._close_pause_menu()
	_click(hud._rescue_notice_focus)
	assert(_focus()==HAZARD and game.sim.revealed==visible_before)
	await _capture()
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(800,480)
		await process_frame
		await process_frame
		_fit_check()
	_click(hud._rescue_notice_close)
	assert(game._unread_evacuations==0 and not hud._rescue_notice_badge.visible and not hud._rescue_notice_panel.visible)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[0].state=="evacuated" and not hud._rescue_notice_badge.visible)
	# Exercise the real manual evacuation dialog on an eligible second miner.
	game.menu.mission_selected.emit("m05")
	await process_frame
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(1)
	var button:Button=hud._miner_evacuation
	assert(button.visible and not button.disabled)
	button.pressed.emit()
	assert(game._evacuation_dialog.visible)
	game._evacuation_dialog.get_ok_button().pressed.emit()
	await process_frame
	assert(game.sim.workers[1].state=="evacuated" and game._unread_evacuations==1)
	assert(hud._rescue_notice_badge.visible and not hud._rescue_notice_panel.visible)
	game.menu.mission_selected.emit("m02")
	assert(not hud._rescue_notice_badge.visible and game._unread_evacuations==0)
	print("M05_RESCUE_NOTICE_OK actual rockfall and confirmed teleport, camera click, fog untouched, modal protection, dismissal, Continue, layout")
	quit()

func _focus()->Vector2i:
	var p:Vector3=game.world.center+game.world.pan
	return Vector2i(roundi(p.x),roundi(p.z))

func _click(button:Button):
	assert(button.is_visible_in_tree())
	for down in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.position=button.get_global_rect().get_center()
		mouse.global_position=mouse.position
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.pressed=down
		root.push_input(mouse,true)

func _fit_check():
	var hud=game.hud
	var bounds:=root.get_visible_rect()
	assert(bounds.encloses(hud._rescue_notice_panel.get_global_rect()))
	assert(bounds.encloses(hud._rescue_notice_badge.get_global_rect()))
	assert(not hud._hint.get_global_rect().intersects(hud._rescue_notice_badge.get_global_rect()))
	assert(not hud._rescue_notice_focus.get_global_rect().intersects(hud._rescue_notice_close.get_global_rect()))

func _capture():
	if DisplayServer.get_name()=="headless":return
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[-1].ends_with(".png"):return
	# Frame along the actual gallery; no unrelated asset mock-up.
	var target:=Vector3(HAZARD.x,.5,HAZARD.y)
	game.world.cam.position=target+Vector3(-3.3,4.35,2.1)
	game.world.cam.look_at(target)
	game.world.refresh_cutaway()
	game.light_rig.render(game.sim,game.world.terrain_revision())
	game.loose_resources.render(game.sim)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1])==OK)
