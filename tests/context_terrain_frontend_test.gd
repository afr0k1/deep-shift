extends "res://tests/m02_staged_crystal_frontend_test.gd"
## Three real mission routes through native card controls, no simulation state edited.
const OTHER:=Vector2i(11,3)
const BRACE_WALL:=Vector2i(6,3)
const BRACE_OTHER:=Vector2i(3,7)
const M06_WEAK:=Vector2i(4,3)
const M06_HARD:=Vector2i(7,3)
const M06_OUT:=Vector2i(6,4)
const M06_SUPPORT:=Vector2i(2,2)
const M06_RIG:=Vector2i(10,3)

func press(b:Button):
	assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)

func context_setting(value:bool):
	key(KEY_F10);await process_frame;assert(g.graphics_menu.visible)
	assert(g.graphics_menu._context_terrain_card.button_pressed!=value)
	await press(g.graphics_menu._context_terrain_card)
	assert(g.graphics_menu._context_terrain_card.button_pressed==value)
	await press(g.graphics_menu._apply)
	assert(g.graphics.snapshot().context_terrain_card==value)
	await press(g.graphics_menu._back);assert(not g.graphics_menu.visible)

func select_card(c:Vector2i)->bool:
	var before:=Save.capture(g.current_id,g.sim)
	if g._terrain_card_cell!=c and g._terrain_card_cell!=Vector2i(-1,-1):
		key(KEY_ESCAPE);g._process(0.);await process_frame
		assert(not g.pause_menu.visible and g._terrain_card_cell==Vector2i(-1,-1))
	await click_map(c)
	assert(g._terrain_card_cell==c,str([g._terrain_card_cell,c]))
	assert(Save.capture(g.current_id,g.sim)==before,"Inspecting terrain performed a simulation action")
	assert(g.hud._terrain_card_panel.is_visible_in_tree())
	return true

func command(id:String)->bool:
	var b:Button=g.hud._terrain_card_buttons.get(id)
	assert(b!=null and not b.disabled and b.is_visible_in_tree(),str([id,g.sim.terrain_card(g._terrain_card_cell)]))
	await press(b)
	return true

func assigned(cell:Vector2i)->int:
	return g.sim.workers.find_custom(func(w):return w.target==cell and w.state in ["moving","digging","reinforcing"])

func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds173-context-native"),"Isolated QA profile required")
	var phase:=OS.get_cmdline_user_args()[0]
	if phase in ["m02_fresh","m03_brace","m06_charge"]:
		var cfg:=ConfigFile.new()
		assert(not FileAccess.file_exists("user://campaign.cfg"))
		cfg.set_value("campaign","completed",["m01"] if phase=="m02_fresh" else ["m01","m02"] if phase=="m03_brace" else ["m01","m02","m03","m04","m05"])
		assert(cfg.save("user://campaign.cfg")==OK)
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var s=g.sim
	if phase=="m02_fresh":
		assert(not g.graphics.snapshot().context_terrain_card)
		await launch_row(1,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m02" and s.revealed.has(TARGET) and not s.revealed.has(POOL))
		await no_auto();phase_stock(0)
		await click_map(TARGET);assert(s.queued.has(TARGET) and not g.hud._terrain_card_panel.is_visible_in_tree())
		await click_map(TARGET);assert(not s.queued.has(TARGET))
		await context_setting(true)
		# A real click on a hidden square must not expose/select it.
		var before_hidden:=Save.capture(g.current_id,s)
		g.world.focus_cell(POOL,8.,-.7);g.world.render(s,0.)
		var hidden_probe:Vector2=g.world.cam.unproject_position(Vector3(POOL.x,.4,POOL.y))
		assert(root.get_visible_rect().has_point(hidden_probe))
		input_click(hidden_probe);g._process(0.);await process_frame
		assert(s.terrain_card(POOL).is_empty() and g._terrain_card_cell!=POOL and not s.revealed.has(POOL) and Save.capture(g.current_id,s)==before_hidden)
		assert(await select_card(TARGET))
		assert(await command("drill"));assert(s.queued.has(TARGET))
		clock_until("first staged crystal really yielded",func():return s.staged_seam_remaining(TARGET)==3,140.)
		phase_stock(1)
		clock_until("second staged cut partly complete",func():return driller()>=0 and s.workers[driller()].progress>.35,45.)
		assert(await select_card(OTHER))
		assert(await command("drill"));assert(s.queued.has(OTHER))
		clock_until("another real ordinary wall job assigned",func():return assigned(OTHER)>=0,6.)
		assert(s.staged_seam_remaining(TARGET)==3 and driller()>=0)
		var other_index:=assigned(OTHER)
		var other_before:Dictionary=s.workers[other_index].duplicate(true)
		assert(await select_card(TARGET));assert(await command("stop_drill"))
		assert(not s.queued.has(TARGET) and driller()<0 and s.staged_seam_remaining(TARGET)==3 and crystals_on_face()==1)
		assert(s.queued.has(OTHER) and s.workers[other_index]==other_before)
		assert(await select_card(OTHER));assert(await command("stop_drill"));assert(not s.queued.has(OTHER))
		phase_stock(1)
		assert(await select_card(TARGET))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m02" and slot.state.staged_seams[TARGET]==3 and slot.state.piles[FACE].crystal==1 and not slot.state.queued.has(TARGET))
		print("CONTEXT_M02_EXACT_STOP_F5_OK tick ",s.elapsed_ticks," independent worker ",other_index)
		quit();return
	if phase=="m02_cold":
		assert(g.graphics.snapshot().context_terrain_card)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m02" and not g.hud._terrain_card_panel.is_visible_in_tree())
		assert(s.staged_seam_remaining(TARGET)==3 and not s.queued.has(TARGET) and not s.queued.has(OTHER));phase_stock(1)
		assert(await select_card(TARGET));assert(await command("drill"))
		clock_until("remaining three actual portions",func():return s.staged_seam_remaining(TARGET)==0,145.)
		assert(s.cells[TARGET]=="rubble" and not g.hud._terrain_card_panel.is_visible_in_tree() and crystals_on_face()==4);phase_stock(4)
		# Re-select rubble, explicit clear/drill rather than accidental toggle.
		assert(await select_card(TARGET));assert(await command("drill"))
		clock_until("rubble physically cleared",func():return s.cells[TARGET]=="floor",120.)
		await use_mode(FACE,KEY_G)
		clock_until("four independent physical deliveries",func():return s.crystals==4 and s.delivered_crystals==4,230.)
		await use_mode(HOME_ORE,KEY_G)
		clock_until("eight initial loose ore delivered",func():return s.ore==38,180.)
		clock_until("crew free",func():return s.workers.all(func(k):return k.state=="idle"),40.)
		await use_mode(s.base,KEY_7);assert(s.structures[s.base].level==2)
		# Native explicit road button on floor, no action on initial LMB.
		key(KEY_1);assert(await select_card(ROAD));assert(await command("road"))
		clock_until("first context power path",func():return s.roads.get(ROAD,false),100.)
		await use_mode(PAD,KEY_4);clock_until("paid teleport pad",func():return s.structures.has(PAD),165.)
		await use_mode(PAD,KEY_7);assert(s.structures[PAD].level==2)
		var next_road:=visible_site("road",Vector2i(2,5));assert(next_road!=Vector2i(-1,-1))
		await use_mode(next_road,KEY_2);clock_until("second ordinary power path",func():return s.roads.get(next_road,false),120.)
		var plant:=visible_site("power_station",Vector2i(2,6));assert(plant!=Vector2i(-1,-1))
		await use_mode(plant,KEY_3);assert(s.construction_sites.has(plant) and not s.finished)
		clock_until("actual generator powered victory",func():return s.finished and s.structures.get(plant,{}).get("powered",false),180.)
		assert(not s.failed and s.delivered_crystals==4 and not g.hud._terrain_card_panel.is_visible_in_tree())
		print("CONTEXT_M02_COLD_ACTUAL_WIN_OK tick ",s.elapsed_ticks," actual 4 crystals")
		quit();return
	if phase=="m06_charge":
		await launch_row(5,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and not g.graphics.snapshot().context_terrain_card and not s.revealed.has(M06_HARD))
		await context_setting(true)
		assert(await select_card(M06_WEAK));assert(await command("drill"))
		clock_until("native normal passage reveals hard face",func():return s.revealed.has(M06_HARD),70.)
		assert(await select_card(M06_HARD))
		var charge_button:Button=g.hud._terrain_card_buttons.get("charge")
		assert(charge_button!=null and charge_button.disabled)
		var before_untrained:=Save.capture(g.current_id,s)
		input_click(charge_button.get_global_rect().get_center());g._process(0.);await process_frame
		assert(Save.capture(g.current_id,s)==before_untrained and not s.queued.has(M06_HARD))
		key(KEY_ESCAPE);g._process(0.);await process_frame
		clock_until("real starting minerals carried to base",func():return s.ore==20 and s.crystals==2 and s.workers.all(func(k):return k.state=="idle"),150.)
		cell(s.base,KEY_7);cell(s.base,KEY_1);await process_frame
		await press(g.hud._explosives_action)
		clock_until("actual qualified specialist",func():return s.workers.any(func(k):return k.get("explosives_expert",false)),60.)
		var i:int=s.workers.find_custom(func(k):return k.get("explosives_expert",false));var worker:Dictionary=s.workers[i]
		await hold_click(i);await click_right(M06_OUT)
		clock_until("specialist waits away from depot",func():return worker.cell==M06_OUT and worker.state=="idle",35.)
		assert(await select_card(M06_HARD));assert(await command("charge"))
		clock_until("actual empty kit journey",func():return worker.state=="collect_quarry_kit" and worker.pos!=Vector2(worker.cell),20.)
		assert(worker.path.back()==s.base and worker.cargo=="")
		clock_until("actual physical kit issued and carried",func():return worker.state=="carry_quarry_kit" and worker.cargo=="quarry_kit" and worker.cell!=s.base and worker.pos!=Vector2(worker.cell),60.)
		var pos:Vector2=worker.pos;var minerals:Array=[s.ore,s.crystals]
		assert(minerals==[15,2] and s.blast_count==0 and not s.revealed.has(M06_RIG))
		assert(await command("stop_charge"))
		assert(worker.state=="return_quarry_kit" and worker.cargo=="quarry_kit" and worker.target==s.base and worker.pos==pos and not s.queued.has(M06_HARD))
		assert(not g.hud._terrain_card_buttons.has("stop_charge") or g.hud._terrain_card_buttons.stop_charge.disabled)
		assert(g.hud._terrain_card_buttons.charge.disabled and [s.ore,s.crystals]==minerals)
		var stopped:=Save.capture(g.current_id,s)
		input_click(g.hud._terrain_card_buttons.charge.get_global_rect().get_center());g._process(0.);await process_frame
		assert(Save.capture(g.current_id,s)==stopped and s.cells[M06_HARD]=="hard_rock")
		key(KEY_F5)
		var slot:=Save.read_slot()
		assert(slot.state.workers[i].state=="return_quarry_kit" and slot.state.workers[i].pos==pos and slot.state.workers[i].cargo=="quarry_kit")
		print("CONTEXT_M06_LOADED_CANCEL_F5_OK tick ",s.elapsed_ticks," physical position ",pos)
		quit();return
	if phase=="m06_cold":
		assert(g.graphics.snapshot().context_terrain_card)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and not g.hud._terrain_card_panel.is_visible_in_tree())
		var i:int=s.workers.find_custom(func(k):return k.state=="return_quarry_kit")
		assert(i>=0 and s.workers[i].cargo=="quarry_kit" and not s.queued.has(M06_HARD))
		var worker:Dictionary=s.workers[i]
		clock_until("unused physical kit really returned to store",func():return worker.state=="idle" and worker.cell==s.base,60.)
		assert(worker.cargo=="" and s.ore==15 and s.crystals==2 and s.cells[M06_HARD]=="hard_rock")
		assert(await select_card(M06_HARD));assert(await command("charge"))
		clock_until("actual reordered kit physically opens route",func():return s.blast_count==1 and s.revealed.has(M06_RIG),100.)
		assert(not s.finished and not s.recovered_vehicle and s.workers.all(func(k):return k.cargo!="quarry_kit") and not g.hud._terrain_card_panel.is_visible_in_tree())
		cell(M06_SUPPORT,KEY_5)
		clock_until("real support station",func():return s.structures.get(M06_SUPPORT,{}).get("powered",false),85.)
		cell(M06_SUPPORT,KEY_1);await process_frame
		clock_until("actual available driver course",func():return g.hud._transport_action.is_visible_in_tree() and not g.hud._transport_action.disabled,80.)
		await press(g.hud._transport_action)
		clock_until("actual physical recovery and victory",func():return s.finished and s.recovered_vehicle,160.)
		assert(s.blast_count==1 and not s.failed and s.workers.any(func(k):return k.get("driver",false) and k.get("recovery_rig",false) and k.cell==s.base))
		print("CONTEXT_M06_COLD_RETURN_REORDER_WIN_OK tick ",s.elapsed_ticks," blasts ",s.blast_count)
		quit();return
	assert(phase=="m03_brace")
	await launch_row(2,true);g.set_process(false);g._process(0.)
	assert(g.current_id=="m03" and not g.graphics.snapshot().context_terrain_card)
	await context_setting(true)
	assert(await select_card(BRACE_WALL));assert(await command("brace"))
	clock_until("actual hammer worker approaches wall",func():return s.workers.any(func(w):return w.state=="reinforcing" and w.target==BRACE_WALL and not w.path.is_empty()),50.)
	assert(await select_card(BRACE_OTHER));assert(await command("drill"))
	assert(s.queued.has(BRACE_OTHER))
	var other_jobs:Array=s.queued.duplicate()
	assert(await select_card(BRACE_WALL));assert(await command("stop_brace"))
	assert(not s.pending_wall_braces().has(BRACE_WALL) and not s.workers.any(func(w):return w.state=="reinforcing" and w.target==BRACE_WALL))
	assert(not s.reinforced_walls.has(BRACE_WALL) and s.queued==other_jobs and s.queued.has(BRACE_OTHER))
	assert(await select_card(BRACE_WALL));assert(await command("brace"))
	clock_until("same wall physically reinforced by restarted job",func():return s.reinforced_walls.has(BRACE_WALL),60.)
	print("CONTEXT_M03_BRACE_STOP_REORDER_OK tick ",s.elapsed_ticks)
	quit()
