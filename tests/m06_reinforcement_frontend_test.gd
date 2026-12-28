extends "res://tests/campaign_field_belt_frontend_test.gd"
const WEAK:=Vector2i(4,3)
const HARD:=Vector2i(7,3)
const SUPPORT:=Vector2i(2,2)
const RIG:=Vector2i(10,3)

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "legacy" in args:
		assert(g.completed.has("m02") and g.completed.has("m03"))
		await launch_row(5);g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and g.sim.oxygen_remaining<0 and g.sim.revealed.has(g.sim.base))
		cell(g.sim.base,KEY_1);await process_frame
		assert(g._selected_structure==g.sim.base and not g.sim.reinforcements_enabled and not g.hud._reinforcement_button.is_visible_in_tree())
		key(KEY_F5);assert(not Save.read_slot().state.reinforcements_enabled)
		print("M06_LEGACY_BASELINE_OK visible Store yet no recruitment")
		quit();return
	if "legacy-read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and not g.sim.reinforcements_enabled)
		cell(g.sim.base,KEY_1);await process_frame
		assert(not g.hud._reinforcement_button.is_visible_in_tree())
		print("M06_LEGACY_CONTINUE_OK")
		quit();return
	if "write" in args:
		assert(g.completed.has("m02") and g.completed.has("m03") and not g.completed.has("m06"))
		await launch_row(5);g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and g.sim.oxygen_remaining<0 and not g.sim.revealed.has(RIG))
		assert(g.sim.allowed_modes==["dig","dynamite","collect","upgrade","train_explosives","support_station","train_driver","request_reinforcement"])
		cell(g.sim.base,KEY_1);await process_frame
		var b:Button=g.hud._reinforcement_button
		assert(b.is_visible_in_tree() and not b.disabled)
		var count:int=g.sim.workers.size()
		var stock:=[g.sim.ore,g.sim.crystals]
		input_click(b.get_global_rect().get_center());input_click(b.get_global_rect().get_center());await process_frame
		assert(b.disabled and not g.sim.pending_reinforcement.is_empty() and g.sim.workers.size()==count and [g.sim.ore,g.sim.crystals]==stock)
		clock_until("M06 actual pending recruit",func():return g.sim.pending_reinforcement.remaining<.85,5.)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.pending_reinforcement==g.sim.pending_reinforcement and slot.state.workers.size()==count)
		print("M06_REINFORCEMENT_PENDING_OK actual prior campaign, free single request")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and not g.sim.pending_reinforcement.is_empty() and not g.sim.revealed.has(RIG))
		var count:int=g.sim.workers.size()
		clock_until("M06 physical arrival after cold Continue",func():return g.sim.workers.size()==count+1,5.)
		assert(g.sim.workers[count].cell.distance_to(g.sim.base)==1. and g.sim.pending_reinforcement.is_empty() and not g.sim.revealed.has(RIG))
		assert(not g.sim.workers[count].get("driver",false) and not g.sim.workers[count].get("explosives_expert",false) and g.sim.workers[count].tools==["drill"])
		cell(WEAK,KEY_1);clock_until("real opening to hard wall",func():return g.sim.revealed.has(HARD),90.)
		cell(HARD,KEY_9)
		assert(not g.sim.queued.has(HARD) and g.sim.blast_count==0)
		clock_until("actual starting mineral stock delivered",func():return g.sim.ore>=20 and g.sim.crystals>=2 and g.sim.workers.all(func(w):return w.state=="idle"),150.)
		cell(g.sim.base,KEY_7);cell(g.sim.base,KEY_1)
		var b:Button=g.hud._explosives_action;assert(b.visible and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("actual qualified specialist",func():return g.sim.workers.any(func(w):return w.get("explosives_expert",false)),60.)
		cell(HARD,KEY_9)
		clock_until("actual cave opening after specialist action",func():return g.sim.revealed.has(RIG) and g.sim.blast_count==1,90.)
		assert(not g.sim.finished and not g.sim.recovered_vehicle)
		cell(SUPPORT,KEY_5)
		clock_until("real support station built",func():return g.sim.structures.get(SUPPORT,{}).get("powered",false),90.)
		cell(SUPPORT,KEY_1);await process_frame
		clock_until("driver training available",func():return g.hud._transport_action.visible and not g.hud._transport_action.disabled,90.)
		input_click(g.hud._transport_action.get_global_rect().get_center())
		clock_until("qualified driver actually returns Small Digger",func():return g.sim.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false)),90.)
		key(KEY_F5);assert(Save.read_slot().state.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false)))
		assert(not g.sim.finished and g.sim.workers.size()==count+1)
		print("M06_REINFORCEMENT_RETURN_PENDING_OK actual qualified action and physical driver in transit")
		quit();return
	if "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m06" and not g.sim.finished and g.sim.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false)))
		var count:int=g.sim.workers.size()
		clock_until("actual recovery victory after cold Continue",func():return g.sim.finished and g.sim.recovered_vehicle,90.)
		assert(g.sim.workers.size()==count and g.sim.workers.any(func(w):return w.get("recovery_rig",false) and w.get("driver",false) and w.cell==g.sim.base))
		if "report" in args:await preload("res://tests/support/recovery_report_checks.gd").verify(self,g,"Машина на базе","Водитель вернул Small Digger на базу.")
		print("M06_REINFORCEMENT_COLD_VICTORY_OK real specialist and driver, physical recovered rig, crew ",count)
		quit();return
	assert(false,"required mode")
