extends "res://tests/m23_life_support_frontend_test.gd"
const SOUTH_AIR:=Vector2i(2,9)

func inspect_generator():
	key(KEY_1);await click_map(GEN)
	assert(g._selected_structure==GEN)
func confirm(b:Button):
	var dlg:Window=g._evacuation_dialog
	input_click(Vector2(dlg.position)+b.get_global_transform_with_canvas()*(b.size/2.))
	await process_frame;await process_frame
func check_lock():
	var s=g.sim
	await inspect_generator()
	var b:Button=g.hud._return_action
	var snapshot:=[s.structures.duplicate(true),s.piles.duplicate(true),s.ore,s.crystals,s.delivered_crystals,s.elapsed_ticks,s.slug_drains.duplicate()]
	assert(b.visible and b.disabled and b.tooltip_text.contains("работающий механизм") and s.building_return_error(GEN).contains("работающий механизм"))
	input_click(b.get_global_rect().get_center());await process_frame
	assert(not g._evacuation_dialog.visible and snapshot==[s.structures,s.piles,s.ore,s.crystals,s.delivered_crystals,s.elapsed_ticks,s.slug_drains])
	print("M23_SALVAGE_LOCK_REAL t=",s.elapsed_ticks," drain=",s.slug_drains[GEN]," bank=",s.crystals," air=",s.oxygen_remaining)

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m23" and s.field_building_return() and s.oxygen_economy and s.active_worker_count()==9)
	if "fresh" in args:
		assert(s.crystals==3 and s.ore==8)
		key(KEY_3);await click_map(GEN)
		assert(s.structures[GEN].powered and s.building_return_value(GEN)==Vector2i(2,1) and s.crystals==2 and s.ore==6)
		key(KEY_5);await click_map(SOUTH_AIR)
		assert(s.structures[SOUTH_AIR].powered and s.building_return_value(SOUTH_AIR)==Vector2i(2,1) and s.crystals==1 and s.ore==4 and s.oxygen_rate()>=0.,str([s.structures[SOUTH_AIR],s.building_return_value(SOUTH_AIR),s.crystals,s.ore,s.oxygen_rate(),s.message]))
		var events:Array=[]
		var listener:=func(kind,site,creature,actor):if kind=="drain":events.append([site,creature,s.elapsed_ticks,actor.kind])
		s.threat_dispatch.connect(listener)
		key(KEY_1)
		for p in [Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(5,6)]:
			if s.crystals>=11 or s.slug_drains.has(GEN):break
			await click_map(p)
			clock_until("ordinary seam "+str(p),func():return s.cells[p] in ["floor","rubble"],45.)
			steps(120)
		clock_until("all loose crystals delivered after mining",func():return s.crystals>=11,35.)
		clock_until("natural slug reaches paid generator",func():return s.slug_drains.has(GEN),160.)
		assert(not events.is_empty() and events.back()[0]==GEN and events.back()[1]=="slug" and events.back()[3]=="slug")
		s.threat_dispatch.disconnect(listener)
		assert(not s.structures[GEN].powered and not s.structures[SOUTH_AIR].powered and is_equal_approx(s.oxygen_rate(),-1.))
		assert(s.monsters.any(func(m):return m.kind=="slug" and m.state=="retreating" and m.cell==GEN))
		await check_lock()
		key(KEY_F5)
		assert(Save.read_slot().state.slug_drains==s.slug_drains and Save.read_slot().state.structures[GEN].building_paid==Vector2i(2,1))
		print("M23_PAID_GEN_NATURAL_OUTAGE_F5 stock=",s.crystals," mined=",s.delivered_crystals)
	elif "recover" in args:
		assert(s.slug_drains.has(GEN) and not s.structures[GEN].powered and not s.structures[SOUTH_AIR].powered and s.building_return_value(GEN)==Vector2i(2,1))
		await check_lock()
		var t:int=s.elapsed_ticks;var remaining:float=s.slug_drains[GEN]
		clock_until("natural expiry restores both generator and dependent station",func():return not s.slug_drains.has(GEN) and s.structures[GEN].powered and s.structures[SOUTH_AIR].powered,8.)
		assert(absf(float(s.elapsed_ticks-t)*s.STEP-remaining)<.08 and is_equal_approx(s.oxygen_rate(),1./9.))
		# Finish existing hauls and switch off ordinary collection for an isolated
		# return, without changing the saved job or inventory records directly.
		clock_until("haul all already mined piles",func():return not s.workers.any(func(w):return w.state in ["collecting","hauling"]) and not s.piles.keys().any(func(c):return s.revealed.has(c) and s._route(s.base,c,false)!=null),30.)
		await no_auto()
		var occupied:Array=s._building_return_footprint(GEN,s.structures[GEN])
		for i in s.workers.size():
			var w:Dictionary=s.workers[i]
			if w.cell in occupied or w.target in occupied or w.path.any(func(p):return occupied.has(p)):
				await route_to(i,Vector2i(4,7))
		clock_until("leave paid generator footprint empty",func():return s.building_return_error(GEN).is_empty(),10.)
		await inspect_generator()
		var b:Button=g.hud._return_action
		assert(b.visible and not b.disabled)
		var bank:=[s.ore,s.crystals,s.delivered_crystals]
		input_click(b.get_global_rect().get_center());await process_frame
		assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("2 руды и 1") and g._evacuation_dialog.get_cancel_button().has_focus())
		await confirm(g._evacuation_dialog.get_cancel_button())
		assert(s.structures.has(GEN) and not s.piles.has(GEN) and bank==[s.ore,s.crystals,s.delivered_crystals])
		input_click(b.get_global_rect().get_center());await process_frame
		await confirm(g._evacuation_dialog.get_ok_button());g._process(0.)
		assert(not s.structures.has(GEN) and s.piles[GEN]=={"ore":2,"crystal":1,"return_crystal":1} and bank==[s.ore,s.crystals,s.delivered_crystals])
		assert(not s.structures[SOUTH_AIR].powered and is_equal_approx(s.oxygen_rate(),-1.))
		key(KEY_F5);assert(Save.read_slot().state.piles[GEN]==s.piles[GEN])
		print("M23_SALVAGE_AFTER_NATURAL_OUTAGE_F5 bank=",bank," air=",s.oxygen_remaining," returned pile=",s.piles[GEN])
	elif "collect" in args:
		assert(not s.structures.has(GEN) and s.piles[GEN]=={"ore":2,"crystal":1,"return_crystal":1} and not s.structures[SOUTH_AIR].powered and not s.auto_collect)
		var bank:=[s.ore,s.crystals,s.delivered_crystals]
		await auto_on()
		clock_until("actual returned ore and crystal are physically carried to store",func():return not s.piles.has(GEN) and s.crystals==bank[1]+1 and s.ore==bank[0]+2,30.)
		assert(s.delivered_crystals==bank[2] and is_equal_approx(s.oxygen_rate(),-1.) and not s.failed)
		print("M23_SALVAGE_OUTAGE_REAL_OK bank=",bank," -> ",[s.ore,s.crystals,s.delivered_crystals]," air=",s.oxygen_remaining)
	g.queue_free();await process_frame;await process_frame;quit()
