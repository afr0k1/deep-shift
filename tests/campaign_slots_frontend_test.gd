extends "res://tests/support/screen_player.gd"
## Run with a disposable XDG_DATA_HOME copied from a completed campaign.
## Ten invocations: start, win, reopen, final, practice, damaged, pointer, layout, backup_prepare, backup_cold.
const Save=preload("res://game/mission_save.gd")
const Slots=preload("res://game/campaign_slots.gd")
const LEGACY_FILES:=["user://campaign.cfg", Save.SLOT, "user://mission_checkpoints/m22.rrs"]
const WALL:=Vector2i(4,4)
const NEXT:=Vector2i(11,2)
const FAR:=Vector2i(15,2)
var old_digests:Array[String]=[]

func press(b:Button):
	assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;await process_frame

func open_slots():
	assert(g.menu._page=="home")
	await press(g.menu._campaign_slot_button)
	assert(g.menu._page=="slots" and g.menu._campaign_slot_rows.size()==5)
	assert(g.menu._campaign_slot_rows[g.active_campaign_slot-1].disabled)

func switch_to(position:int):
	await open_slots()
	await press(g.menu._campaign_slot_rows[position-1])
	assert(g.active_campaign_slot==position and g.menu._page=="home")
	assert(Slots.read_selection()==position and g.menu._campaign_slot_button.text.contains("%d / 5"%position))

func fresh(position:int):
	assert(g.active_campaign_slot==position and g.completed.is_empty() and g.best_mission_ticks.is_empty())
	assert(g.crew_service.owner=="" and g.crew_service.roster.is_empty())
	assert(g.menu._continue_button.disabled and g.menu._checkpoints.is_empty())

func intact_legacy():
	var recorded:=FileAccess.get_file_as_string("user://qa_legacy_sha.txt").split("\n",false)
	for i in LEGACY_FILES.size():assert(FileAccess.get_sha256(LEGACY_FILES[i])==recorded[i],LEGACY_FILES[i])

func back_to_home_from_field():
	key(KEY_ESCAPE);await process_frame;await process_frame
	assert(g.pause_menu.visible)
	var entries:Array=g.pause_menu.find_children("*","Button",true,false)
	for button in entries:
		if button.text=="Главное меню":
			await press(button);assert(g.menu._page=="home");return
	assert(false,"No ordinary menu button")

func find_button(node:Node,caption:String)->Button:
	if node is Button and node.text==caption:return node
	for child in node.get_children():
		var found:=find_button(child,caption)
		if found!=null:return found
	return null

func launch_practice(resume:bool):
	await press(find_button(g.menu._content,"Обучение"))
	for i in 6:
		var current:int=g.menu._rows.find(root.gui_get_focus_owner())
		if current<0 or current==5:break
		key(KEY_DOWN if current<5 else KEY_UP);await process_frame
	await press(g.menu._rows[5])
	await press(find_button(g.menu._brief,"Продолжить практику" if resume else "Практика: супертелепорт"))
	assert(g.current_id==preload("res://missions/campaign.gd").ADVANCED_PRACTICE_ID)

func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds159slots"),"This QA test requires a disposable profile")
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var phase:String=OS.get_cmdline_user_args()[0]
	match phase:
		"start":
			assert(g.active_campaign_slot==1 and g.completed.size()==33 and g.best_mission_ticks.size()==25)
			assert(not g.crew_service.owner.is_empty() and g.crew_service.roster.size()>0)
			assert(not g.menu._continue_button.disabled and g.menu._checkpoints.has("m22"))
			var marker:=FileAccess.open("user://qa_legacy_sha.txt",FileAccess.WRITE)
			for filename in LEGACY_FILES:
				assert(FileAccess.file_exists(filename));marker.store_line(FileAccess.get_sha256(filename))
			marker.close()
			await switch_to(2);fresh(2);intact_legacy()
			await launch_row(0);g.set_process(false);g._process(0.)
			cell(WALL,KEY_1)
			clock_until("second career discovers real Tool Store",func():return g.sim.revealed.has(g.sim.base),45.)
			key(KEY_F5)
			var manual:=Save.read_slot(g._campaign_path(Save.SLOT))
			assert(manual.mission_id=="m01" and manual.state.revealed.has(g.sim.base))
			assert(Save.read_checkpoint("m01",g._campaign_path(Save.SLOT),g._campaign_path(Save.CHECKPOINT_DIR)).mission_id=="m01")
			intact_legacy();print("SLOTS_NATIVE_START_OK ",[g.active_campaign_slot,manual.state.elapsed_ticks,manual.state.revealed.size()])
		"win":
			assert(g.active_campaign_slot==2 and g.completed.is_empty() and g.menu._checkpoints==["m01"])
			await press(g.menu._continue_button);g.set_process(false);g._process(0.)
			assert(g.current_id=="m01" and g.sim.revealed.has(g.sim.base))
			for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3),Vector2i(7,2),Vector2i(7,6)]:cell(c,KEY_1)
			clock_until("three delivered crystals in career 2",func():return g.sim.crystals==3 and g.sim.queued.is_empty(),250.)
			cell(NEXT,KEY_1)
			clock_until("second gallery revealed",func():return g.sim.revealed.has(FAR),80.)
			for c in [FAR,Vector2i(18,3)]:cell(c,KEY_1)
			var blocked:=ProjectSettings.globalize_path(g._campaign_path(g.SAVE_PATH)+".tmp")
			assert(DirAccess.make_dir_absolute(blocked)==OK)
			clock_until("career 2 actual five crystal victory with blocked profile write",func():return g.sim.finished,250.)
			assert(g.completed==["m01"] and g.best_mission_ticks.m01>0 and g._profile_unwritten)
			await press(g.hud._report_menu);key(KEY_ESCAPE);await process_frame
			await open_slots()
			assert(g.menu._campaign_slot_rows.all(func(x):return x.disabled))
			input_click(g.menu._campaign_slot_rows[0].get_global_rect().get_center());await process_frame
			assert(g.active_campaign_slot==2)
			assert(DirAccess.remove_absolute(blocked)==OK)
			await press(g.menu._profile_retry)
			assert(not g._profile_unwritten and g.menu._campaign_slot_rows[0].disabled==false)
			key(KEY_ESCAPE);await process_frame
			assert(g.menu._page=="home")
			await launch_row(1);g.set_process(false);g._process(0.)
			assert(g.current_id=="m02" and not g.sim.finished)
			key(KEY_F5)
			assert(Save.read_slot(g._campaign_path(Save.SLOT)).mission_id=="m02")
			assert(Save.read_checkpoint("m01",g._campaign_path(Save.SLOT),g._campaign_path(Save.CHECKPOINT_DIR)).mission_id=="m01")
			intact_legacy();print("SLOTS_COLD_WIN_AND_WRITE_RETRY_OK ",[g.completed,g.best_mission_ticks])
		"reopen":
			intact_legacy()
			assert(g.active_campaign_slot==2 and g.completed==["m01"] and g.best_mission_ticks.m01>0)
			assert(g.menu._checkpoints.has("m01") and g.menu._checkpoints.has("m02"))
			await press(g.menu._continue_button);g.set_process(false);assert(g.current_id=="m02")
			await back_to_home_from_field()
			await open_slots()
			var blocked:=ProjectSettings.globalize_path(Slots.SELECTION+".tmp")
			assert(DirAccess.make_dir_absolute(blocked)==OK)
			await press(g.menu._campaign_slot_rows[4])
			assert(g.active_campaign_slot==2 and Slots.read_selection()==2 and g.menu._page=="slots" and not g.menu._campaign_slot_error.is_empty())
			assert(DirAccess.remove_absolute(blocked)==OK)
			await press(g.menu._campaign_slot_rows[4]);fresh(5)
			intact_legacy();print("SLOTS_SELECTION_WRITE_FAILURE_SAFE_AND_FIFTH_EMPTY_OK")
		"final":
			fresh(5);intact_legacy()
			await switch_to(2)
			assert(g.completed==["m01"] and g.best_mission_ticks.m01>0 and g.menu._checkpoints.has("m01") and g.menu._checkpoints.has("m02"))
			await switch_to(1)
			assert(g.completed.size()==33 and g.best_mission_ticks.size()==25 and not g.crew_service.owner.is_empty() and g.crew_service.roster.size()>0)
			assert(g.menu._checkpoints.has("m22") and not g.menu._continue_button.disabled)
			var original:=Save.read_slot()
			await press(g.menu._continue_button);g.set_process(false)
			assert(g.current_id==original.mission_id and g.sim.elapsed_ticks>=original.state.elapsed_ticks)
			intact_legacy();print("SLOTS_COLD_FIFTH_AND_ORIGINAL_PROFILE_CONTINUE_OK ",[g.completed.size(),g.best_mission_ticks.size(),g.current_id,g.crew_service.roster.size()])
		"practice":
			assert(g.active_campaign_slot==1)
			await switch_to(5);fresh(5)
			await launch_practice(false)
			key(KEY_F5)
			var saved_path:String=g._campaign_path(g.ADVANCED_PRACTICE_SLOT)
			assert(not Save.read_slot(saved_path).is_empty() and Save.read_slot(g.ADVANCED_PRACTICE_SLOT).is_empty())
			var original:=FileAccess.get_sha256(saved_path)
			await back_to_home_from_field()
			await switch_to(1)
			assert(not g.menu._advanced_practice_resume)
			await switch_to(5)
			assert(g.menu._advanced_practice_resume)
			await launch_practice(true)
			assert(FileAccess.get_sha256(saved_path)==original)
			intact_legacy()
			# Deliberately damage only this disposable fifth-position profile.
			var broken:=FileAccess.open(g._campaign_path(g.SAVE_PATH),FileAccess.WRITE)
			broken.store_string("[bad syntax");broken.close()
			print("SLOTS_PRACTICE_ISOLATION_OK")
		"damaged":
			assert(g.active_campaign_slot==5 and g._campaign_read_blocked and g.menu._continue_button.disabled)
			assert(find_button(g.menu._content,"Кампания").disabled)
			var damaged_path:String=g._campaign_path(g.SAVE_PATH)
			var damaged_sha:=FileAccess.get_sha256(damaged_path)
			g.menu.mission_selected.emit("m01")
			assert(not g.world.visible and not g._save_current_mission())
			g._save_progress()
			assert(FileAccess.get_sha256(damaged_path)==damaged_sha)
			await switch_to(2)
			assert(g.completed==["m01"] and not g._campaign_read_blocked)
			# Invalid selector must require choosing a position, even if slot 1 is healthy.
			var pointer:=FileAccess.open(Slots.SELECTION,FileAccess.WRITE)
			pointer.store_string("[campaign]\nposition=99\n");pointer.close()
			intact_legacy();print("SLOTS_DAMAGED_PROFILE_WRITE_PROTECTED_OK")
		"pointer":
			assert(g._campaign_read_blocked and Slots.read_selection()==0 and g.menu._continue_button.disabled)
			assert(find_button(g.menu._content,"Кампания").disabled)
			g._save_progress();intact_legacy()
			await press(g.menu._campaign_slot_button)
			assert(g.menu._campaign_slot_rows[0].disabled==false and g.menu._campaign_slot_rows[4].disabled)
			await press(g.menu._campaign_slot_rows[0])
			assert(Slots.read_selection()==1 and g.completed.size()==33 and not g._campaign_read_blocked)
			intact_legacy();print("SLOTS_CORRUPT_SELECTION_EXPLICIT_RECOVERY_OK")
		"layout":
			assert(g.active_campaign_slot==1)
			await open_slots()
			for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
				root.size=size;await process_frame
				var rows:Array=g.menu._campaign_slot_rows
				for i in rows.size():
					var row:Button=rows[i]
					assert(root.get_visible_rect().encloses(row.get_global_rect()))
					assert(row.get_theme_font("font").get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,row.get_theme_font_size("font_size")).x<row.size.x)
					for j in range(i+1,rows.size()):assert(not row.get_global_rect().intersects(rows[j].get_global_rect()))
			assert(g.menu._campaign_slot_rows[4].disabled and g.menu._campaign_slot_rows[0].disabled)
			print("SLOTS_LAYOUT_OK 6/6")
		"backup_prepare":
			await switch_to(2);intact_legacy()
			for path in [g._campaign_path(g.SAVE_PATH),Slots.SELECTION]:
				assert(FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"))
				assert(DirAccess.rename_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".bak"))==OK)
			print("SLOTS_INTERRUPTED_WRITE_BACKUP_PREPARED_OK")
		"backup_cold":
			assert(g.active_campaign_slot==2 and not g._campaign_read_blocked and g.completed==["m01"] and g.best_mission_ticks.m01>0)
			assert(g.menu._checkpoints.has("m01") and g.menu._checkpoints.has("m02"))
			intact_legacy()
			await switch_to(1);assert(g.completed.size()==33)
			intact_legacy();print("SLOTS_INTERRUPTED_WRITE_BACKUP_RECOVERY_OK")
		_:assert(false,"unknown phase")
	quit()
