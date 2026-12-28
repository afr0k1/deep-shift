extends "res://tests/m23_two_slot_guard_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "m03" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	if "m03" in a:await early_drilling();quit();return
	if "arrive" in a:
		assert(g.current_id=="m23" and range(5).all(func(k):return s.workers[k].target==POSTS[k] and s.workers[k].state=="direct_move"))
		clock_until("all five cold-resumed personal orders reach the right posts",func():return range(5).all(func(k):return s.workers[k].cell==POSTS[k] and s.workers[k].state=="idle"),40.)
		var post_sizes:Array=[]
		for k in 5:
			await choose(k);var post:Vector2i=s.workers[k].cell
			var residents:Array=s.workers.filter(func(w):return w.cell==post and w.vehicle=="" and Vector2(w.pos).distance_squared_to(Vector2(s.workers[k].pos))<=.04)
			post_sizes.append(residents.size())
			assert(g.hud._crew_stack_cycle.is_visible_in_tree()==(residents.size()>1) and s.workers[k].tools==["pusher","sonic"],str([k,post,residents.size(),g.hud._crew_stack_position]))
		assert(post_sizes.has(1));print("M23_AFTER_ACTUAL_SEPARATION_POST_COUNTS ",post_sizes)
		assert(range(5).all(func(k):return s._guard_on_duty(s.workers[k])));print("M23_COLD_FIVE_STACKED_MINERS_REACH_INDIVIDUAL_POSTS ",POSTS);quit();return
	assert(g.current_id=="m23" and s.defense_alert_active and not s.auto_collect and range(5).all(func(k):return s.workers[k].tools==["pusher","sonic"] and s.workers[k].cell==s.base and s.workers[k].state=="idle"))
	key(KEY_1)
	var sampled:Array=[];var hit:=Vector2.INF;var landed:int=-1
	var initial:Array=s.workers.duplicate(true);var t:int=s.elapsed_ticks
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(s.base,8.,yaw);g.world.render(s,0.)
		var unique:Array=[]
		for k in 5:
			var actor:Node3D=g.world.miners[k]
			for y in [.12,.30,.5,.7]:
				for x in [-.21,-.105,0.,.105,.21]:
					for z in [-.17,0.,.17]:
						var pixel:Vector2=g.world.cam.unproject_position(actor.global_position+Vector3(x,y,z));g.world._pick(pixel)
						if g.world._is_crew_pointer_blocked(pixel):continue
						var ix:int=g.world._pick_miner(pixel,g.world._pick_distance_sq)
						if ix in range(5) and ix not in unique:
							input_click(pixel)
							if g._selected_miner==ix:
								unique.append(ix)
								if not hit.is_finite():hit=pixel;landed=ix
		unique.sort();sampled.append([yaw,unique])
	g.world.focus_cell(s.base,8.,-.7);g.world.render(s,0.)
	assert(hit.is_finite() and landed>=0)
	for n in 5:input_click(hit);assert(g._selected_miner==landed)
	assert(s.workers==initial and s.elapsed_ticks==t)
	if "before" in a:
		assert(not g.hud.has_signal("crew_stack_requested"))
		print("M23_FIVE_PEOPLE_IDENTICAL_CELL_REAL_PICKING ",[s.base,landed,hit,sampled,range(5).map(func(k):return g.world.miners[k].global_position)])
		quit();return
	var camera:Transform3D=g.world.cam.global_transform
	for n in [1,2,3,4,0]:await cycle_crew(n,5)
	assert(s.workers==initial and s.elapsed_ticks==t and g.world.cam.global_transform==camera)
	key(KEY_SPACE);assert(g.paused and not g.pause_menu.visible);await cycle_crew(1,5)
	assert(s.workers==initial and s.elapsed_ticks==t);key(KEY_SPACE)
	if "layouts" in a:
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var dock:Panel=g.hud._miner_dock;var b:Button=g.hud._crew_stack_cycle;var r:=b.get_global_rect()
				assert(b.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(r) and dock.get_global_rect().grow(.7).encloses(r))
				assert(b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x<b.size.x-6)
				for node in dock.get_children():
					if node!=b and node is Control and node.is_visible_in_tree():assert(not r.intersects(node.get_global_rect()),str([size,scale_type,r,node.name,node.get_global_rect()]))
				await cycle_crew((g._selected_miner+1)%5,5)
		assert(s.workers==initial and s.elapsed_ticks==t);print("M23_FIVE_PEOPLE_18_REAL_CYCLE_LAYOUTS");quit();return
	input_click(hit);assert(g._selected_miner==landed)
	if "box" in a:
		var grouped:=await group_select(0,1)
		assert(grouped and g.world.crew_box_indices.size()>=2 and not g.hud._crew_stack_cycle.is_visible_in_tree() and g._selected_miner<0)
		print("M23_DRAG_GROUP_DOES_NOT_OPEN_INDIVIDUAL_CYCLE ",g.world.crew_box_indices);quit();return
	for k in 5:
		if k>0:await cycle_crew(k,5)
		assert(g._selected_miner==k);await click_right(POSTS[k]);assert(s.workers[k].state=="direct_move" and s.workers[k].target==POSTS[k])
	assert(s.elapsed_ticks==t and range(5).all(func(k):return s.workers[k].cell==s.base and s.workers[k].tools==["pusher","sonic"]))
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
	print("M23_FIVE_SEPARATE_CREW_ORDERS_WITHOUT_MOVING_OR_ORBITING_TO_RESELECT ",[s.elapsed_ticks,POSTS]);quit()
func cycle_crew(index:int,total:int):
	var b:Button=g.hud._crew_stack_cycle
	assert(b.is_visible_in_tree() and not b.disabled,str([g._selected_miner,b.visible,g.mode]))
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g._selected_miner==index and b.text=="В этой клетке: %d из %d  →"%[index+1,total],str([g._selected_miner,index,b.text]))
func early_drilling():
	var s=g.sim;var bay:=Vector2i(10,2);var face:=Vector2i(10,1)
	assert(s.workers.size()==3 and s.cells[bay]=="floor" and s.cells[face]=="wall" and s.resource_priority.get("selection_hold")==true)
	for k in 3:
		await route_to(k,bay);clock_until("individual M03 miner reaches shared workface",func():return s.workers[k].cell==bay and s.workers[k].state=="idle",50.)
	var front:=false
	for k in 3:
		g.world.focus_cell(bay,8.,-.7);g.world.render(s,0.)
		if click_worker_pixel(k):front=true;break
	assert(front and g.hud._crew_stack_cycle.is_visible_in_tree());var worker:int=g._selected_miner
	await click_right(face);clock_until("normal personal wall order at shared face",func():return s.workers[worker].state=="digging" and s.workers[worker].progress>0.,8.)
	assert(s.workers[worker].cell==bay and not s.is_selected_driller_held(worker))
	for n in range(1,4):await cycle_crew((worker+n)%3,3)
	assert(s.is_selected_driller_held(worker))
	var depth:float=s.workers[worker].progress;steps(24);assert(s.workers[worker].progress==depth)
	await cycle_crew((worker+1)%3,3);assert(not s.is_selected_driller_held(worker));steps(8)
	assert(s.workers[worker].progress>depth and s.queued.has(face) and not s.finished and s.workers[(worker+1)%3].state=="idle")
	print("M03_STACK_CHOSEN_ACTIVE_DRILLER_HOLDS_THEN_RESUMES_PROPER_OWNER ",[worker,depth,s.workers[worker].progress])
