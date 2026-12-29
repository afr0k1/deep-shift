extends SceneTree

const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game:Node
var world:Node
var hits:Array[Vector2i]=[]
var moves:Array[Vector2i]=[]
var checks:=0

func _initialize()->void:
	call_deferred("_test")

func _contact(id:int,p:Vector2,pressed:bool,cancel:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=pressed
	e.canceled=cancel
	root.push_input(e,true)

func _drag(id:int,a:Vector2,b:Vector2)->void:
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=b
	e.relative=b-a
	root.push_input(e,true)

func _gui_tap(button:Button)->void:
	var position:=button.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0;e.position=position;e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame

func _check(condition:bool, description:String)->bool:
	if not condition:
		push_error(description)
		quit(1)
		return false
	checks+=1
	return true

func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	world=game.world
	await process_frame
	world.touch_modal=false
	world.tile_pressed.connect(func(cell):hits.append(cell))
	world.ground_command.connect(func(cell):moves.append(cell))
	var dry:=Vector2i(5,4)
	var p:Vector2=world.cam.unproject_position(Vector3(dry.x,.03,dry.y))
	if not _check(world.touch_enabled and not world._is_crew_pointer_blocked(p),"touch test enabled and target in field"):return
	_contact(0,p,true)
	if not _check(hits.is_empty(),"no early order"):return
	_contact(0,p,false)
	if not _check(hits==[dry],"tap exactly one existing terrain action"):return
	var old_pan:Vector3=world.pan
	_contact(0,p,true);_drag(0,p,p+Vector2(70,0));_contact(0,p+Vector2(70,0),false)
	if not _check(hits.size()==1 and not old_pan.is_equal_approx(world.pan),"drag pans without order"):return
	var z:float=world.zoom
	var q:=root.get_visible_rect().size*Vector2(.58,.42)
	_contact(0,q-Vector2(30,0),true);_contact(1,q+Vector2(30,0),true)
	_drag(1,q+Vector2(30,0),q+Vector2(80,0))
	_contact(1,q+Vector2(80,0),false);_contact(0,q-Vector2(30,0),false)
	if not _check(world.zoom>z and hits.size()==1,"pinch zooms without latent order"):return
	_contact(0,q,true);_contact(0,q,false,true)
	if not _check(hits.size()==1,"canceled touch ignored"):return
	var ink:Vector2=game.hud._foot.get_global_rect().position+Vector2(4,4)
	_contact(0,ink,true);_drag(0,ink,q);_contact(0,q,false)
	if not _check(hits.size()==1,"HUD-origin contact cannot order"):return
	world.touch_modal=true
	_contact(0,q,true);_contact(0,q,false)
	if not _check(hits.size()==1,"modal blocks touch"):return
	world.touch_modal=false
	world._frame_board(game.sim)
	var bounds:=Rect2(world.cam.unproject_position(world.miners[0].position+Vector3.UP*.3),Vector2.ZERO)
	for i in range(1,game.sim.workers.size()):
		bounds=bounds.expand(world.cam.unproject_position(world.miners[i].position+Vector3.UP*.3))
	var a:=bounds.position-Vector2(12,12)
	var b:=bounds.end+Vector2(17,17)
	game._view_action("touch_group")
	_contact(0,a,true);_drag(0,a,b);_contact(0,b,false)
	if not _check(world.crew_box_indices.size()>=2 and world.touch_mode=="tap","mobile group drag selects real visible crew"):return
	world.clear_crew_box()
	await _gui_tap(game.hud._touch_keys["touch_camera"])
	if not _check(game.hud.touch_camera_menu_open(),"real GUI touch opens camera menu"):return
	var camera_before:int=world.camera_worker
	game.hud._touch_camera_menu.get_popup().id_pressed.emit(1)
	game.hud._touch_camera_menu.get_popup().hide()
	if not _check(camera_before!=world.camera_worker,"camera menu next worker works"):return
	game.hud._touch_camera_menu.get_popup().id_pressed.emit(2)
	if not _check(world._auto_frame,"camera menu restores overview framing"):return
	await _gui_tap(game.hud._touch_keys["touch_move"])
	if not _check(world.touch_mode=="move","move button arms order"):return
	world.selected_miner=0
	world._frame_board(game.sim)
	p=world.cam.unproject_position(Vector3(dry.x,.03,dry.y))
	_contact(0,p,true);_contact(0,p,false)
	if not _check(moves==[dry] and world.touch_mode=="tap","move dispatch and clears one-shot mode"):return
	var emu:=InputEventMouseButton.new()
	emu.device=InputEvent.DEVICE_ID_EMULATION
	emu.position=p
	emu.global_position=p
	emu.button_index=MOUSE_BUTTON_LEFT
	emu.pressed=true
	root.push_input(emu,true)
	emu.pressed=false
	root.push_input(emu,true)
	if not _check(hits.size()==1,"touch-emulated mouse cannot issue duplicate terrain order"):return
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if not _check(game.paused and game.pause_menu.visible and not game._valid_slot().is_empty(),"background pauses and saves actual mission"):return
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if not _check(not game.pause_menu.visible,"system back closes pause menu"):return
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if not _check(game.pause_menu.visible and game.paused,"system back opens pause menu"):return
	game._close_pause_menu()
	await process_frame
	game.sim.workers[0].driver=true
	game._on_miner_pressed(0)
	await process_frame
	if not _check(game.hud._miner_rename_allowed,"trained miner name available via label"):return
	var label_event:=InputEventMouseButton.new()
	label_event.device=InputEvent.DEVICE_ID_EMULATION
	label_event.button_index=MOUSE_BUTTON_LEFT
	label_event.pressed=false
	game.hud._miner_label.gui_input.emit(label_event)
	if not _check(game._name_dialog.visible,"mobile label opens original naming dialog"):return
	game._name_edit.text="Искра"
	game._confirm_worker_name()
	if not _check(game._worker_names.get(0,"")=="Искра","mobile name committed by original action"):return
	await process_frame
	for size in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,600)]:
		root.size=size
		await process_frame
		game.hud._layout()
		for key in game.hud._touch_keys.values():
			if not _check(root.get_visible_rect().encloses(key.get_global_rect()),"touch control within viewport %s"%size):return
		if not _check(not game.hud._rail.get_global_rect().intersects(game.hud._steering.get_global_rect()),"rail doesn't overlap touch commands %s"%size):return
	print("ANDROID_TOUCH_OK checks=",checks)
	quit()
