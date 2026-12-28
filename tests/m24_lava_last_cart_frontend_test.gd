extends "res://tests/m24_hold_hazard_seam_frontend_test.gd"
# Start from the genuine earned #66 cancellation F5: three products still
# on the unpaved work face. Save one of four by ordinary physical haul.
func wall_tip():
	var p:=aim(CAP);assert(p.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=p;root.push_input(motion,true);g._process(0.)
	return g.world._field_tip.text if g.world._field_tip.is_visible_in_tree() else ""
func pick_one(i:int):
	await hold_click(i);var p:=aim(FACE);assert(p.is_finite())
	var seen:=[false];var callback:=func(c):seen[0]=c==FACE
	g.world.pile_command.connect(callback)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	g.world.pile_command.disconnect(callback);g._process(0.);await process_frame
	assert(seen[0] and g.sim.workers[i].state=="collecting" and g.sim.workers[i].pile_cell==FACE)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var a:=OS.get_cmdline_user_args();var s=g.sim;listen()
	assert(g.current_id=="m24");var before_brief:int=s.elapsed_ticks
	key(KEY_F4);assert(g.paused and g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("почти выработанной жилы")==s.resource_priority.has("lava_pocket_seam"))
	key(KEY_F4);assert(not g.paused and s.elapsed_ticks==before_brief)
	if "old_brief" in a:
		assert(not s.resource_priority.has("lava_pocket_seam"));print("M24_HOT_POCKET_OLD_BRIEF_OK");quit();return
	assert(s.resource_priority.get("lava_pocket_seam",Vector2i(-1,-1))==CAP and not s.auto_collect)
	if "early" in a:
		sealed(3);var tip:String=wall_tip()
		assert(tip.contains("осталось 3 из 4") and not tip.contains("Сильный жар"))
		print("M24_HOT_POCKET_EARLY_TOOLTIP_OK no premature special warning after one actual release");quit();return
	if not "cold" in a:
		sealed(1);var tip:String=wall_tip();assert(tip.contains("осталось 1 из 4") and tip.contains("Сильный жар"),tip)
		assert(not s.queued.has(CAP) and loose()==3 and s.piles[FACE].crystal==3 and not s.roads.has(FACE))
		var i:int=s.workers.find_custom(func(w):return w.cell==FACE and w.state=="idle" and w.vehicle=="")
		assert(i>=0);var bank:int=s.crystals;var delivered:int=s.delivered_crystals
		await use_mode(CAP,KEY_1)
		clock_until("fourth physical cut opens the sealed lava pocket",func():return s.staged_seam_remaining(CAP)==0,16.)
		assert(chunks.size()==1 and int(chunks[0][2])==0 and s.revealed.has(INNER) and s.revealed.has(LIQUID) and s.cells[CAP]=="rubble" and s.piles[FACE].crystal==4 and not s.roads.has(FACE))
		var breach:int=s.elapsed_ticks
		clock_until("lava crosses into chamber",func():return s.cells[INNER]=="lava",9.)
		var t1:int=s.elapsed_ticks
		assert(s.cells[CAP]=="rubble" and s.cells[FACE]=="floor" and s.piles[FACE].crystal==4 and s.crystals==bank)
		clock_until("lava crosses the former wall",func():return s.cells[CAP]=="lava",9.)
		var t2:int=s.elapsed_ticks
		assert(t2-t1==150 and s.cells[FACE]=="floor" and s.piles[FACE].crystal==4 and s.workers[i].cell==FACE and s.workers[i].state=="idle")
		await pick_one(i)
		clock_until("one actual crystal lifted before last floor burns",func():return s.workers[i].cargo=="crystal",2.)
		assert(s.workers[i].cargo_units==["crystal"] and s.piles[FACE].crystal==3 and s.delivered_crystals==delivered and s.crystals==bank)
		clock_until("porter underway while final ground still cracks",func():return s.workers[i].state=="hauling" and s.workers[i].cell!=FACE,5.)
		assert(s.cells[FACE]=="floor" and s.erosion_cracks.has(FACE) and s._erosion_age[FACE]>0. and s.piles[FACE].crystal==3)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.workers[i]==s.workers[i] and slot.state.piles[FACE].crystal==3 and slot.state.cells[CAP]=="lava")
		print("M24_LAST_CART_F5_OK breach=",breach," inner=",t1," cap=",t2," carrier=",i," tick=",s.elapsed_ticks," actual outer age ",s._erosion_age[FACE],"; three floor + one carried, no bank");quit();return
	var slot:=Save.read_slot()
	var i:int=s.workers.find_custom(func(w):return w.cargo=="crystal" and w.cargo_units==["crystal"] and w.state=="hauling")
	assert(i>=0 and s.workers[i]==slot.state.workers[i] and s.cells[CAP]=="lava" and s.cells[INNER]=="lava" and s.cells[FACE]=="floor" and s.piles[FACE].crystal==3)
	var before:int=s.elapsed_ticks;var bank:int=s.crystals;var delivered:int=s.delivered_crystals;var age:float=s._erosion_age[FACE]
	clock_until("unstaged remainder is submerged only when its own floor burns",func():return s.cells[FACE]=="lava",8.)
	assert(s.elapsed_ticks-before==roundi((s._erosion_seconds-age)*30.) and burns==[[s.elapsed_ticks,FACE]] and not s.piles.has(FACE) and not s.queued.has(FACE))
	assert(s.crystals==bank and s.delivered_crystals==delivered and s.workers[i].cargo=="crystal" and s.workers[i].cell!=FACE)
	assert(s._route(s.base,FACE,false,false,false,true)==null and chunks.is_empty() and not s.failed)
	clock_until("previously rescued carried crystal arrives once",func():return s.delivered_crystals==delivered+1,60.)
	assert(s.crystals==bank+1 and receipts.size()==1 and s.workers[i].cargo=="" and not s.failed and not s.finished and s.oxygen_remaining>0.)
	key(KEY_F5);assert(Save.read_slot().state.cells[FACE]=="lava")
	print("M24_LAST_CART_RESCUED_OK actual burn t",burns[0][0]," destroyed three unsaved loose under lava, one true delivered at ",receipts[0]," safe live crew, oxygen ",s.oxygen_remaining);quit()
