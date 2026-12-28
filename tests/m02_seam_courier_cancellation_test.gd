extends "res://tests/selected_driller_hold_frontend_test.gd"
# A courier owns a real released crystal independently of the miner and wall.
# Cancelling a cut never duplicates or takes back the crystal in transit.
const VEIN:=Vector2i(12,7)
func order_courier(i:int,p:Vector2i):
	await hold_click(i);var at:=aim(p)
	assert(at.is_finite())
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	g._process(0.);await process_frame
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(1,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g._process(0.);var s=g.sim;assert(g.current_id=="m02" and s.staged_seam_material(VEIN)=="crystal")
	var contacts:Array=[];var material_ticks:Array=[];var receipts:Array=[]
	var material_cb:=func(c,p,n):
		if c==VEIN:contacts.append([n,p]);material_ticks.append(s.elapsed_ticks)
	var rec_cb:=func(p):receipts.append([p,s.elapsed_ticks])
	s.staged_seam_yielded.connect(material_cb);s.depot_crystal_delivered.connect(rec_cb)
	if "fresh" in a:
		assert(s.auto_collect and s.crystals==0 and s.staged_seam_remaining(VEIN)==4 and not s.revealed.has(Campaign.PATH_TO_POWER_RESERVE))
		var toggle:Button=g.hud._auto_button;input_click(toggle.get_global_rect().get_center());await process_frame
		assert(not s.auto_collect)
		await hold_click(0);await click_right(Vector2i(11,6));assert(s.workers[0].state=="direct_move")
		await click_map(VEIN)
		clock_until("first energy crystal physically dropped at the face",func():return s.staged_seam_remaining(VEIN)==3,80.)
		assert(contacts.size()==1)
		var face:Vector2i=contacts[0][1];print("M02_FIRST_NEW_EC ",contacts," floor=",s.piles.get(face)," bank=",s.crystals," deliveries=",s.delivered_crystals," radar=",g._last_crystal_contact," jobs=",s.workers.map(func(k):return [k.state,k.cell,k.target,k.cargo]));assert(face.distance_squared_to(VEIN)==1 and s.piles[face].crystal==1 and s.crystals==0 and s.delivered_crystals==0 and g._last_crystal_contact==face)
		var cutter:int=s.workers.find_custom(func(k):return k.target==VEIN and k.state=="digging")
		assert(cutter>0 and s.workers[0].state=="idle" and s.workers[0].cell==Vector2i(11,6))
		await order_courier(0,face)
		clock_until("a different worker picks actual crystal up",func():return s.workers.any(func(k):return k.state=="hauling" and k.cargo=="crystal"),75.)
		var carrier:int=s.workers.find_custom(func(k):return k.state=="hauling" and k.cargo=="crystal")
		assert(carrier!=cutter and s.workers[cutter].target==VEIN and s.crystals==0 and receipts.is_empty())
		var left:int=s.staged_seam_remaining(VEIN);var cargo_pos:Vector2=s.workers[carrier].pos
		await click_map(VEIN)
		assert(not s.queued.has(VEIN) and s.staged_seam_remaining(VEIN)==left and s.workers[carrier].cargo=="crystal" and s.workers[carrier].pos==cargo_pos)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m02" and slot.state.workers[carrier].cargo=="crystal" and slot.state.staged_seams[VEIN]==left)
		print("M02_STAGED_CRYSTAL_COURIER_F5_OK observed releases=",contacts," ticks=",material_ticks," cutter=",cutter," carrier=",carrier," cargo at=",cargo_pos," remaining=",left," stock=0 reserve hidden");s.staged_seam_yielded.disconnect(material_cb);s.depot_crystal_delivered.disconnect(rec_cb);quit();return
	assert(not s.queued.has(VEIN) and s.crystals==0 and s.delivered_crystals==0 and contacts.is_empty() and receipts.is_empty())
	var left:int=s.staged_seam_remaining(VEIN);var loose:int=0
	for p in s.piles:
		if p!=Campaign.PATH_TO_POWER_RESERVE:loose+=int(s.piles[p].get("crystal",0))
	var carried:int=s.workers.filter(func(k):return k.cargo=="crystal").size()
	assert(carried+loose+left==4 and not s.revealed.has(Campaign.PATH_TO_POWER_RESERVE))
	clock_until("all already released cargo physically reaches the store",func():return s.crystals==4-left,100.)
	assert(s.delivered_crystals==4-left and receipts.size()==4-left and s.staged_seam_remaining(VEIN)==left and contacts.is_empty() and not s.queued.has(VEIN))
	await click_map(VEIN)
	clock_until("voluntarily requeued wall actually exhausts",func():return s.staged_seam_remaining(VEIN)==0 and s.cells[VEIN]=="rubble",120.)
	assert(contacts.size()==left and contacts.back()[0]==0 and not s.queued.has(VEIN))
	var toggle:Button=g.hud._auto_button;input_click(toggle.get_global_rect().get_center());await process_frame
	assert(s.auto_collect)
	clock_until("all four real crystals banked exactly once",func():return s.crystals==4,110.)
	assert(s.delivered_crystals==4 and receipts.size()==4 and not s.finished and not s.revealed.has(Campaign.PATH_TO_POWER_RESERVE))
	print("M02_STAGED_CRYSTAL_COURIER_COLD_OK no reissued events, carried=",carried," floor=",loose," left=",left," physical receipt ticks=",receipts," final bank 4, reserve untouched");s.staged_seam_yielded.disconnect(material_cb);s.depot_crystal_delivered.disconnect(rec_cb);quit()
