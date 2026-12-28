extends "res://tests/m17_m19_standard_camera_routes.gd"

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		assert(Campaign.entry("m11",g.completed).unlocked);await launch_row(10,true)
	else:
		assert(not g.menu._continue_button.disabled);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m11" and s.goal==15 and s.water_rescue_goal==0 and s.active_worker_count()==3)
	var dry_faces:Array=s.cells.keys().filter(func(c):return c.x<10 and s.cells[c]=="hard_rock")
	if "old" in a:
		assert(dry_faces.is_empty() and not s.strict_explosives_training)
		point(s.base,KEY_7)
		assert(s.structures[s.base].level==1 and s.ore==15 and s.message.contains("нельзя улучшить"))
		if "fresh" in a:
			point(Vector2i(2,6));clock_until("first dry shore gem is deposited without building",func():return s.crystals==1,30.)
			key(KEY_F5);assert(Save.read_slot().state.crystals==1)
		print("M11_OLD_DRY_SHORE_NO_SCHOOL_OK ",[s.crystals,s.ore,s.elapsed_ticks]);quit();return
	var faces:Array=Campaign.WATER_LOT_HARD_FACES
	var basic:=[Vector2i(2,6),Vector2i(4,6),Vector2i(6,6),Vector2i(5,7),Vector2i(6,8),Vector2i(5,9),Vector2i(3,3),Vector2i(5,3),Vector2i(7,3),Vector2i(7,5),Vector2i(8,5),Vector2i(8,7)]
	assert(s.strict_explosives_training and s.resource_priority.get("depot_quarry_kit",false) and s.water_rescued==0 and not s.revealed.has(Campaign.WATER_LOT_FAR_DOCK) and s.structures.size()==2)
	if "fresh" in a:
		assert(dry_faces.size()==4 and s.crystals==0 and s.ore==15)
		for f in faces:
			print("M11_STARTING_FACE ",f," exposed=",s.revealed.has(f)," gem known=",s.revealed.has(f+Vector2i.UP)," path=",s._route(s.base,f+Vector2i.UP,true))
			assert(not s.revealed.has(f+Vector2i.UP) and s.cells[f+Vector2i.UP]=="crystal" and s._route(s.base,f+Vector2i.UP,true)==null)
		for p in [Vector2i(8,11),Vector2i(2,13),Vector2i(4,13),Vector2i(9,14)]:
			assert(s._route(s.base,p,true)==null)
		key(KEY_F4);assert(g.pause_menu._brief_text.text.contains("На исходном берегу 16"));key(KEY_F4)
		point(faces[0],KEY_9);assert(not s.queued.has(faces[0]) and s.message.contains("специалиста"))
		point(s.base,KEY_7)
		clock_until("Store II paid with ore only",func():return s.structures[s.base].level==2,20.)
		assert(s.ore==10 and s.crystals==0)
		point(s.base);await process_frame
		var b:Button=g.hud._explosives_action;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("one of the three original crew qualifies",func():return s.workers.any(func(w):return w.get("explosives_expert",false)),22.)
		# No collector can reach the northern crystals through their own intact faces.
		point(Vector2i(6,4));clock_until("ordinary ore exposes the remaining hard face",func():return s.revealed.has(faces[2]) and s.cells[Vector2i(6,4)] in ["floor","rubble"],25.)
		for gate in faces:
			assert(s.revealed.has(gate));point(gate,KEY_9)
		for p in basic:point(p)
		clock_until("local graduate carries a kit to a real hard face",func():return s.workers.any(func(w):return w.state=="carry_quarry_kit" and w.pos!=Vector2(w.cell)),25.)
		var ix:int=s.workers.find_custom(func(w):return w.state=="carry_quarry_kit")
		assert(ix>=0 and s.workers[ix].cargo=="quarry_kit" and s.workers[ix].target in faces)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m11" and slot.state.workers[ix]==s.workers[ix] and s.blast_count==0)
		for flaw in ["cargo","evasion","barrier","crystal","other"]:
			var edit:Dictionary=slot.duplicate(true);var q:Dictionary=edit.state
			match flaw:
				"cargo":q.workers[ix].cargo=""
				"evasion":q.resource_priority.erase("depot_quarry_kit");q.strict_explosives_training=false
				"barrier":q.cells[Vector2i(2,1)]="floor"
				"crystal":q.cells[faces[3]+Vector2i.UP]="floor"
				"other":edit.mission_id="m08"
			assert(Save._prepare(edit).is_empty(),flaw)
		print("M11_GENUINE_LOCAL_DRY_GRADUATE t=",s.elapsed_ticks," worker=",ix," orders=",s.blast_cells.size()," bank=",s.crystals);quit();return
	assert(s.workers.any(func(w):return w.get("explosives_expert",false)))
	var only_three:bool="three" in a
	var needed:=3 if only_three else 4
	if "complete" in a:
		assert(s.crystals==14 and not s.finished and s.blast_count==needed)
		if only_three:assert(s.cells[faces[3]]=="hard_rock" and not s.revealed.has(faces[3]+Vector2i.UP))
		point(faces[2]+Vector2i.UP);clock_until("fifteenth actual deposit",func():return s.finished,38.)
		assert(s.crystals==15 and s.delivered_crystals==15 and not s.revealed.has(Campaign.WATER_LOT_FAR_DOCK) and s.water_rescued==0 and s.structures.size()==2 and s.cells[faces[3]+Vector2i.UP]=="crystal")
		print("M11_DRY_15_OF_16_OK no new buildings, no ferry; faces=",s.blast_count," t=",s.elapsed_ticks," air=",s.oxygen_remaining);quit();return
	if only_three:
		assert(s.queued.has(faces[3]))
		point(faces[3],KEY_9)
		assert(not s.queued.has(faces[3]) and s.cells[faces[3]]=="hard_rock")
	clock_until("same graduate actually opens requested pockets",func():return s.blast_count==needed,99.)
	assert(faces.slice(0,needed).all(func(c):return s.cells[c] in ["floor","rubble"] and s.revealed.has(c+Vector2i.UP)))
	clock_until("twelve initially accessible are delivered",func():return s.crystals==12,98.)
	assert(not s.finished and s.delivered_crystals==12 and not s.revealed.has(Campaign.WATER_LOT_FAR_DOCK))
	for i in 2:point(faces[i]+Vector2i.UP)
	clock_until("two discoveries become real bank receipts",func():return s.crystals==14,35.)
	assert(not s.finished and s.delivered_crystals==14 and s.structures.size()==2)
	key(KEY_F5);assert(Save.read_slot().state.crystals==14)
	print("M11_DRY_14_NOT_WON_OK t=",s.elapsed_ticks," air=",s.oxygen_remaining);quit()
