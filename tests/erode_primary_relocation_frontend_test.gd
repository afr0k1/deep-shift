extends "res://tests/erode_field_store_frontend_test.gd"
const ORIGINAL:=Vector2i(3,9)
const NEW_DOOR:=Vector2i(18,7)
const NEXT_CRYSTAL:=Vector2i(19,5)

func inspect_store(c:Vector2i):
	key(KEY_1);view_tile(c);g._process(0.);await process_frame
	assert(g._selected_structure==c, "actual inspected building "+str(c))

func dialog_button(b:Button):
	var dlg:Window=g._evacuation_dialog
	input_click(Vector2(dlg.position)+b.get_global_transform_with_canvas()*(b.size/2.))
	await process_frame;await process_frame;g._process(0.)

func state_before_transfer()->Array:
	var s=g.sim
	return [s.base,s.cells.duplicate(true),s.revealed.duplicate(true),s.structures.duplicate(true),s.workers.duplicate(true),s.ore,s.crystals,s.delivered_crystals,s.recovered_hq,s.elapsed_ticks,s.resource_priority.primary_relocation.duplicate()]

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		await launch_row(9,true)
	else:
		g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m10")
	if "historic" in args:
		assert(not s.primary_relocation_enabled() and s.base==ORIGINAL and not s.resource_priority.has("primary_relocation"))
		await inspect_store(s.base);assert(not g.hud._return_action.visible)
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("primary_relocation"))
		print("M10_PRIMARY_RELOCATION_HISTORIC_OK no retroactive primary transfer action");quit();return
	assert(s.resource_priority.has("primary_relocation") and s.primary_relocation_enabled()==("fresh" in args) and s.hq_cell==Vector2i(25,14) and not s.recovered_hq)
	if "fresh" in args:
		assert(s.base==ORIGINAL and s.resource_priority.primary_relocation.is_empty())
		await inspect_store(ORIGINAL)
		assert(g.hud._return_action.visible and g.hud._return_action.disabled and not s.request_primary_relocation(s.base) and not s.request_primary_relocation(s.hq_cell))
		click_tile(Vector2i(4,9),KEY_2);assert(s.ore==0 and s.roads.has(Vector2i(4,9)))
		for c in [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5)]:
			click_tile(c,KEY_1);ready("genuine northern passage "+str(c),func():return s.cells[c] in ["floor","rubble"])
		ready("crew free",func():return s.workers.all(func(w):return w.state=="idle"))
		await press_store();view_tile(FIELD)
		assert(s.construction_sites.has(FIELD) and not s.structures.has(FIELD) and not s.request_primary_relocation(FIELD))
		ready("worker assembles new Tool Store at true location",func():return s.structures.has(FIELD))
		assert(s.structures[FIELD].field_store_front==NEW_DOOR-FIELD and s.structures[FIELD].level==1 and s.structures[FIELD].powered)
		assert(s.structures[ORIGINAL].level==1 and s.primary_relocation_candidate(FIELD)==FIELD and not s.revealed.has(s.hq_cell))
		click_tile(STOCK,KEY_1)
		clock_until("actual ore pickup underway, not yet deposited",func():return s.workers.any(func(k):return k.cargo=="ore"),70.)
		await inspect_store(FIELD)
		assert(g.hud._return_action.visible and g.hud._return_action.disabled and not s.primary_relocation_error(FIELD).is_empty() and not s.request_primary_relocation(FIELD))
		assert(s.base==ORIGINAL and s.structures.has(ORIGINAL) and s.resource_priority.primary_relocation.is_empty() and s.ore==0)
		ready("in-flight ore paid once into actual store",func():return s.ore==1)
		ready("crew free for relocation",func():return s.workers.all(func(k):return k.state=="idle"))
		await inspect_store(FIELD)
		assert(not g.hud._return_action.disabled and g.hud._return_action.visible,s.primary_relocation_error(FIELD))
		var before:=state_before_transfer()
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		assert(g._evacuation_dialog.visible and g._evacuation_dialog.get_cancel_button().has_focus())
		await dialog_button(g._evacuation_dialog.get_cancel_button());assert(not g._evacuation_dialog.visible and state_before_transfer()==before)
		await inspect_store(FIELD);assert(not g.hud._return_action.disabled)
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		assert(g._evacuation_dialog.visible);await dialog_button(g._evacuation_dialog.get_ok_button())
		assert(not g._evacuation_dialog.visible and s.base==FIELD and s.primary_depot_door()==NEW_DOOR and s.resource_priority.primary_relocation=={"from":ORIGINAL,"to":FIELD})
		assert(not s.structures.has(ORIGINAL) and s.cells[ORIGINAL]=="floor" and s.cells[FIELD]=="base" and s.cells.values().count("base")==1)
		assert(s.workers==before[4] and s.revealed==before[2] and s.ore==before[5] and s.crystals==before[6] and s.delivered_crystals==before[7] and not s.recovered_hq and not s.revealed.has(s.hq_cell))
		assert(s.elapsed_ticks==before[9] and s.structures[FIELD].level==1 and s.structures[FIELD].powered and not g.hud._return_action.visible and not s.request_primary_relocation(FIELD))
		g.world.render(s,0.)
		assert(not g.world.buildings.has(ORIGINAL) and g.world.buildings[FIELD].facing==NEW_DOOR-FIELD and g.world.buildings[FIELD].node.is_visible_in_tree())
		# Save the accepted world through the game's own F5.
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.base==FIELD and slot.state.resource_priority.primary_relocation==s.resource_priority.primary_relocation and not slot.state.structures.has(ORIGINAL))
		for violation in ["fake_old","fake_base","wrong_target","wrong_source","hq","duplicate_base"]:
			var x:=slot.duplicate(true)
			match violation:
				"fake_old":x.state.structures[ORIGINAL]={"kind":"tool_store","powered":true,"level":1}
				"fake_base":x.state.base=ORIGINAL
				"wrong_target":x.state.resource_priority.primary_relocation.to=Vector2i(20,7)
				"wrong_source":x.state.resource_priority.primary_relocation.from=Vector2i(4,9)
				"hq":x.state.resource_priority.primary_relocation.to=s.hq_cell
				"duplicate_base":x.state.cells[ORIGINAL]="base"
			assert(Save._prepare(x).is_empty(),violation)
		print("M10_PRIMARY_RELOCATION_CONFIRMED_OK physically built replacement, pending cargo rejected, cancel exact, confirmed old store gone and new entrance at ",NEW_DOOR," unchanged ore/crew/fog, saved at tick ",s.elapsed_ticks);quit();return
	assert(s.base==FIELD and s.primary_depot_door()==NEW_DOOR and s.structures[FIELD].powered and not s.structures.has(ORIGINAL) and s.cells[ORIGINAL]=="floor")
	if "services" in args:
		assert(s.structures[FIELD].level==1 and s.ore==1 and not g.world.buildings.has(ORIGINAL))
		var worker:int=s.workers.find_custom(func(k):return k.state=="idle")
		var w:Dictionary=s.workers[worker]
		key(KEY_1);g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(worker))
		g._process(0.);await process_frame
		var b:Button=g.hud._miner_buttons["hammer"][0];assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(w.state=="fetching_tool" and w.target==FIELD and (w.path.back() if not w.path.is_empty() else w.cell)==NEW_DOOR and not w.tools.has("hammer"))
		clock_until("tool physically issued at promoted warehouse door",func():return w.tools.has("hammer"),70.)
		assert(w.cell==NEW_DOOR and not s.recovered_hq)
		click_tile(NEXT_CRYSTAL,KEY_1)
		clock_until("crystal physically en route to promoted primary",func():return s.workers.any(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD and k.cargo=="crystal"),100.)
		var carrier:int=s.workers.find_custom(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD);assert(carrier>=0)
		assert(s.crystals==0 and (s.workers[carrier].path.back() if not s.workers[carrier].path.is_empty() else s.workers[carrier].cell)==NEW_DOOR)
		key(KEY_F5);assert(Save.read_slot().state.workers[carrier].field_store_receipt==FIELD)
		print("M10_PRIMARY_RELOCATION_CARGO_OK cold transfer restored, actual tool fetch at door, real crystal headed to same door of promoted anchor");quit();return
	if "hauling" in args:
		var receipts:Array=[];s.depot_crystal_delivered.connect(func(p):receipts.append(p))
		assert(s.crystals==0 and s.workers.any(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD and k.cargo=="crystal"))
		clock_until("in-flight primary delivery completes once",func():return s.crystals==1,70.)
		assert(s.delivered_crystals==1 and receipts==[FIELD] and not s.recovered_hq)
		g.world.render(s,.01)
		assert(not g.world._depot_receipt.needs_frame() and g.world._field_store_receipts.has(FIELD))
		for c in [Vector2i(2,4),Vector2i(4,4),Vector2i(11,6),Vector2i(20,6)]:click_tile(c,KEY_1)
		ready("five genuinely mined ore units",func():return s.ore==5)
		click_tile(FIELD,KEY_7);assert(s.structures[FIELD].level==2 and s.ore==0)
		click_tile(FIELD,KEY_1);assert(not g.hud._explosives_action.disabled and g.hud._explosives_action.is_visible_in_tree())
		input_click(g.hud._explosives_action.get_global_rect().get_center())
		clock_until("actual paid course at promoted store door",func():return s.workers.any(func(k):return k.state=="training_explosives" and k.target==FIELD and k.progress>.15),100.)
		var idx:int=s.workers.find_custom(func(k):return k.state=="training_explosives")
		assert(idx>=0 and s.workers[idx].cell==NEW_DOOR and not s.workers[idx].get("explosives_expert",false))
		key(KEY_F5);assert(Save.read_slot().state.workers[idx].target==FIELD)
		print("M10_PRIMARY_RELOCATION_SCHOOL_OK real crystal accepted once with new physical receipt; five mined ore paid, actual training at true promoted door");quit();return
	assert("win" in args and s.structures[FIELD].level==2 and s.crystals==1 and s.ore==0)
	var j:int=s.workers.find_custom(func(k):return k.state=="training_explosives" and k.target==FIELD)
	assert(j>=0 and s.workers[j].cell==NEW_DOOR and s.workers[j].progress>0.)
	ready("course completes after cold start",func():return s.workers[j].get("explosives_expert",false))
	click_tile(HARD,KEY_9);ready("genuine abandoned headquarters sighted",func():return s.revealed.has(s.hq_cell))
	assert(not s.recovered_hq);ready("physical abandoned HQ recovery after relocation",func():return s.recovered_hq)
	var crystals:Array=s.revealed.keys().filter(func(c):return s.cells[c]=="crystal")
	for c:Vector2i in crystals:click_tile(c,KEY_1)
	ready("recovered distinct mission HQ and 15 actually stored",func():return s.finished,900.)
	assert(not s.failed and s.crystals==15 and s.blast_count==1 and s.structures.has(FIELD) and not s.structures.has(ORIGINAL) and s.base==FIELD)
	print("M10_PRIMARY_RELOCATION_FULL_WIN_OK trained after cold Continue, genuine HQ recovered, real 15/15 with one hard shortcut and primary still at ",s.base);quit()
