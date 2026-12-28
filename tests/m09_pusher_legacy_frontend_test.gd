extends "res://tests/selected_driller_hold_frontend_test.gd"
# Before the optional field defence change: a real earned Frozen Frenzy
# level, ordinary native mouse orders, physical mineral carrier, no Pusher.
const GATE:=Vector2i(8,13)
const SOURCE:=Vector2i(11,13)
const TRANSPORT:=Vector2i(24,14)
var frightened:Array=[]
var shoves:Array=[]
func no_legacy_pusher(i:int):
	await hold_click(i)
	assert(g._selected_miner==i)
	assert(not g.sim.pusher_available() and not g.sim.defense_alert_enabled and not g.sim.defense_alert_active)
	assert(not g.hud._miner_buttons["pusher"][0].is_visible_in_tree() and not g.hud._defense_button.is_visible_in_tree())
	assert(not g.sim.workers[i].tools.has("pusher") and g.sim.workers[i].get("tool_pending","")!="pusher")
func physical_pick(i:int,p:Vector2i):
	await hold_click(i)
	var at:=aim(p);assert(at.is_finite())
	var seen:=[false];var watch:=func(c):seen[0]=c==p
	g.world.pile_command.connect(watch)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	g.world.pile_command.disconnect(watch)
	g._process(0.);await process_frame
	assert(seen[0] and g.sim.workers[i].state=="collecting" and g.sim.workers[i].pile_cell==p and g.sim.workers[i].pile_kind=="crystal")
func listen():
	g.sim.ice_frightened.connect(func(i):frightened.append([g.sim.elapsed_ticks,i]))
	g.sim.defense_pusher_contact.connect(func(i,m,d):shoves.append([g.sim.elapsed_ticks,i,m,d]))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		assert(Campaign.entry("m09",g.completed).unlocked and not g.completed.is_empty());await launch_row(8,true);g.set_process(false);g._process(0.)
		var s=g.sim;listen()
		assert(g.current_id=="m09" and s.recover_cell==TRANSPORT and s.classic_ice_drop() and s.classic_ice_meal() and not s.revealed.has(TRANSPORT) and s.oxygen_remaining==100.)
		await no_legacy_pusher(0)
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		assert(g.hud._auto_button.is_visible_in_tree() and s.auto_collect)
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.);assert(not s.auto_collect)
		key(KEY_1);await click_map(GATE)
		clock_until("real middle dry gate opens",func():return s.cells[GATE] in ["floor","rubble"] and s.revealed.has(SOURCE),45.)
		await click_map(SOURCE)
		clock_until("real crystal from the ordinary wall",func():return s.piles.get(SOURCE,{}).get("crystal",0)==1,45.)
		var i:int=s.workers.find_custom(func(w):return w.state=="idle" and w.cell.distance_squared_to(SOURCE)==1 and w.vehicle=="")
		assert(i>=0)
		await physical_pick(i,SOURCE)
		clock_until("physical carrier with exposed live ice monster",func():return s.workers[i].state=="hauling" and s.workers[i].cargo=="crystal" and s.monsters.any(func(m):return m.kind=="ice" and m.state=="roaming" and s.revealed.has(m.cell)),12.)
		var m:Dictionary=s.monsters[0];assert(not s.piles.has(SOURCE) and frightened.is_empty() and shoves.is_empty() and s.crystals==2 and s.delivered_crystals==0 and not s.finished and not s.failed and not s.revealed.has(TRANSPORT))
		await no_legacy_pusher(i)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m09" and slot.state.workers[i]==s.workers[i] and slot.state.monsters[0]==m and not slot.state.defense_alert_enabled)
		print("M09_PUSHER_LEGACY_CARRIER_F5_OK tick=",s.elapsed_ticks," carrier=",i," position=",s.workers[i].pos," path=",s.workers[i].path," visible ice=",m.pos," next=",m.next," no old tool/alert, no bank credit, unchanged goal");quit();return
	assert("cold" in a)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;listen();assert(g.current_id=="m09" and not s.pusher_available() and s.recover_cell==TRANSPORT and not s.revealed.has(TRANSPORT))
	var i:int=s.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal" and w.vehicle=="")
	assert(i>=0 and s.monsters.any(func(m):return m.kind=="ice" and m.state=="roaming" and s.revealed.has(m.cell)))
	var slot:=Save.read_slot();assert(slot.state.workers[i]==s.workers[i] and slot.state.monsters[0]==s.monsters[0] and slot.state.elapsed_ticks==s.elapsed_ticks)
	await no_legacy_pusher(i)
	clock_until("old actual ice contact makes carrier lose mineral",func():return not frightened.is_empty(),12.)
	assert(frightened.size()==1 and frightened[0][1]==i and shoves.is_empty() and s.workers[i].cargo=="" and s.monsters[0].has("ice_loose_target") and s.piles.get(s.monsters[0].ice_loose_target,{}).get("crystal",0)==1 and s.crystals==2 and s.delivered_crystals==0 and not s.finished)
	print("M09_PUSHER_LEGACY_COLD_PANIC_OK tick=",s.elapsed_ticks," actual carrier lost crystal, no tool/alert/push, no credit, unchanged recovery target");quit()
