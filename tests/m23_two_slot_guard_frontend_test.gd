extends "res://tests/m23_carried_repellent_frontend_test.gd"
const POSTS:=[Vector2i(2,5),Vector2i(5,5),Vector2i(5,7),Vector2i(6,7),Vector2i(5,9)]
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var w:Dictionary=s.workers[GUARD];var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m23" and s.resource_priority.get("basics_sonic_belt")==true and not s.auto_collect)
	if "before" in a:
		assert(w.tools==["drill","pusher"] and w.belt_level==0 and w.cell==STAND)
		key(KEY_1);await choose(GUARD);var b:Button=g.hud._miner_buttons.sonic[0]
		assert(b.is_visible_in_tree() and b.disabled and not g.hud.has_signal("sonic_exchange_requested"))
		print("M23_PREVIOUS_FULL_BELT_NO_DIRECT_SWAP ",[w.tools,w.cell,b.text]);quit();return
	if "legacy" in a:
		assert(not s.resource_priority.has("basics_belt_exchange"));key(KEY_1);await choose(GUARD)
		assert(not g.hud._sonic_exchange.is_visible_in_tree() and g.hud._miner_buttons.sonic[0].disabled)
		print("M23_LEGACY_TWO_SLOT_GUARD_REQUIRES_BELT_UPGRADE");quit();return
	assert(s.resource_priority.get("basics_belt_exchange")==true)
	if "layouts" in a:
		var expected:String=s.belt_exchange_offer(GUARD);assert(expected in ["drill","sonic","cancel"])
		key(KEY_1);await choose(GUARD)
		var b:Button=g.hud._sonic_exchange;var snapshot:=[s.workers.duplicate(true),s.elapsed_ticks]
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var r:=b.get_global_rect();var dock:Panel=g.hud._miner_dock
				assert(b.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(r) and dock.get_global_rect().grow(.7).encloses(r))
				assert(b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x<b.size.x-6)
				for node in dock.get_children():
					if node!=b and node is Control and node.is_visible_in_tree():assert(not r.intersects(node.get_global_rect()),str([size,scale_type,r,node.name,node.get_global_rect()]))
		assert(snapshot==[s.workers,s.elapsed_ticks]);print("M23_EXCHANGE_18_LAYOUTS ",expected);quit();return
	if "squad" in a:
		assert(w.tools==["drill","pusher"] and w.cell==STAND and s.workers.size()==9)
		for k in range(1,5):
			key(KEY_1);await choose(k);var b:Button=g.hud._miner_buttons.pusher[0]
			assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
			clock_until("different guard gets ordinary Pusher #"+str(k),func():return s.workers[k].state=="idle" and s.workers[k].tools.has("pusher"),30.)
			assert(g._selected_miner==k);await click_right(POSTS[k])
			clock_until("move guard off common depot berth "+str(k),func():return s.workers[k].cell==POSTS[k] and s.workers[k].state=="idle",30.)
		await alert(true)
		var t:int=s.elapsed_ticks
		for k in 5:await exchange(k,"sonic")
		assert(s.elapsed_ticks==t and range(5).all(func(k):return s.workers[k].tools==["drill","pusher"] and s.workers[k].tool_pending=="sonic" and s.workers[k].exchange_out=="drill" and s.workers[k].cell==POSTS[k]))
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M23_FIVE_REAL_GUARDS_EXCHANGE_QUEUED t=",t," tools still original");quit();return
	if "five" in a:
		assert(s.defense_alert_active and range(5).all(func(k):return s.workers[k].state=="fetching_tool" and s.workers[k].tools.has("drill")))
		var delivered:Dictionary={}
		clock_until("each individually exchanges at the observed depot",func():
			for k in 5:
				if s.workers[k].tools==["pusher","sonic"] and not delivered.has(k):delivered[k]=[s.workers[k].cell,s.elapsed_ticks]
			return delivered.size()==5,45.)
		assert(delivered.values().all(func(v):return v[0]==s.base) and range(5).all(func(k):return not s._drill_qualified(s.workers[k],Vector2i(4,4)) and s.workers[k].belt_level==0))
		if "stack-seed" in a:
			assert(range(5).all(func(k):return s.workers[k].cell==s.base and s.workers[k].pos==s.workers[0].pos and s.workers[k].state=="idle"))
			key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
			print("M23_FIVE_FIELD_GUARDS_OVERLAP_AFTER_ALL_EXCHANGES ",[s.elapsed_ticks,s.base,delivered]);quit();return
		# Five bodies may now occupy exactly the same depot door. Select the
		# surface exposed by the real ray, send that particular person to post.
		for unused in 5:
			var k:=front_guard();assert(k>=0 and s.workers[k].cell==s.base and k<5)
			await click_right(POSTS[k]);clock_until("one actual visible guard departs to post "+str(k),func():return s.workers[k].state=="idle" and s.workers[k].cell==POSTS[k],30.)
		assert(range(5).all(func(k):return s._guard_on_duty(s.workers[k]) and s.workers[k].tools==["pusher","sonic"] and s.workers[k].cell==POSTS[k]) and range(5,9).all(func(k):return s.workers[k].tools.has("drill")))
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M23_FIVE_TWO_SLOT_GUARDS_FOUR_DRILLERS positions=",POSTS," received=",delivered);quit();return
	if "winner" in a:
		assert(s.workers.size()==9 and range(5).all(func(k):return s.workers[k].tools==["pusher","sonic"] and s.workers[k].cell==POSTS[k] and s._guard_on_duty(s.workers[k])))
		await auto_on();key(KEY_1);await gather_eleven()
		clock_until("slug approaches five-guard station",func():return s.monsters.any(func(m):return m.kind=="slug" and m.state=="roaming" and m.cell.distance_squared_to(STAND)<=4),300.)
		var mob:int=s.monsters.find_custom(func(m):return m.kind=="slug" and m.state=="roaming" and m.cell.distance_squared_to(STAND)<=4)
		await place_at(GUARD,STAND);clock_until("one dedicated guard repels the actual slug",func():return s.monsters[mob].get("sonic_retreat",0.)>0.,4.)
		await finish_field()
		assert(s.finished and not s.failed and s.crystals>=45 and range(5).all(func(k):return s.workers[k].cell==POSTS[k] and s.workers[k].tools==["pusher","sonic"] and s.workers[k].belt_level==0 and s._guard_on_duty(s.workers[k])))
		print("M23_FIVE_UNUPGRADED_GUARDS_FOUR_MINERS_FINISH ",[s.crystals,s.delivered_crystals,s.active_worker_count(),s.elapsed_ticks]);quit();return
	if "request" in a:
		await exchange(GUARD,"sonic")
		assert(w.state=="fetching_tool" and w.exchange_out=="drill" and w.tool_pending=="sonic" and w.tools==["drill","pusher"] and w.belt_level==0)
		clock_until("worker is partway down the first real edge with both original tools",func():return w.cell==STAND and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)),4.)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
		for issue in ["tag","give","overwrite","retain","space","elsewhere"]:
			var bad:Dictionary=slot.duplicate(true);var u:Dictionary=bad.state.workers[GUARD]
			match issue:
				"tag":bad.state.resource_priority.erase("basics_belt_exchange")
				"give":u.exchange_out="pusher"
				"overwrite":u.tool_pending="hammer"
				"retain":u.erase("exchange_out")
				"space":u.belt_level=1
				"elsewhere":u.target=STAND
			assert(Save._prepare(bad).is_empty(),issue)
		print("M23_EXCHANGE_IN_FLIGHT_NATURAL_F5 ",[s.elapsed_ticks,w.pos,w.tools]);quit();return
	if "cancel" in a:
		assert(w.exchange_out=="drill" and w.tools==["drill","pusher"] and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)))
		var before:Vector2=w.pos;var next:Vector2i=w.path.front();var stock:=[s.crystals,s.ore,s.piles.duplicate(true)]
		await exchange(GUARD,"cancel")
		assert(w.pos==before and not w.has("exchange_out") and not w.has("tool_pending") and w.state=="direct_move" and w.target==next)
		clock_until("cancel completes only the edge already underfoot",func():return w.state=="idle",5.)
		assert(w.cell==next and w.tools==["drill","pusher"] and stock==[s.crystals,s.ore,s.piles])
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M23_EXCHANGE_CANCEL_PRESERVES_BELT_NO_TELEPORT ",[before,next,w.tools]);quit();return
	if "commit" in a:
		assert(w.tools==["drill","pusher"] and w.exchange_out=="drill" and w.belt_level==0)
		clock_until("only arrival and issuance at Tool Store exchange the drill",func():return w.state=="idle" and w.tools.has("sonic"),15.)
		assert(w.cell==s.base and w.tools==["pusher","sonic"] and not w.has("exchange_out") and not s._drill_qualified(w,Vector2i(4,4)))
		await route_to(GUARD,STAND);clock_until("two-tool guard returns to station",func():return w.cell==STAND and w.state=="idle",20.)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers);print("M23_PURE_GUARD_TWO_SLOTS_NO_DRILL ",[w.tools,w.belt_level]);quit();return
	if "reverse" in a:
		assert(w.tools==["pusher","sonic"] and w.belt_level==0)
		await exchange(GUARD,"drill")
		assert(w.state=="fetching_tool" and w.tools.has("sonic") and not w.tools.has("drill") and w.exchange_out=="sonic")
		clock_until("reverse exchange only at actual depot",func():return w.state=="idle" and w.tools.has("drill"),15.)
		assert(w.cell==s.base and w.tools==["pusher","drill"] and w.belt_level==0 and s._drill_qualified(w,Vector2i(4,4)))
		print("M23_REVERSE_AT_STORE_READY_TO_DRILL_WITHOUT_BELT_UPGRADE ",w.tools);quit();return
	assert(false,"unsupported test branch");quit()
func exchange(k:int,kind:String):
	key(KEY_1);await choose(k);assert(g._selected_miner==k)
	var b:Button=g.hud._sonic_exchange;var expected:Dictionary={"sonic":"Бур → отпугиватель","drill":"Отпугиватель → бур","cancel":"Отменить обмен"}
	assert(b.is_visible_in_tree() and not b.disabled and b.text==expected[kind],str([k,g._selected_miner,kind,b.text,b.visible,g.sim.workers[k].tools,g.sim.workers[k].state,g.sim.belt_exchange_offer(k)]))
	input_click(b.get_global_rect().get_center());await process_frame
func front_guard()->int:
	key(KEY_1)
	var s=g.sim
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(s.base,8.,yaw);g.world.render(s,0.)
		for k in 5:
			if s.workers[k].cell!=s.base:continue
			var actor:Node3D=g.world.miners[k]
			for y in [.34,.52,.7,1.,.1]:
				for x in [0.,.2,-.2]:
					var at:Vector2=g.world.cam.unproject_position(actor.global_position+Vector3(x,y,0.));g.world._pick(at)
					if g.world._is_crew_pointer_blocked(at):continue
					var candidate:int=g.world._pick_miner(at,g.world._pick_distance_sq)
					if candidate>=0 and candidate<5 and s.workers[candidate].cell==s.base:
						input_click(at);g._process(0.);if g._selected_miner==candidate:return candidate
	return -1
