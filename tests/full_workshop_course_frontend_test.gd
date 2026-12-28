extends "res://tests/m18_stud_workshop_frontend_test.gd"
const Bay:=Vector2i(3,7)
func inspect_shop():
	g.world.focus_cell(SITE,8.,-.7);g.world.render(g.sim,0.);cell(SITE,KEY_1);await process_frame
	assert(g._selected_structure==SITE)
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m18")
	if "prepare" in a:
		if not s.structures.has(SITE):
			if not s.construction_sites.has(SITE):
				assert(s.studs==4 and s.crystals>=3);order_workshop()
			assert(s.construction_sites[SITE].kind=="upgrade_station")
			clock_until("all remaining actual workshop materials",func():return s.structures.get(SITE,{}).get("powered",false),60.)
		assert(s.structures[SITE].workshop_facing==Vector2i.LEFT and s.workshop_bay_owner(Bay)==SITE and s.roads[Bay])
		key(KEY_F5);assert(Save.read_slot().state.structures[SITE].workshop_facing==Vector2i.LEFT)
		print("WORKSHOP_COURSE_READY_OK genuine M18 crane and powered service road");quit();return
	assert(s.structures[SITE].workshop_facing==Vector2i.LEFT)
	if "before" in a:
		await inspect_shop();assert(g.hud._training.is_visible_in_tree() and not g.hud._training.disabled)
		input_click(g.hud._training.get_global_rect().get_center());await process_frame
		clock_until("legacy engineer training at building center",func():return s.workers.any(func(w):return w.state=="training_engineer" and w.progress>.2),30.)
		var i:int=s.workers.find_custom(func(w):return w.state=="training_engineer")
		assert(i>=0 and s.workers[i].cell==SITE and not s.workers[i].has("course_bay") and s.workers[i].cell!=Bay)
		key(KEY_F5);assert(Save.read_slot().state.workers[i].cell==SITE)
		print("WORKSHOP_COURSE_OLD_CENTER_OK engineer stood inside crane ",SITE," rather than service road ",Bay);quit();return
	if "compat" in a:
		var j:int=s.workers.find_custom(func(w):return w.state=="training_engineer")
		assert(j>=0 and not s.workers[j].has("course_bay") and s.workers[j].cell==SITE)
		clock_until("old active course finishes in place",func():return s.workers[j].get("engineer",false),6.)
		assert(s.workers[j].cell==SITE);print("WORKSHOP_COURSE_HISTORIC_OK no restart/teleport of active older course");quit();return
	if "complete" in a or "dark" in a:
		var j:int=s.workers.find_custom(func(w):return w.state=="training_engineer")
		assert(j>=0 and s.workers[j].course_bay==Bay and s.workers[j].cell==Bay and s.workers[j].progress>.2)
		if "dark" in a:
			await inspect_shop();var b:Button=g.hud._power_action;assert(not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
			assert(not s.structures[SITE].powered);var phase:float=s.workers[j].progress
			for i in 115:g._process(1./30.)
			assert(s.workers[j].cell==Bay and s.workers[j].progress==phase and not s.workers[j].get("engineer",false))
			input_click(b.get_global_rect().get_center());await process_frame;assert(s.structures[SITE].powered)
		clock_until("graduate at the actual service road",func():return s.workers[j].get("engineer",false),8.)
		assert(s.workers[j].cell==Bay and not s.workers[j].has("course_bay"))
		print("WORKSHOP_COURSE_NEW_COMPLETE_OK lane=",Bay," dark=",("dark" in a));quit();return
	if "cold-walk" not in a:
		await inspect_shop();input_click(g.hud._training.get_global_rect().get_center());await process_frame
		var j:int=s.workers.find_custom(func(w):return w.state=="training_engineer")
		assert(j>=0 and s.workers[j].course_bay==Bay)
		if not s.workers[j].path.is_empty() and "start" in a:
			assert(s.workers[j].path.back()==Bay)
			key(KEY_F5);assert(Save.read_slot().state.workers[j].path.back()==Bay)
			print("WORKSHOP_COURSE_WALK_OK station=",SITE," path ends on ",Bay);quit();return
	clock_until("worker attends on service road",func():return s.workers.any(func(w):return w.state=="training_engineer" and w.progress>.2),30.)
	var j:int=s.workers.find_custom(func(w):return w.state=="training_engineer");assert(j>=0 and s.workers[j].cell==Bay and s.workers[j].course_bay==Bay)
	g.world.render(s,0.);var pose:Vector3=g.world.miners[j].position
	assert(Vector2(pose.x,pose.z).distance_to(Vector2(Bay))<.55 and Vector2(pose.x,pose.z).distance_to(Vector2(SITE))>.6)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[j].course_bay==Bay)
	for bad in ["inside","duplicate","other_state","side","direction","not_a_road","fake_walk","missing_lane"]:
		var x:Dictionary=slot.duplicate(true);var q:Dictionary=x.state.workers[j]
		match bad:
			"inside":q.cell=SITE;q.pos=Vector2(SITE)
			"duplicate":x.state.workers.append(q.duplicate(true))
			"other_state":q.state="idle"
			"side":q.course_bay=SITE+Vector2i.UP
			"direction":x.state.structures[SITE].erase("workshop_facing")
			"not_a_road":x.state.roads.erase(Bay)
			"fake_walk":q.path=[SITE]
			"missing_lane":q.erase("course_bay")
		assert(Save._prepare(x).is_empty())
	print("WORKSHOP_COURSE_NEW_MID_OK engineer ",j," at real road=",Bay," scene=",pose," eight bad lanes refused");quit()
