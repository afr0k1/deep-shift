extends "res://tests/m24_digger_lava_front_frontend_test.gd"
# From one genuine four-crystal checkpoint compare the natural monster's
# approach, alarm off vs an actual equipped guard on the dry western side.
const POST:=Vector2i(23,16)
const CARRIER_POST:=Vector2i(25,17)
const EXTRA_POSTS:=[Vector2i(23,17),Vector2i(25,15),Vector2i(26,16)]
var shoves:Array=[]
var meals:Array=[]
var fronts:Array=[]
var picks:Array=[]
func listen():
	var s=g.sim
	s.defense_pusher_contact.connect(func(i,m,d):shoves.append([s.elapsed_ticks,i,m,d,s.monsters[m].pos]))
	s.erosion_front_breached.connect(func(cells):
		for c in cells:
			if c in [POCKET,SEAM,FACE]:fronts.append([s.elapsed_ticks,c]))
	s.resource_handled.connect(func(cue,c):
		if c==FACE and cue=="pickup_crystal":
			if s.workers.any(func(w):return w.state=="collecting" and w.cell==FACE and w.cargo=="crystal"):picks.append(s.elapsed_ticks)
			elif s.monsters.any(func(m):return m.kind=="lava" and m.cell==FACE and m.has("lava_meal_remaining")):meals.append(s.elapsed_ticks))
func pending_move(i:int,c:Vector2i):
	pick_actor(i)
	var pt:=screen_cell(c)
	for look in 94:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		var proj:Vector2=g.world.cam.unproject_position(Vector3(c.x,.05,c.y))-Vector2(root.size)*.5
		if absf(proj.x)>225:key(KEY_RIGHT if proj.x>0 else KEY_LEFT)
		elif absf(proj.y)>125:key(KEY_DOWN if proj.y>0 else KEY_UP)
		else:key(KEY_Q)
		g.world.render(g.sim,0.);pt=screen_cell(c)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	right_click(pt)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c,str([i,c,g.sim.message]))
func guard_index()->int:
	var i:int=g.sim.workers.find_custom(func(w):return w.vehicle=="" and w.tools.has("pusher"))
	assert(i>=0);return i
func courier_index()->int:
	var i:int=g.sim.workers.find_custom(func(w):return w.vehicle=="" and not w.tools.has("pusher") and w.cell==CARRIER_POST)
	assert(i>=0);return i
func equip_guard(actor:int)->int:
	var s=g.sim
	var i:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle" and w.cargo=="")
	assert(i>=0 and i!=actor)
	pick_actor(i);g._process(0.);await process_frame
	var b:Button=g.hud._miner_buttons["pusher"][0]
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(s.workers[i].state=="fetching_tool" and s.workers[i].get("tool_pending")=="pusher" and not s.workers[i].tools.has("pusher"))
	clock_until("guard fetches actual Pusher from Tool Store",func():return s.workers[i].tools.has("pusher"),10.)
	assert(s.workers[i].state=="idle" and s.workers[i].vehicle=="")
	print("M24_68_GUARD_EQUIPPED index=",i," tools=",s.workers[i].tools," depot=",s.workers[i].cell)
	return i
func route_three(actor:int,guard:int,team:=false)->int:
	var s=g.sim
	for p in [NORTH_GATE,EAST_GATE]:
		assert(s.revealed.has(p) and s.cells[p]=="wall")
		tile(p,KEY_1)
		clock_until("old dry gate "+str(p),func():return s.cells[p] in ["floor","rubble"],45.)
	assert(s.revealed.has(FACE) and s.cells[FACE]=="floor" and s.cells[POST]=="floor" and s.cells[CARRIER_POST]=="floor")
	var courier:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle" and w.cargo=="" and not w.tools.has("pusher"))
	assert(courier>=0 and courier!=guard and courier!=actor)
	pending_move(actor,FACE);pending_move(guard,POST);pending_move(courier,CARRIER_POST)
	var extra:Array=[]
	if team:
		for c in EXTRA_POSTS:
			assert(s.cells[c]=="floor" and s.revealed.has(c))
			var j:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle" and w.cargo=="" and not w.tools.has("pusher") and not extra.has(s.workers.find(w)))
			assert(j>=0 and j!=courier and j!=guard)
			extra.append(j);pending_move(j,c)
	clock_until("actual parallel eastward routes, all dry",func():return s.workers[actor].state=="idle" and s.workers[actor].cell==FACE and s.workers[guard].state=="idle" and s.workers[guard].cell==POST and s.workers[courier].state=="idle" and s.workers[courier].cell==CARRIER_POST and extra.all(func(j):return s.workers[j].state=="idle" and s.workers[j].cell in EXTRA_POSTS),65.)
	print("M24_68_EAST_ROUTE t=",s.elapsed_ticks," actor=",actor," guard=",guard," carrier=",courier," monster=",s.monsters.filter(func(m):return m.kind=="lava")[0])
	return courier
func pick_one(i:int):
	pick_actor(i);g._process(0.);await process_frame
	var at:=Vector2.INF
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(FACE,8.,angle);g.world.render(g.sim,0.)
		var p:=screen_cell(FACE)
		if p.is_finite() and not g.world._is_crew_pointer_blocked(p):at=p;break
	assert(at.is_finite())
	var seen:=[false];var on_click:=func(p):seen[0]=p==FACE
	g.world.pile_command.connect(on_click)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	g.world.pile_command.disconnect(on_click);g._process(0.);await process_frame
	assert(seen[0] and g.sim.workers[i].state=="collecting" and g.sim.workers[i].pile_cell==FACE)
func close_alarm(wanted:bool):
	var b:Button=g.hud._defense_button
	assert(b.is_visible_in_tree() and not b.disabled)
	if g.sim.defense_alert_active!=wanted:
		input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.defense_alert_active==wanted)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	var team:bool=Array(a).any(func(v):return v.begins_with("team-"))
	if "fresh" in a or "team-fresh" in a:
		assert(Campaign.entry("m24",g.completed).unlocked);await launch_row(23,true);g.set_process(false);g._process(0.)
		var s=g.sim
		assert(g.current_id=="m24" and s.lava_field_pusher() and s.pusher_available() and not s.freezer_available())
		var actor:int=await paid_setup();var guard:int=await equip_guard(actor);var courier:int=await route_three(actor,guard,team)
		listen();pre_breach(s);begin(actor)
		clock_until("physical three batches before final exposure",func():return s.staged_seam_remaining(SEAM)==1,36.)
		assert(leftovers()==3 and meals.is_empty() and shoves.is_empty())
		tile(SEAM,KEY_1);assert(s.workers[actor].state=="idle" and not s.queued.has(SEAM))
		pre_breach(s);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.staged_seams[SEAM]==1 and slot.state.piles[FACE].crystal==3 and slot.state.workers[guard].cell==POST and slot.state.workers[courier].cell==CARRIER_POST)
		print("M24_68_THREE_F5_OK t=",s.elapsed_ticks," three chips intact, guard and collector ready")
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m24")
	if "old" in a:
		assert(not s.lava_field_pusher() and not s.pusher_available() and s.defense_alert_enabled)
		var i:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle")
		pick_actor(i);g._process(0.);await process_frame
		assert(not g.hud._miner_buttons["pusher"][0].is_visible_in_tree())
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("lava_field_pusher"))
		print("M24_68_OLD_NO_PUSHER_OK");quit();return
	var actor:=actual_actor();var guard:=guard_index();var courier:=courier_index();listen()
	var contact_resume:bool="team-recovery" in a
	assert(s.lava_field_pusher() and s.workers[guard].cell==POST and s.defense_alert_active==contact_resume)
	if "breach" in a or "team-breach" in a:
		pre_breach(s);assert(leftovers()==3)
		# Watch the actual, visible creature make its way into the eastern
		# gallery while the last cap is still solid; no timer or spawn edits.
		var approaching:Dictionary=s.monsters.filter(func(m):return m.kind=="lava")[0]
		clock_until("visible lava creature reaches eastern corridor",func():return approaching.cell==Vector2i(23,5) and s.revealed.has(approaching.cell),35.)
		assert(leftovers()==3 and meals.is_empty() and shoves.is_empty())
		pre_breach(s);begin(actor)
		clock_until("fourth cut releases real loot and opens hot pocket",func():return s.staged_seam_remaining(SEAM)==0,16.)
		assert(leftovers()==4 and meals.is_empty() and s.revealed.has(POCKET))
		# Rig on a dry neighbouring cell, not a fictional teleport.
		direct(actor,SAFE)
		assert(leftovers()==4 and fronts.is_empty())
		if team:
			var extra:Array=[]
			for c in EXTRA_POSTS:
				var j:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle" and w.cell==c and not w.tools.has("pusher"))
				assert(j>=0 and j!=courier and j!=guard and not extra.has(j))
				extra.append(j);await pick_one(j)
			clock_until("three real independent couriers lift the previous chips",func():return extra.all(func(j):return s.workers[j].cargo=="crystal"),8.)
			assert(leftovers()==1 and picks.size()==3 and meals.is_empty() and s.workers[courier].state=="idle")
			print("M24_68_THREE_LOADS_OK t=",s.elapsed_ticks," carrier indices=",extra," fourth piece remains")
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.piles[FACE].crystal==(1 if team else 4) and slot.state.workers[guard].cell==POST and slot.state.workers[actor].cell==SAFE)
		print("M24_68_SHARED_F5_OK t=",s.elapsed_ticks," remaining=",leftovers()," monster=",s.monsters.filter(func(m):return m.kind=="lava")[0])
		quit();return
	assert("guarded" in a or "unguarded" in a or "team-guarded" in a or "team-unguarded" in a or "team-contact" in a or contact_resume)
	var guarded:bool="guarded" in a or "team-guarded" in a or "team-contact" in a or contact_resume
	assert(leftovers()==(1 if team else 4) and s.staged_seam_remaining(SEAM)==0)
	await close_alarm(guarded)
	var mon:Dictionary=s.monsters.filter(func(m):return m.kind=="lava")[0]
	var before:int=s.delivered_crystals;var bank:int=s.crystals
	# Both branches wait for the same observable approach to the post.
	if contact_resume:
		var old:=Save.read_slot()
		assert(s.cells[POCKET]=="lava" and s.cells[SEAM]=="rubble" and s.cells[FACE]=="floor" and mon.has("pusher_recovery") and mon.has("defense_cooldown"))
		assert(mon==old.state.monsters[0] and s.elapsed_ticks==old.state.elapsed_ticks and shoves.is_empty())
		for j in 8:g._process(0.)
		assert(mon==old.state.monsters[0] and shoves.is_empty() and meals.is_empty())
		print("M24_68_CONTACT_COLD_EXACT t=",s.elapsed_ticks," recovery=",mon.pusher_recovery)
	else:clock_until("last dry approach to crystal face",func():return not shoves.is_empty() or (mon.cell==SAFE and mon.next==FACE and mon.pos.x<=24.44) or not meals.is_empty(),15.)
	print("M24_68_APPROACH t=",s.elapsed_ticks," mon=",mon," shoves=",shoves," meals=",meals," leftovers=",leftovers())
	if guarded and not contact_resume:
		assert(shoves.size()==1 and shoves[0][1]==guard and is_equal_approx(shoves[0][3],.5) and meals.is_empty() and leftovers()==(1 if team else 4) and mon.has("pusher_recovery"))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters.any(func(m):return m.has("pusher_recovery")))
		if "team-contact" in a:print("M24_68_CONTACT_F5_OK t=",s.elapsed_ticks);quit();return
	else:assert(shoves.is_empty())
	await pick_one(courier)
	if team:
		clock_until("actual fourth piece won or lost at contested pickup",func():return s.workers[courier].cargo=="crystal" or (not meals.is_empty() and s.workers[courier].state=="idle"),8.)
		assert(leftovers()==0 and (s.workers[courier].cargo=="crystal" if guarded else s.workers[courier].cargo=="") and (meals.is_empty() if guarded else meals.size()==1) and picks.size()==(1 if guarded else 0))
		print("M24_68_CONTESTED_FOURTH t=",s.elapsed_ticks," guarded=",guarded," held=",s.workers[courier].cargo," meals=",meals," picks=",picks)
		clock_until("actual unchanged third lava front arrives",func():return s.cells[FACE]=="lava",20.)
		if contact_resume:assert(fronts.size()==2 and fronts[0][1]==SEAM and fronts[1][1]==FACE and fronts[1][0]-fronts[0][0]==150 and shoves.is_empty())
		else:assert(fronts.size()==3 and fronts[1][0]-fronts[0][0]==150 and fronts[2][0]-fronts[1][0]==150)
		var total:=4 if guarded else 3
		clock_until("all surviving real pieces arrive",func():return s.delivered_crystals==before+total,60.)
		assert(s.delivered_crystals==before+total and s.crystals==bank+total and not s.failed and s.active_worker_count()==s.workers.size() and (meals.is_empty() if guarded else meals.size()==1))
		key(KEY_F5);assert(Save.read_slot().state.cells[FACE]=="lava")
		print("M24_68_DECISIVE_PAIR_OK guarded=",guarded," receipts=",total," bank delta=",s.crystals-bank," meals=",meals," fronts=",fronts," all crew alive")
		quit();return
	clock_until("actual carrier physically picks up one piece",func():return s.workers[courier].cargo=="crystal",8.)
	assert(picks.size()==1 and (meals.is_empty() if guarded else meals.size()==1))
	print("M24_68_PHYSICAL_PICK t=",s.elapsed_ticks," guarded=",guarded," remaining=",leftovers()," meals=",meals," pushes=",shoves)
	clock_until("last working floor really floods",func():return s.cells[FACE]=="lava",20.)
	assert(fronts.size()==3 and fronts[1][0]-fronts[0][0]==150 and fronts[2][0]-fronts[1][0]==150 and not s.piles.has(FACE))
	assert(s.workers[courier].cargo=="crystal" and s.workers[courier].cell!=FACE)
	clock_until("one actual carried crystal reaches bank",func():return s.delivered_crystals==before+1,60.)
	assert(s.crystals==bank+1 and s.workers[courier].cargo=="" and not s.failed and s.active_worker_count()==s.workers.size())
	key(KEY_F5);assert(Save.read_slot().state.cells[FACE]=="lava")
	if not guarded:assert(meals.size()>=1 and shoves.is_empty())
	print("M24_68_PAIRED_ROUTE_OK guarded=",guarded," actual meals=",meals," pushes=",shoves," pickup=",picks," fronts=",fronts," one receipt")
	quit()
