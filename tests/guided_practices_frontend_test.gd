extends "res://tests/support/screen_player.gd"
## Four separate headless/native GUI processes sharing an isolated QA XDG profile:
## lesson, super, laser, cold. All earned victories use actual simulated work.
const Save=preload("res://game/mission_save.gd")
const SUPER:=Vector2i(6,5)
const PLANT:=Vector2i(4,3)
const SUPPORT:=Vector2i(4,4)
const LASER:=Vector2i(5,3)
const HARD:=Vector2i(7,3)
const CRYSTAL:=Vector2i(8,3)
const A:=Campaign.ADVANCED_PRACTICE_ID
const L:=Campaign.LASER_PRACTICE_ID

func press(b:Button):
	assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;await process_frame
func find_button(node:Node, caption:String)->Button:
	for b in node.find_children("*","Button",true,false):
		if b.text==caption and b.is_visible_in_tree():return b
	return null
func action(id:String, kind:String)->Button:
	for b in g.menu._brief.find_children("*","Button",true,false):
		if b.get_meta("practice_id","")==id and b.get_meta("practice_action","")==kind and b.is_visible_in_tree():return b
	return null
func status(id:String)->String:
	for b in g.menu._brief.find_children("*","Label",true,false):
		if b.get_meta("practice_id","")==id and b.is_visible_in_tree():return str(b.get_meta("practice_status",""))
	return ""
func select_lesson(i:int):
	if g.menu._page=="home":await press(find_button(g.menu._content,"Обучение"))
	assert(g.menu._page=="training" and g.menu._rows.size()==8)
	await press(g.menu._rows[i])
func start_lesson(i:int):
	await select_lesson(i)
	await press(g.menu._rows[i].get_node(g.menu._rows[i].focus_neighbor_right))
	g.set_process(false);g._process(0.)
func practice(id:String, kind:String):
	await press(action(id,kind))
	assert(g.current_id==id and g.world.visible)
	g.set_process(false);g._process(0.)
func report():
	assert(g.sim.finished and not g.sim.failed and g.hud._victory.visible)
	await press(g.hud._report_menu)
	assert(g.menu._page=="training" and root.gui_get_focus_owner()==g.menu._rows[5])
func leave():
	key(KEY_ESCAPE);await process_frame
	assert(g.pause_menu.visible)
	await press(find_button(g.pause_menu,"Главное меню"))
	assert(g.menu._page=="home")
func switch_to(slot:int):
	assert(g.menu._page=="home")
	await press(g.menu._campaign_slot_button)
	await press(g.menu._campaign_slot_rows[slot-1])
	assert(g.active_campaign_slot==slot and g.menu._page=="home")
func click_tile(c:Vector2i):
	var p:=screen_cell(c)
	for j in 12:
		if p.is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.);p=screen_cell(c)
	assert(p.is_finite(),"No visible tile "+str(c))
	input_click(p);g._process(0.)
func charge(c:Vector2i):
	cell(c,KEY_1);g._process(0.)
	await press(g.hud._energy_action);g._process(0.)
func immutable_main()->bool:
	return Save.read_slot().mission_id=="t06" and FileAccess.get_sha256(Save.SLOT)==FileAccess.get_file_as_string("user://qa_guided_main_sha.txt")
func record_main():
	var f:=FileAccess.open("user://qa_guided_main_sha.txt",FileAccess.WRITE)
	f.store_string(FileAccess.get_sha256(Save.SLOT));f.close()
func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds175guide"),"Disposable QA only")
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	assert(Campaign.catalog([]).size()==33 and Campaign.TRAINING.size()==8 and g.active_campaign_slot==1)
	match OS.get_cmdline_user_args()[0]:
		"lesson":
			assert(g.completed.is_empty() and g.completed_practices.is_empty())
			await start_lesson(5);assert(g.current_id=="t06")
			cell(Vector2i(3,7),KEY_2)
			clock_until("connected road",func():return g.sim.roads.get(Vector2i(3,7),false),25.)
			cell(Vector2i(3,6),KEY_3)
			key(KEY_F5);record_main()
			clock_until("power station",func():return g.sim.structures.get(Vector2i(3,6),{}).get("powered",false),40.)
			cell(Vector2i(3,5),KEY_5)
			clock_until("actual T06 victory",func():return g.sim.finished,45.)
			assert(g.sim.structures[Vector2i(3,5)].powered and g.completed==["t06"] and g.completed_practices.is_empty())
			await report()
			assert(status(A)=="new" and status(L)=="new" and g.menu._training_next.get_meta("next_lesson")=="t07")
			# Explicit skip works before either optional practice is earned; merely selects T07.
			await press(g.menu._training_next)
			assert(g.menu.visible and root.gui_get_focus_owner()==g.menu._rows[6] and g.completed_practices.is_empty())
			await select_lesson(5)
			await practice(A,"start")
			assert(g.completed_practices.is_empty())
			clock_until("physical resource stock for Super Teleport",func():return g.sim.ore>=35 and g.sim.crystals>=7,150.)
			await charge(PLANT)
			clock_until("charged plant",func():return g.sim.structures[PLANT].powered,60.)
			cell(SUPPORT,KEY_5)
			clock_until("support powered",func():return g.sim.structures.get(SUPPORT,{}).get("powered",false),60.)
			for c in [Vector2i(5,4),Vector2i(5,5)]:
				cell(c,KEY_2);clock_until("real road "+str(c),func():return g.sim.roads.get(c,false),35.)
			cell(SUPPORT,KEY_7);assert(g.sim.structures[SUPPORT].level==2)
			if g.hud._tool_page!="build":
				if g.hud._tool_page!="mine":await press(g.hud._page_buttons["mine"])
				await press(g.hud._page_buttons["build"])
			await press(g.hud._tools["super_teleport"][0])
			for turn in 4:
				if g._dock_facing==Vector2i.LEFT:break
				await press(g.hud._dock_heading_button)
			assert(g.mode=="super_teleport" and g._dock_facing==Vector2i.LEFT)
			click_tile(SUPER);assert(g.sim.construction_sites.has(SUPER) and not g.sim.finished)
			clock_until("actual Super site materials",func():return g.sim.construction_sites.get(SUPER,{}).get("delivered",0)>=3,60.)
			key(KEY_F5)
			assert(Save.read_slot(g.ADVANCED_PRACTICE_SLOT).mission_id==A and immutable_main())
			assert(g.completed_practices.is_empty())
			print("GUIDED_T06_VICTORY_AND_SUPER_PARTIAL_OK")
		"super":
			assert(g.completed==["t06"] and g.completed_practices.is_empty() and immutable_main())
			await select_lesson(5)
			assert(status(A)=="saved" and status(L)=="new")
			await practice(A,"resume")
			assert(g.sim.construction_sites[SUPER].delivered>=3 and not g.sim.finished)
			clock_until("actual powered Super Teleport victory",func():return g.sim.finished,135.)
			assert(g.sim.structures[SUPER].kind=="super_teleport" and g.sim.structures[SUPER].powered and g.completed==["t06"] and g.completed_practices==[A])
			await report()
			assert(status(A)=="earned" and status(L)=="new" and action(A,"start")!=null and action(A,"resume")!=null)
			await practice(L,"start")
			assert(g.sim.structures[LASER].powered and not g.sim.revealed.has(CRYSTAL))
			cell(LASER,KEY_1);g._process(0.)
			await press(g.hud._stationary_mining_button)
			click_tile(HARD)
			assert(g.sim.cells[HARD]=="floor" and g.sim.stationary_mining_pulses(LASER)==1 and not g.sim.finished)
			g._process(0.);assert(g.sim.revealed.has(CRYSTAL))
			key(KEY_F5)
			assert(Save.read_slot(g.LASER_PRACTICE_SLOT).state.structures[LASER].mining_pulses==1 and immutable_main())
			print("GUIDED_SUPER_VICTORY_AND_LASER_PARTIAL_OK")
		"laser":
			assert(g.completed==["t06"] and g.completed_practices==[A] and immutable_main())
			await select_lesson(5)
			assert(status(A)=="earned" and status(L)=="saved")
			await practice(L,"resume")
			assert(g.sim.stationary_mining_pulses(LASER)==1 and not g.sim.finished)
			cell(LASER,KEY_1);g._process(0.);await press(g.hud._stationary_mining_button)
			click_tile(CRYSTAL)
			assert(g.sim.cells[CRYSTAL]=="floor" and g.sim.stationary_mining_pulses(LASER)==0 and g.sim.delivered_crystals==0)
			clock_until("physical laser seam crystal receipt",func():return g.sim.finished,45.)
			assert(g.sim.delivered_crystals==1 and g.completed==["t06"] and g.completed_practices.has(A) and g.completed_practices.has(L))
			# Historical completed save fixture from the actual finished mission (not a fake victory).
			assert(Save.write_slot(L,g.sim,"user://qa_finished_laser.rrs")==OK)
			await report();assert(status(A)=="earned" and status(L)=="earned" and action(L,"start")!=null and action(L,"resume")!=null)
			print("GUIDED_LASER_VICTORY_OK actual receipt=1 two pulses; both statuses earned")
		"cold":
			assert(g.completed==["t06"] and g.completed_practices.size()==2 and A in g.completed_practices and L in g.completed_practices)
			await select_lesson(5);assert(status(A)=="earned" and status(L)=="earned")
			assert(action(A,"start")!=null and action(A,"resume")!=null and action(L,"start")!=null and action(L,"resume")!=null)
			# Old F5 is still an explicit separate action after earned.
			await practice(L,"resume")
			assert(not g.sim.finished and g.sim.stationary_mining_pulses(LASER)==1 and g.completed_practices.size()==2)
			await leave();await switch_to(2);assert(g.completed.is_empty() and g.completed_practices.is_empty())
			await select_lesson(5);assert(status(A)=="new" and status(L)=="new")
			key(KEY_ESCAPE);await process_frame;assert(g.menu._page=="home")
			# Simulate a pre-feature profile holding a genuine already-finished practice.
			var old_path:String=g._campaign_path(g.LASER_PRACTICE_SLOT)
			assert(DirAccess.copy_absolute(ProjectSettings.globalize_path("user://qa_finished_laser.rrs"),ProjectSettings.globalize_path(old_path))==OK)
			await switch_to(1);await switch_to(2);await select_lesson(5)
			assert(status(L)=="saved" and g.completed_practices.is_empty())
			await practice(L,"resume")
			assert(g.sim.finished and not g.sim.failed and g.completed_practices.is_empty())
			await report();assert(status(L)=="saved" and g.completed_practices.is_empty())
			key(KEY_ESCAPE);await process_frame;assert(g.menu._page=="home")
			await switch_to(1);assert(g.completed==["t06"] and g.completed_practices.size()==2 and immutable_main())
			await select_lesson(5);assert(status(A)=="earned" and status(L)=="earned")
			await press(g.menu._training_next)
			assert(g.menu.visible and g.menu._page=="training" and root.gui_get_focus_owner()==g.menu._rows[6])
			await press(g.menu._rows[6].get_node(g.menu._rows[6].focus_neighbor_right))
			assert(g.current_id=="t07" and g.world.visible and g.completed==["t06"])
			print("GUIDED_COLD_EARNED_OLD_F5_POSITION_AND_EXPLICIT_T07_OK")
		_:assert(false,"unknown phase")
	g.queue_free();await process_frame;await process_frame
	quit(0)
