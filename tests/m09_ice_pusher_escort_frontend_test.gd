extends "res://tests/selected_driller_hold_frontend_test.gd"
# Actual M09 paid/no-cost tool retrieval according to existing rules, real
# guard, real ice actor, actual mined and physically carried crystal.
const GATE:=Vector2i(8,13)
const SOURCE:=Vector2i(11,13)
const STAGE:=Vector2i(7,12)
const POST:=Vector2i(11,12)
const ESCAPE:=Vector2i(12,12)
var hits:Array=[]
var scares:Array=[]
var crunches:Array=[]
var receipts:Array=[]
func no_auto():
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.auto_collect)
func listen():
	g.sim.defense_pusher_contact.connect(func(i,m,d):hits.append([g.sim.elapsed_ticks,i,m,d,g.sim.monsters[m].pos,g.sim.monsters[m].cell,g.sim.monsters[m].next]))
	g.sim.ice_frightened.connect(func(i):scares.append([g.sim.elapsed_ticks,i]))
	g.sim.creature_audio_event.connect(func(c,p):if c=="monster_crunch":crunches.append([g.sim.elapsed_ticks,p]))
	g.sim.depot_crystal_delivered.connect(func(p):receipts.append([g.sim.elapsed_ticks,p]))
func choose(i:int):
	await hold_click(i);assert(g._selected_miner==i)
func route_to(i:int,p:Vector2i):
	await choose(i);await click_right(p)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==p)
func shift_pick(i:int,p:Vector2i):
	await choose(i)
	var at:=aim(p);assert(at.is_finite())
	var matched:=[false];var watch:=func(c):matched[0]=c==p
	g.world.pile_command.connect(watch)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	g.world.pile_command.disconnect(watch)
	g._process(0.);await process_frame
	assert(matched[0] and g.sim.workers[i].state=="collecting" and g.sim.workers[i].pile_cell==p and g.sim.workers[i].pile_kind=="crystal")
func alert(v:bool):
	assert(g.sim.defense_alert_active!=v)
	var button:Button=g.hud._defense_button
	assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.defense_alert_active==v)
func wait_contact(label:String):
	var s=g.sim;var first:=hits.size()
	for f in 600:
		var old_pos:Vector2=s.monsters[0].pos
		var old_cell:Vector2i=s.monsters[0].cell
		var old_next:Vector2i=s.monsters[0].next
		steps(1)
		if hits.size()>first:
			assert(hits.size()==first+1 and s.monsters[0].cell==old_cell and s.monsters[0].next==old_next and old_next!=Vector2i(-1,-1))
			var new_pos:Vector2=s.monsters[0].pos
			assert(is_equal_approx(old_pos.distance_to(new_pos),.5) and new_pos.distance_to(Vector2(old_cell))<old_pos.distance_to(Vector2(old_cell)))
			print("ACTUAL ICE SHOVE ",label," prior=",old_pos," after=",new_pos," edge=",old_cell,"→",old_next," tick=",s.elapsed_ticks)
			return
	assert(false,label)
func status(label:String):
	print("STATUS ",label," tick ",g.sim.elapsed_ticks," crew ",g.sim.workers.map(func(w):return [w.cell,w.pos,w.target,w.state,w.cargo,w.stun,w.tools])," monster ",g.sim.monsters[0]," piles ",g.sim.piles)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_row(8,true);g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m09" and s.ice_field_pusher() and s.pusher_available() and not s.freezer_available() and not s.defense_alert_active and s.crystals==2 and s.delivered_crystals==0 and s.active_worker_count()==3)
		await no_auto();listen()
		await choose(0);var tool:Button=g.hud._miner_buttons["pusher"][0]
		assert(tool.is_visible_in_tree() and not tool.disabled)
		input_click(tool.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(s.workers[0].state=="fetching_tool" and s.workers[0].get("tool_pending")=="pusher" and not s.workers[0].tools.has("pusher"))
		await click_map(GATE)
		clock_until("actual guard tool fetched from Tool Store",func():return s.workers[0].state=="idle" and s.workers[0].tools.has("pusher"),15.)
		assert(s.workers[0].tools==["drill","pusher"] and s.queued.has(GATE))
		await route_to(0,STAGE)
		clock_until("actual middle gate and guard staging reached",func():return s.cells[GATE] in ["floor","rubble"] and s.workers[0].state=="idle" and s.workers[0].cell==STAGE,40.)
		status("gate and guard west")
		await click_map(SOURCE)
		await route_to(0,POST)
		clock_until("actual source mined by non-guard",func():return s.cells[SOURCE] in ["floor","rubble"] and s.piles.get(SOURCE,{}).get("crystal",0)==1,45.)
		status("source mined")
		var carrier:int=s.workers.find_custom(func(w):return w.cell.distance_squared_to(SOURCE)<=1 and w.state=="idle" and not w.tools.has("pusher"))
		assert(carrier>=1)
		await shift_pick(carrier,SOURCE)
		clock_until("actual guarded carrier holds real crystal while guard reaches post",func():return s.workers[carrier].state=="hauling" and s.workers[carrier].cargo=="crystal" and s.workers[0].cell==POST and s.workers[0].state=="idle",20.)
		status("common precontact")
		assert(s.workers[0].tools.has("pusher") and s.workers[0].stun<=0. and not s.defense_alert_active and hits.is_empty() and scares.is_empty() and crunches.is_empty() and s.crystals==2 and s.delivered_crystals==0 and not s.finished and not s.recovered_vehicle)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m09" and slot.state.workers==s.workers and slot.state.monsters==s.monsters and slot.state.resource_priority.ice_field_pusher and not slot.state.defense_alert_active)
		print("M09_ICE_PUSHER_ESCORT_COMMON_F5_OK guard0 at ",POST," carrier=",carrier," tick=",s.elapsed_ticks," monster=",s.monsters[0]);quit();return
	var original:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;listen()
	assert(g.current_id=="m09" and s.ice_field_pusher() and s.workers==original.state.workers and s.monsters==original.state.monsters and s.elapsed_ticks==original.state.elapsed_ticks and s.piles==original.state.piles and s.oxygen_remaining==original.state.oxygen_remaining)
	assert(s.workers[0].tools.has("pusher") and not s.defense_alert_active)
	if "positive" in a:
		var carrier:int=s.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal")
		assert(carrier>=1 and s.workers[0].cell==POST and s.workers[0].state=="idle")
		var bank:int=s.crystals;var delivered:int=s.delivered_crystals
		await alert(true)
		wait_contact("first real ice pusher impact with carried crystal protected")
		status("hit")
		assert(hits.size()==1 and hits[0][1]==0 and hits[0][2]==0 and is_equal_approx(hits[0][3],.5) and s.monsters[0].has("pusher_recovery") and s.monsters[0].has("defense_cooldown") and not s.monsters[0].has("defense_frozen") and not s.monsters[0].repelled and s.monsters_repelled==0)
		assert(s.workers[carrier].cargo=="crystal" and scares.is_empty() and s.crystals==bank and s.delivered_crystals==delivered and not s.finished and not s.recovered_vehicle)
		var held:Dictionary=s.monsters[0].duplicate(true);var tick:int=s.elapsed_ticks
		key(KEY_SPACE);steps(60);assert(s.monsters[0]==held and s.elapsed_ticks==tick);key(KEY_SPACE)
		await alert(false);assert(s.monsters[0]==held and s.workers[0].tools.has("pusher"))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters[0]==held and slot.state.workers[carrier].cargo=="crystal" and not slot.state.defense_alert_active)
		print("M09_ICE_PUSHER_HIT_F5_OK hits=",hits," held=",held," carrier=",carrier," no delivery/victory");quit();return
	if "recover" in a:
		assert(s.monsters[0].has("pusher_recovery") and s.monsters[0].has("defense_cooldown"))
		var carrier:int=s.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal")
		assert(carrier>=1)
		var bank:int=s.crystals;var delivered:int=s.delivered_crystals
		clock_until("actual saved shove wears off without replay",func():return not s.monsters[0].has("pusher_recovery"),5.)
		assert(hits.is_empty() and s.workers[carrier].cargo=="crystal" and s.crystals==bank and s.delivered_crystals==delivered)
		if "recoil_only" in a:
			assert(s.monsters[0].has("defense_cooldown") and not s.monsters[0].has("pusher_recovery"))
			key(KEY_F5);var slot:=Save.read_slot()
			assert(slot.state.monsters[0]==s.monsters[0] and slot.state.workers[carrier].cargo=="crystal")
			print("M09_ICE_PUSHER_COOLDOWN_ONLY_F5_OK tick=",s.elapsed_ticks," monster=",s.monsters[0]);quit();return
		# The original three-layer western rubble remains untouched. Follow
		# the actual carrier's slow route with a second deliberate guard post.
		# Wait for the creature's natural retreat, then for the worker's
		# ordinary scare recovery. No edge or actor is teleported.
		clock_until("ice actor naturally retreats after reaching empty guard",func():return s.monsters[0].state=="retreating" and s.workers[0].stun>0.,12.)
		clock_until("actual guard recovered and loaded carrier passed forward post",func():return s.workers[0].stun<=0. and s.workers[carrier].cell.x<=8,15.)
		assert(s.workers[carrier].cargo=="crystal" and scares.is_empty())
		await route_to(0,Vector2i(9,13))
		clock_until("same guard physically redeployed to west escape route",func():return s.workers[0].state=="idle" and s.workers[0].cell==Vector2i(9,13),15.)
		status("second post")
		await alert(true)
		wait_contact("second actual pusher against new approach")
		assert(hits.size()==1 and hits[0][1]==0 and hits[0][2]==0 and is_equal_approx(hits[0][3],.5) and s.workers[carrier].cargo=="crystal" and scares.is_empty())
		status("second shot")
		clock_until("actual escorted crystal reaches Tool Store",func():return s.delivered_crystals==delivered+1,60.)
		assert(s.crystals==bank+1 and receipts.size()==1 and scares.is_empty() and crunches.is_empty() and s.monsters_repelled==0 and not s.finished and not s.recovered_vehicle)
		print("M09_ICE_PUSHER_ESCORT_DELIVERED_OK physical one receipt, no replay, tick=",s.elapsed_ticks)
		if "win" in a:
			await click_map(Vector2i(17,14))
			clock_until("normal uncovered physical Tunnel Transport arrival",func():return s.finished,70.)
			assert(not s.failed and s.recovered_vehicle and s.workers.any(func(w):return w.cell==s.recover_cell))
			print("M09_ICE_PUSHER_TRANSPORT_WIN_OK original arrival trigger, air=",s.oxygen_remaining)
		quit();return
	assert("negative" in a)
	var carrier:int=s.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal")
	assert(carrier>=1)
	# Withdraw the equipped guard with a real order and keep the alert off.
	# An empty worker on the enemy's exact route can itself cause a retreat,
	# so the no-defense control must actually clear that path.
	await route_to(0,ESCAPE)
	var bank:int=s.crystals;var delivered:int=s.delivered_crystals
	clock_until("unprotected carrier actually drops crystal in ice panic",func():return scares.any(func(k):return k[1]==carrier),30.)
	assert(hits.is_empty() and s.workers[carrier].cargo.is_empty() and s.monsters[0].has("ice_loose_target") and s.crystals==bank and s.delivered_crystals==delivered)
	clock_until("same actual dropped crystal consumed",func():return not crunches.is_empty(),12.)
	assert(crunches.size()==1 and s.crystals==bank and s.delivered_crystals==delivered and not s.finished and s.monsters_repelled==0)
	print("M09_ICE_PUSHER_UNPROTECTED_LOSS_OK no alert/hit, real panic and single bite, bank unchanged");quit()
