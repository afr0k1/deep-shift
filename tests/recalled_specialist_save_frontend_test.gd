extends "res://tests/campaign_field_belt_frontend_test.gd"
# Requires an earned campaign profile with an M06 double-qualified veteran.
# The separate detached branch receives a copy of the real slot only.
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		assert(Campaign.entry("m13",g.completed).unlocked);await launch_row(12)
		g.set_process(false);g._process(0.)
		assert(g.sim.active_worker_count()==5 and not g.sim.strict_explosives_training)
		var b:Button=g.hud._main_recruit_button
		assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("actual two-role campaign miner",func():return g.sim.active_worker_count()==6,5.)
	else:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		g.set_process(false);g._process(0.)
	assert(g.current_id=="m13" and g.sim.workers.size()==6 and not g.sim.strict_explosives_training)
	var w:Dictionary=g.sim.workers[5]
	assert(w.get("explosives_expert",false) and w.get("driver",false) and not g.sim.can_train_explosives(g.sim.base))
	var detached:bool="detach" in args
	assert(g.crew_service.archived==detached)
	if not detached:
		assert(g.crew_service.assigned.has(5) and g.crew_service.assigned[5].begins_with("m06:"))
	else:assert(g.crew_service.assigned.is_empty() and g.crew_service.roster.is_empty())
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m13" and slot.state.workers[5].explosives_expert and slot.state.workers[5].driver)
	assert(slot.service==g.crew_service.checkpoint() and not slot.state.strict_explosives_training)
	# Neither a new recruit without a record nor a starting miner gains a role.
	for kind in ["no_record","starter","course","false_role","no_recruit"]:
		var bad:=slot.duplicate(true)
		match kind:
			"no_record":bad.erase("service")
			"starter":bad.state.workers[0].explosives_expert=true
			"course":bad.state.workers[5].state="training_explosives";bad.state.workers[5].target=g.sim.base
			"false_role":bad.state.workers[5].explosives_expert=false
			"no_recruit":bad.state.reinforcements_enabled=false
		assert(Save._prepare(bad).is_empty(),kind)
	print("RECALLED_QUALIFICATION_SAVE_OK detached=",detached," local_training=false dual_qualified=true; five malformed cases rejected")
	quit()
