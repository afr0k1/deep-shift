extends "res://tests/erode_primary_relocation_frontend_test.gd"

# A different decision: pay for the old building BEFORE returning it.
# No synthesized money, fabricated structure, imported save or teleport.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var read:bool="read" in OS.get_cmdline_user_args()
	if read:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	else:await launch_row(9,true)
	g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m10")
	if read:
		var old:Dictionary=s.structures[ORIGINAL]
		assert(s.base==FIELD and old.level==1 and old.has("field_store_front") and old.powered and s.cells[ORIGINAL]=="floor" and s.structures[FIELD].level==1)
		assert(s.ore==0 and not s.recovered_hq and not s.primary_relocation_enabled())
		g.world.render(s,0.);assert(g.world.buildings.has(ORIGINAL) and g.world.buildings.has(FIELD));await inspect_store(ORIGINAL);assert(not g.hud._return_action.visible)
		print("M10_PRIMARY_REBUILT_COLD_OK second physical store on former site, both level I, one primary; cash zero and abandoned HQ still hidden");quit();return
	click_tile(Vector2i(4,9),KEY_2);assert(s.ore==0)
	for c in [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5)]:
		click_tile(c,KEY_1);ready("open northern gate "+str(c),func():return s.cells[c] in ["floor","rubble"])
	ready("crew free",func():return s.workers.all(func(w):return w.state=="idle"))
	await press_store();view_tile(FIELD);ready("actual eastern store",func():return s.structures.has(FIELD))
	for c in [Vector2i(2,4),Vector2i(4,4),Vector2i(11,6),Vector2i(19,6),Vector2i(20,6)]:click_tile(c,KEY_1)
	ready("five mined and delivered ore",func():return s.ore==5)
	click_tile(ORIGINAL,KEY_7);assert(s.ore==0 and s.structures[ORIGINAL].level==2 and s.structures[FIELD].level==1)
	ready("all deliveries cleared",func():return s.workers.all(func(w):return w.state=="idle"))
	await inspect_store(FIELD);assert(not g.hud._return_action.disabled);input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
	await dialog_button(g._evacuation_dialog.get_ok_button());assert(s.base==FIELD and s.structures[FIELD].level==1 and s.ore==0 and not s.structures.has(ORIGINAL))
	# Free sites historically require work by a living engineer/worker, even
	# on the former origin. No respawn, no free grade II or second handover.
	for i in s.workers.size():
		var w:Dictionary=s.workers[i];if w.cell!=ORIGINAL:continue
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(i));g.world.ground_command.emit(Vector2i(3,8))
		ready("miner physically clears old deck",func():return w.cell!=ORIGINAL and w.state=="idle")
	await press_store();view_tile(ORIGINAL);assert(s.construction_sites.has(ORIGINAL) and not s.structures.has(ORIGINAL),s.message)
	ready("actual second build over the vacated site",func():return s.structures.has(ORIGINAL))
	assert(s.base==FIELD and s.structures[ORIGINAL].has("field_store_front") and s.structures[ORIGINAL].level==1 and s.structures[FIELD].level==1 and s.ore==0 and not s.recovered_hq)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.base==FIELD and slot.state.structures[ORIGINAL].level==1)
	print("M10_PRIMARY_REBUILT_OK old grade II bought for five; genuinely removed; new main level I; former site rebuilt from ground by miner, also level I; tick ",s.elapsed_ticks);quit()
