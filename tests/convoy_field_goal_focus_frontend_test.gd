extends "res://tests/m09_independent_freight_frontend_test.gd"

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	assert(not g.menu._continue_button.disabled);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id in ["m06","m10","m20"] and not s.failed and not s.finished)
	var p:Vector2i=s.recover_cell if g.current_id=="m06" else s.hq_cell
	if "moving" in a:
		var w:Array=s.workers.filter(func(w):return w.state=="recovery_return" and w.get("recovery_rig",false))
		assert(w.size()==1)
		clock_until("returning found rig physically moves away from its discovery cell",func():return w[0].cell!=s.recover_cell and w[0].cell!=s.base,25.)
		p=w[0].cell
	elif g.current_id=="m20" and "buried" in a:
		assert(not s.revealed.has(p) and s.workers[0].state=="digging")
		clock_until("real eastern bank opens headquarters",func():return s.revealed.has(p),25.)
	elif g.current_id=="m06" and "sighted" in a:
		assert(not s.revealed.has(p))
		clock_until("specialist physically opens first hard face",func():return s.revealed.has(p),50.)
		assert(not s.workers.any(func(w):return w.get("recovery_rig",false)))
	elif g.current_id=="m10" and "hidden" not in a:
		clock_until("actual demolition reveals abandoned store",func():return s.revealed.has(p),100.)
	assert(s.revealed.has(p)==("hidden" not in a) and not s.recovered_hq)
	key(KEY_F1);g.world.focus_cell(s.base if p!=s.base else Vector2i.ONE,9.,-.7);g.world.render(s,0.);g._process(0.)
	var before:=[s.elapsed_ticks,s.oxygen_remaining,s.workers.duplicate(true),s.revealed.duplicate(true),s.queued.duplicate(true),s.crystals,s.ore,s.recovered_hq,s.recovered_vehicle]
	var view:Vector3=g.world.center+g.world.pan
	var selection:=[g._selected_miner,g._selected_vehicle,g._selected_structure]
	var hidden:bool="hidden" in a
	var hits:=0
	if hidden or "old" in a:
		assert(not g.hud._goal_focus.is_visible_in_tree() and g._visible_field_goal()==s.NONE)
		key(KEY_F9);await process_frame
		assert((g.world.center+g.world.pan).is_equal_approx(view))
	else:
		assert(g._visible_field_goal()==p and g.hud._goal_focus.is_visible_in_tree(),str([p,g._visible_field_goal(),g.hud._goal_focus.visible,s.workers]))
		if g.current_id=="m20":assert(not g.hud._objective.text.contains("скрыт") and g.hud._objective.text.to_lower().contains("штаб"),g.hud._objective.text)
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size;await process_frame
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);g._process(0.);await process_frame
				var b:Button=g.hud._goal_focus;var label:Label=g.hud._objective
				assert(b.is_visible_in_tree() and not b.disabled and root.get_visible_rect().encloses(b.get_global_rect()))
				assert(not b.get_global_rect().intersects(label.get_global_rect()) and label.get_line_count()==label.get_visible_line_count(),str([size,density,label.text,label.size,label.get_line_count(),label.get_visible_line_count()]))
				g.world.focus_cell(s.base if p!=s.base else Vector2i.ONE,9.,{"compact":-.7,"auto":1.4,"large":-2.8}[density])
				if density=="auto":key(KEY_F9)
				else:input_click(b.get_global_rect().get_center())
				var at:Vector3=g.world.center+g.world.pan
				assert(Vector2(at.x,at.z).distance_to(Vector2(p))<.01 and g.world.view_mode=="top",str([size,density,p,at]))
				hits+=1
				var loc:=screen_cell(p)
				assert(loc.is_finite() and not g.world._is_crew_pointer_blocked(loc),str(["obscured target",size,density,p,loc,g.world.orbit]))
		g.world.focus_cell(s.base if p!=s.base else Vector2i.ONE,9.,-.7)
		var away:Vector3=g.world.center+g.world.pan
		key(KEY_F4);assert(g.pause_menu.reading_brief);key(KEY_F9);assert((g.world.center+g.world.pan).is_equal_approx(away));key(KEY_F4)
	assert(selection==[g._selected_miner,g._selected_vehicle,g._selected_structure])
	assert(before==[s.elapsed_ticks,s.oxygen_remaining,s.workers,s.revealed,s.queued,s.crystals,s.ore,s.recovered_hq,s.recovered_vehicle])
	print("RECOVERY_GOAL_CHECK ",[g.current_id,p,s.revealed.has(p),s.elapsed_ticks,g.hud._objective.text]," clear geometric views=",hits)
	if not hidden and "old" not in a:
		if g.current_id=="m06" and "moving" in a:
			clock_until("framing is not a return: driver reaches actual store",func():return s.finished and s.recovered_vehicle,30.)
		elif g.current_id=="m10":
			clock_until("found depot must actually be reached",func():return s.recovered_hq,35.)
			assert(not s.finished and s.crystals<s.goal and g.hud._objective.text.contains("Накопите"))
		elif g.current_id=="m20":
			clock_until("unloaded frontier driver must actually reach the depot",func():return s.finished and s.recovered_hq,30.)
		if s.finished or s.recovered_hq:
			assert(g._visible_field_goal()==s.NONE and not g.hud._goal_focus.is_visible_in_tree())
			print("RECOVERY_GOAL_LEAVES_WHEN_NO_LONGER_NEEDED ",[g.current_id,s.finished,s.recovered_hq,s.recovered_vehicle,s.crystals])
	quit()
