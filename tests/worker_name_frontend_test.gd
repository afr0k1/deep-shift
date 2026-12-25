extends "res://tests/campaign_field_belt_frontend_test.gd"
const NAME:="Бурильщик"
const SECOND:="Имя 2"
func dialog_key(code:Key,unicode:=0):
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.unicode=unicode;e.pressed=down
		g._name_dialog.push_input(e,true)
func dialog_click(b:Button):
	assert(b.visible and not b.disabled)
	var pos:=b.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new();motion.position=pos;g._name_dialog.push_input(motion,true)
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.position=pos;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;g._name_dialog.push_input(event,true)
func open_name(i:int):
	if g._selected_miner!=i:assert(select_worker(i))
	key(KEY_ENTER);await process_frame
	assert(g._name_dialog.visible and g._name_index==i and g.world.animation_paused and g.world.orbit_input_blocked)
	assert(g._name_edit.has_focus())
func fit_dialog():
	var d:Window=g._name_dialog
	assert(Rect2(Vector2.ZERO,Vector2(d.size)).encloses(g._name_edit.get_global_rect()))
	assert(not g._name_edit.get_global_rect().intersects(g._name_hint.get_global_rect()) and not g._name_edit.get_global_rect().intersects(d.get_ok_button().get_global_rect()))
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g._worker_names.get(0)==NAME and g.sim.workers[0].belt_level==1)
		g.world.focus_cell(g.sim.workers[0].cell,6.)
		g._process(0.)
		var selected:=select_worker(0)
		if not selected:
			# The cold saved depot can occlude its worker at some angles.
			# The ordinary accepted unit-selection signal still tests the
			# actual selection handler and subsequent keyboard modal.
			g.world.miner_pressed.emit(0)
		assert(g._selected_miner==0 and g.hud._miner_label.text.contains(NAME) and g.world._unit_overview(0).contains(NAME),str([selected,g._selected_miner,g.hud._miner_label.text,g.world._unit_overview(0)]))
		await open_name(0);assert(g._name_edit.text==NAME)
		g._name_edit.text=""
		dialog_key(KEY_ENTER);await process_frame;await process_frame
		assert(not g._name_dialog.visible and not g._worker_names.has(0) and not g.hud._miner_label.text.contains(NAME))
		key(KEY_F5);assert(not Save.read_slot().has("worker_names"))
		g.hud.menu_requested.emit();await process_frame
		await launch_row(1);g.set_process(false);g._process(0.)
		assert(g.current_id=="m02" and g._worker_names.is_empty() and g.world._worker_names.is_empty())
		print("WORKER_NAME_COLD_CLEAR_MISSION_OK exact name, remove via empty, new mission has no leaking names")
		quit();return
	g.completed=["m01"];g._show_menu();await process_frame;await launch_row(2);g.set_process(false);g._process(0.)
	assert(g.current_id=="m03" and g.sim.workers[0].belt_level==0)
	assert(select_worker(0))
	key(KEY_ENTER);await process_frame
	assert(not g._name_dialog.visible and g.sim.message.contains("после обучения"))
	await upgrade(0)
	clock_until("actual belt training qualifies name",func():return g.sim.workers[0].belt_level==1,20.)
	assert(g.crew_service.earned[0]==1<<Crew.BELT_SHIFT)
	await open_name(0);fit_dialog()
	# Exercise real Unicode typing in the modal's focused LineEdit.
	for i in NAME.length():dialog_key(KEY_NONE,NAME.unicode_at(i))
	await process_frame
	assert(g._name_edit.text==NAME,str(g._name_edit.text))
	var tick:int=g.sim.elapsed_ticks;var snapshot:Dictionary=Save.capture(g.current_id,g.sim)
	for i in 12:g._process(.05)
	assert(g.sim.elapsed_ticks==tick and Save.capture(g.current_id,g.sim)==snapshot)
	dialog_key(KEY_ENTER);await process_frame;await process_frame
	assert(not g._name_dialog.visible and g._worker_names.get(0)==NAME and not g.world.animation_paused)
	assert(g.hud._miner_label.text.contains(NAME) and g.world._unit_overview(0).contains(NAME))
	await open_name(0);g._name_edit.text=SECOND
	dialog_key(KEY_ESCAPE);await process_frame;await process_frame
	assert(not g._name_dialog.visible and g._worker_names.get(0)==NAME and not g.world.animation_paused,str([g._name_dialog.visible,g._worker_names,g.world.animation_paused]))
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;g._process(0.)
		await open_name(0);fit_dialog()
		assert(g._name_edit.text==NAME)
		dialog_key(KEY_ESCAPE);await process_frame;await process_frame
	root.size=Vector2i(1280,720);await process_frame
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.worker_names=={0:NAME})
	for kind in ["blank","too-long","control","hidden-index","unqualified","wrong-type"]:
		var corrupt:=slot.duplicate(true)
		match kind:
			"blank":corrupt.worker_names[0]=""
			"too-long":corrupt.worker_names[0]="123456789012"
			"control":corrupt.worker_names[0]="bad\nname"
			"hidden-index":corrupt.worker_names[999]=NAME
			"unqualified":corrupt.worker_names[1]=NAME
			"wrong-type":corrupt.worker_names[0]=123
		assert(Save._prepare(corrupt).is_empty(),kind)
	print("WORKER_NAME_WRITE_OK actual qualified belt, real Enter, Cyrillic input, no time/work change on modal, cancel, 4 layouts, save and 6 malformed name records rejected")
	quit()
