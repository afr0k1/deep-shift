extends "res://tests/campaign_field_belt_frontend_test.gd"
func go():
	await setup();var a:=OS.get_cmdline_user_args();var role:String=a[0]
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	var prop:="explosives_expert" if role=="explosives" else role
	if "complete" in a:
		var old:=Save.read_slot();var ix:int=s.workers.find_custom(func(w):return w.state=="training_"+role)
		assert(ix>=0 and not s.workers[ix].get(prop,false) and s.workers[ix].progress==old.state.workers[ix].progress)
		var prev:int=s.workers.filter(func(w):return w.get(prop,false)).size()
		clock_until("individual "+role+" course completes",func():return s.workers[ix].get(prop,false),22.)
		assert(s.workers.filter(func(w):return w.get(prop,false)).size()==prev+1)
		print("PERSONAL_ROLE_COMPLETE_OK ",g.current_id," ",role," graduate=",ix," before=",prev);quit();return
	if role=="geologist" and not s.structures.values().any(func(b):return b.kind=="geological_center"):
		assert(s.construction_sites.values().any(func(b):return b.kind=="geological_center"))
		clock_until("finish the already paid physical geology school",func():return s.structures.values().any(func(b):return b.kind=="geological_center" and b.powered),55.)
	var chosen:=-1
	for step in 1800:
		for i in s.workers.size():
			var offer:Dictionary=s.personal_course_options(i,true).get(role,{})
			if offer.get("status","")=="ready":chosen=i;break
		if chosen>=0:break
		g._process(1./30.)
	assert(chosen>=0,"No legitimately available "+role+" course")
	var picked:=false
	for i in s.workers.size():
		if s.personal_course_options(i,true).get(role,{}).get("status","")!="ready":continue
		g.world.focus_cell(s.workers[i].cell,8.,-.7);g.world.render(s,0.)
		if select_worker(i):chosen=i;picked=true;break
	assert(picked,"screen selection at physical school: "+str(s.workers.map(func(v):return [v.cell,v.state])))
	var w=s.workers[chosen]
	input_click(g.hud._course_action.get_global_rect().get_center());await process_frame;g._process(0.)
	var key_button:Button=g.hud._course_keys[role];assert(key_button.is_visible_in_tree() and not key_button.disabled)
	if "layouts" in a:
		# First run the actual known schools, then an isolated maximal six-button layout.
		var live:Dictionary=g.hud._courses.duplicate()
		var snapshot:=[s.elapsed_ticks,s.crystals,s.ore,s.revealed.duplicate(),s.workers.duplicate(true)]
		for layout in [live,{"driver":"ready","pilot":"ready","sailor":"ready","engineer":"ready","geologist":"ready","explosives":"ready"}]:
			for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
				root.size=size
				for scale_type in ["compact","auto","large"]:
					g.hud.set_ui_scale(scale_type);await process_frame;g.hud.set_personal_courses(layout)
					var controls:Array=[g.hud._course_action]
					for b:Button in g.hud._course_keys.values():
						if b.is_visible_in_tree():controls.append(b)
					if g.hud._belt_action.is_visible_in_tree():controls.append(g.hud._belt_action)
					var occupied:Array=[]
					for b:Button in controls:
						var rect:=b.get_global_rect()
						assert(root.get_visible_rect().grow(.3).encloses(rect) and g.hud._miner_dock.get_global_rect().grow(.3).encloses(rect),str([size,scale_type,b.text,rect]))
						assert(occupied.all(func(other):return not rect.intersects(other)));occupied.append(rect)
		assert(snapshot==[s.elapsed_ticks,s.crystals,s.ore,s.revealed,s.workers])
		root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");await process_frame;g._process(0.)
		print("PERSONAL_COURSE_LAYOUTS_OK 18 real school layouts + 18 six-button stress layouts, visible schools=",g.hud._courses.keys())
	input_click(key_button.get_global_rect().get_center());await process_frame
	assert(w.state=="training_"+role and not w.get(prop,false))
	clock_until("at physical "+role+" school",func():return w.state=="training_"+role and w.progress>.18,50.)
	key(KEY_F5);assert(Save.read_slot().state.workers[chosen].state=="training_"+role)
	print("PERSONAL_ROLE_MID_OK ",g.current_id," ",role," student=",chosen," school=",w.target," cell=",w.cell);quit()
