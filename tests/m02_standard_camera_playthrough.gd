extends "support/screen_player.gd"
# From a fresh campaign: actually earn M01 then play the M02 build through to victory.
const Save=preload("res://game/mission_save.gd")
const GATE=Campaign.PATH_TO_POWER_GATE
const POOL=Campaign.PATH_TO_POWER_RESERVE
const ROAD=Vector2i(1,4)
const PAD=Vector2i(1,3)
var ROAD2=Vector2i(2,5)
var PLANT=Vector2i(2,6)
var build_and_haul:=false
func observe_step(phase:String,_frames:int):
	if phase=="pad" and g.sim.workers.any(func(w):return w.state=="supply_deliver" and w.supply_site==PAD) and g.sim.workers.any(func(w):return w.state in ["collecting","hauling"]):
		build_and_haul=true
func visible_site(kind:String,prefer:Vector2i)->Vector2i:
	var candidates:Array=[prefer]
	for c in g.sim.cells.keys():
		if c!=prefer:candidates.append(c)
	candidates.sort_custom(func(a,b):return a.distance_squared_to(prefer)<b.distance_squared_to(prefer))
	for c in candidates:
		if g.sim.single_cell_placement_preview(c,kind).get("role","")=="valid" and screen_cell(c).is_finite():
			return c
	return Vector2i(-1,-1)
func go():
	var box:=OS.get_environment("DEEP_SHIFT_TEST_VIEWPORT").split("x")
	root.size=Vector2i(int(box[0]),int(box[1])) if box.size()==2 else Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
	g=Game.instantiate();root.add_child(g);await process_frame
	# Earn the M02 unlock by actually playing M01; the runner never changes campaign flags.
	g.set_process(false)
	assert(not g.completed.has("m01") and not g.completed.has("m02"),"Use a new private XDG_DATA_HOME: fresh real unlock expected")
	await launch_row(0)
	assert(g.current_id=="m01")
	cell(Vector2i(4,4),KEY_1)
	clock_until("M01 opening",func():return g.sim.revealed.has(g.sim.base),80.)
	key(KEY_F5)
	var slot_snapshot := FileAccess.get_file_as_bytes(Save.SLOT)
	assert(not slot_snapshot.is_empty())
	for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3)]:
		assert(g.sim.revealed.has(c));cell(c,KEY_1)
	cell(Vector2i(11,2),KEY_1)
	clock_until("M01 eastern chamber",func():return g.sim.revealed.has(Vector2i(15,2)),190.)
	for c in [Vector2i(15,2),Vector2i(16,5),Vector2i(18,3)]:
		assert(g.sim.revealed.has(c));cell(c,KEY_1)
	clock_until("M01 honest unlock",func():return g.sim.finished and g.completed.has("m01"),510.)
	g._process(.01);await process_frame;await process_frame
	if "new-branch" in OS.get_cmdline_user_args():
		await preload("res://tests/support/campaign_branch_checks.gd").verify(self,g,["m02","m03"],true)
		var list_button:Button
		for node in g.menu._content.get_children():
			if node is Button and node.text=="Кампания":list_button=node
		input_click(list_button.get_global_rect().get_center());await process_frame;await process_frame
	else:input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
	assert(g.menu.visible and g.menu._page=="mission" and root.gui_get_focus_owner()==g.menu._rows[1])
	assert(g.menu._brief.get_child(0).get_child(2).text == Campaign.entry("m02",g.completed).objective)
	await shot("00-M01-to-M02")
	assert(FileAccess.get_file_as_bytes(Save.SLOT)==slot_snapshot)
	await launch_row(1)
	assert(g.current_id=="m02" and g.world.visible)
	key(KEY_ESCAPE);await process_frame
	input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame
	assert(g.menu._page=="home" and g.menu._continue_button.text=="Продолжить ручное сохранение")
	assert(g.menu._checkpoint_label.text=="Driller Night! · уже пройдена")
	await shot("00-completed-manual-slot")
	assert(FileAccess.get_file_as_bytes(Save.SLOT)==slot_snapshot)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	assert(g.current_id=="m01" and not g.sim.finished and g.completed.has("m01"))
	key(KEY_ESCAPE);await process_frame
	input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame
	assert(g.menu.visible and g.menu._page=="home")
	await launch_row(1)
	print("M01_ORDINARY_UNLOCK_OK five stored crystals; campaign button now permits M02")
	frame=0;diary.clear()
	assert(g.current_id=="m02" and g.world.view_mode=="top" and not g.sim.revealed.has(POOL))
	g.set_process(false);g._process(0.);await shot("01-start")
	var recruited:=OS.get_environment("DEEP_SHIFT_TEST_REINFORCEMENT")=="1"
	var starters:int=g.sim.workers.size()
	if recruited:
		assert(g.sim.allowed_modes==["dig","road","power_station","teleport_pad","upgrade","collect","request_reinforcement"] and g.sim.oxygen_remaining<0)
		cell(g.sim.base,KEY_1);await process_frame
		var b:Button=g.hud._reinforcement_button
		assert(b.is_visible_in_tree() and not b.disabled)
		var stock:=[g.sim.ore,g.sim.crystals]
		input_click(b.get_global_rect().get_center());input_click(b.get_global_rect().get_center());await process_frame
		assert(b.disabled and g.sim.workers.size()==starters and not g.sim.pending_reinforcement.is_empty() and [g.sim.ore,g.sim.crystals]==stock)
		clock_until("M02 recruitment pending",func():return g.sim.pending_reinforcement.remaining<.85,5.)
		var pending:Dictionary=g.sim.pending_reinforcement.duplicate(true)
		key(KEY_F5);key(KEY_ESCAPE);await process_frame;await process_frame
		assert(g.pause_menu.visible)
		input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame
		assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		assert(g.current_id=="m02" and g.sim.pending_reinforcement==pending and g.sim.workers.size()==starters)
		clock_until("M02 physical continued arrival",func():return g.sim.workers.size()==starters+1,5.)
		assert(g.sim.pending_reinforcement.is_empty() and g.sim.workers[starters].cell.distance_to(g.sim.base)==1. and not g.sim.revealed.has(POOL))
		print("M02_REINFORCEMENT_CONTINUE_OK one actual arrival, no cost/double order/fog leak")
	cell(g.sim.base,KEY_7)
	assert(g.sim.structures[g.sim.base].level==2)
	# The extra worker may emerge on the preferred road. The existing
	# placement guard rejects overlap; in this scenario the worker has
	# already been assigned collection, so normal waiting clears the bay.
	if recruited and g.sim.workers.any(func(w):return w.cell==ROAD):
		cell(ROAD,KEY_2)
		assert(not g.sim.construction_sites.has(ROAD) and g.sim.message.contains("освободит клетку"))
		assert(g.sim.workers[starters].state=="collecting",str(g.sim.workers[starters]))
		clock_until("new miner physically clears construction bay on normal collection",func():return not g.sim.workers.any(func(w):return w.cell==ROAD),20.)
		print("M02_RECRUIT_BAY_CLEAR_OK occupied placement denied; natural collection clears the cell before retry")
	cell(ROAD,KEY_2);clock_until("connected first road",func():return g.sim.roads.get(ROAD,false),100.)
	# Follow the optional, visible gate route rather than knowledge of a hidden mineral cell.
	cell(GATE,KEY_1)
	clock_until("drill",func():return g.sim.workers.any(func(w):return w.target==GATE and w.state=="digging" and w.progress>.30),125.)
	await shot("02-drilling")
	clock_until("new chamber",func():return g.sim.revealed.has(POOL),55.)
	assert(g.sim.piles[POOL].ore==12 and g.sim.piles[POOL].crystal==2)
	await shot("03-breach")
	cell(POOL,KEY_G)
	cell(PAD,KEY_4)
	clock_until("pad",func():return g.sim.structures.has(PAD),165.)
	# The pad is connected but initially lacks a generating station. Don't call this a cut cable.
	key(KEY_1)
	var pad_point:=screen_cell(PAD);var move:=InputEventMouseMotion.new();move.position=pad_point;root.push_input(move,true);g._process(0.)
	print("M02_CONNECTIVITY_LABEL connected=",g.sim._connected.has(PAD)," pow=",g.sim.structures[PAD].powered," label=",g.world._field_tip.text)
	assert(g.sim._connected.has(PAD) and not g.sim.structures[PAD].powered)
	assert(g.world._field_tip.visible and "В сети, нет питания" in g.world._field_tip.text)
	await shot("03b-pad-waiting-for-power")
	assert(build_and_haul,"Paid build and selected mineral haul should both progress")
	cell(PAD,KEY_7);assert(g.sim.structures[PAD].level==2)
	ROAD2=visible_site("road",ROAD2);assert(ROAD2!=Vector2i(-1,-1));cell(ROAD2,KEY_2);assert(g.sim.construction_sites.has(ROAD2))
	clock_until("network by pad",func():return g.sim.roads.get(ROAD2,false),120.)
	clock_until("mineral stock",func():return g.sim.crystals>=2 and g.sim.ore>=12,600.)
	await shot("04-stock")
	PLANT=visible_site("power_station",PLANT);assert(PLANT!=Vector2i(-1,-1));cell(PLANT,KEY_3);assert(g.sim.construction_sites.has(PLANT))
	clock_until("physical supplies to station",func():return g.sim.workers.any(func(w):return w.state=="supply_deliver" and w.supply_site==PLANT and w.cargo=="ore"),180.)
	await shot("05-build")
	var ore:int=g.sim.ore;var crystals:int=g.sim.crystals
	var site_before:Dictionary=g.sim.construction_sites[PLANT].duplicate(true)
	var workers_before:Array=g.sim.workers.map(func(w):return [w.state,w.cargo,w.supply_site,w.cell])
	await process_frame
	key(KEY_F5);key(KEY_ESCAPE)
	await process_frame;await process_frame
	assert(g.pause_menu.visible)
	input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame
	assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	assert(g.current_id=="m02" and g.sim.ore==ore and g.sim.crystals==crystals and g.sim.construction_sites.has(PLANT))
	assert(site_before==g.sim.construction_sites[PLANT] and workers_before==g.sim.workers.map(func(w):return [w.state,w.cargo,w.supply_site,w.cell]))
	if "write-failure-seed" in OS.get_cmdline_user_args():
		assert(g.completed==["m01"] and not g.sim.finished and FileAccess.file_exists(Save.SLOT))
		print("CAMPAIGN_SAVE_FAILURE_NATIVE_SEED: M01 earned, M02 F5 in physical construction")
		quit();return
	clock_until("powered station and victory",func():return g.sim.finished and g.sim.structures[PLANT].powered,180.)
	assert(g._power_arrival.active() and not g.hud._victory.visible)
	for i in 24:g._process(1./30.)
	await shot("06-beam")
	for i in 45:g._process(1./30.)
	assert(g.hud._victory.visible)
	await shot("06-victory")
	assert(g.sim.workers.size()==starters+(1 if recruited else 0))
	print("M02_REINFORCEMENT_ROUTE_MODE ", "with recruit" if recruited else "no recruit",", crew ",g.sim.workers.size())
	print("M02_STANDARD_VIEW_OK ",diary," camera=",g.world.cam.position," ore=",g.sim.ore," crystal=",g.sim.crystals)
	if "old-branch" in OS.get_cmdline_user_args() or "new-branch" in OS.get_cmdline_user_args():
		assert(g.completed==["m01","m02"] and not Campaign.entry("m04",["m01"]).unlocked and Campaign.entry("m04",g.completed).unlocked)
		var unchanged:=FileAccess.get_file_as_bytes(Save.SLOT)
		if "old-branch" in OS.get_cmdline_user_args():
			input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame;await process_frame
			assert(g.menu._page=="mission" and root.gui_get_focus_owner()==g.menu._rows[2]);print("M02_OLD_RESULT_POINTS_TO_OLD_SIBLING_OK")
		else:
			await preload("res://tests/support/campaign_branch_checks.gd").verify(self,g,["m04","m05","m06"],true)
			assert(g.menu._rows[2].text=="• 03" and g.menu._rows[6].text=="○ 07")
			input_click(g.menu._rows[5].get_global_rect().get_center());await process_frame
			var start:Button
			for node in g.menu._brief.get_child(0).get_children():
				if node is Button and node.text=="Начать вылазку":start=node
			assert(start!=null and not start.disabled);input_click(start.get_global_rect().get_center());await process_frame
			assert(g.current_id=="m06" and g.completed==["m01","m02"] and g._opened_by_report.is_empty() and g.hud._report_menu.text=="К списку миссий")
			print("M02_CHOSE_ALTERNATE_NEW_EXPEDITION_M06_OK")
		assert(unchanged==FileAccess.get_file_as_bytes(Save.SLOT))
	g.queue_free();await process_frame;await process_frame;quit()
