extends "res://tests/selected_driller_hold_frontend_test.gd"
# Real western M24 seam and pre-existing lava/ceiling/bat threats, without
# touching the optional eastern lava pocket. The old damage-triggered alarm
# arms only an actually equipped worker; no cross-liquid or bat contact.
const SOURCE:=Vector2i(5,11)
const PLANT:=Vector2i(3,7)
const AIR:=Vector2i(2,7)
const POST:=Vector2i(4,10)
const LAVA_POST:=Vector2i(5,8)
const CAP:=Vector2i(24,15)
const GUARD:=7
const CARRIER:=8
var hits:Array=[]
var alarms:Array=[]
var bites:Array=[]
var receipts:Array=[]
func no_auto():
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.auto_collect)
func listen():
	g.sim.defense_pusher_contact.connect(func(i,m,d):hits.append([g.sim.elapsed_ticks,i,m,d,g.sim.monsters[m].kind,g.sim.monsters[m].pos]))
	g.sim.defense_alarm_changed.connect(func(on):alarms.append([g.sim.elapsed_ticks,on,int(g.sim.structures.get(PLANT,{}).get("integrity",100))]))
	g.sim.creature_audio_event.connect(func(c,p):if c=="monster_crunch":bites.append([g.sim.elapsed_ticks,p]))
	g.sim.depot_crystal_delivered.connect(func(p):receipts.append([g.sim.elapsed_ticks,p]))
func alert(v:bool):
	assert(g.sim.defense_alert_active!=v)
	var b:Button=g.hud._defense_button;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.defense_alert_active==v)
func use_mode(tile:Vector2i,k:Key):
	key(k);await click_map(tile)
func select_guard():
	await hold_click(GUARD);assert(g._selected_miner==GUARD)
func move_to(i:int,p:Vector2i):
	await hold_click(i);assert(g._selected_miner==i)
	await click_right(p);assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==p)
	clock_until("real selected worker "+str(i)+" dry post "+str(p),func():return g.sim.workers[i].cell==p and g.sim.workers[i].state=="idle",25.)
func shift_pick(i:int,p:Vector2i):
	await hold_click(i);assert(g._selected_miner==i)
	var at:=aim(p);assert(at.is_finite())
	var matched:=[false];var watch:=func(c):matched[0]=c==p
	g.world.pile_command.connect(watch)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
	g.world.pile_command.disconnect(watch)
	g._process(0.);await process_frame
	assert(matched[0] and g.sim.workers[i].state=="collecting" and g.sim.workers[i].pile_cell==p and g.sim.workers[i].pile_kind=="crystal")
func protected_west():
	var s=g.sim
	assert(g.current_id=="m24")
	assert(s.goal==45 and s.staged_seam_remaining(CAP)==4 and not s.revealed.has(CAP) and not s.revealed.has(Vector2i(24,14)) and not s.finished and not s.failed and s.oxygen_remaining>0.)
	assert(s.cells[Vector2i(8,13)]=="lava" and s.cells[Vector2i(11,15)]=="lava" and s.cells[Vector2i(11,14)]=="crystal" and s.monsters.any(func(m):return m.kind=="bat" and m.state!="warning"))
func genuine_start(armed:bool,post:Vector2i,fetch_only:=false):
	var s=g.sim
	assert(g.current_id=="m24" and s.lava_field_pusher() and s.pusher_available() and not s.freezer_available() and not s.defense_alert_active and s.resource_priority.get("field_alarm_only",false) and s.active_worker_count()==9)
	await no_auto();listen()
	await use_mode(PLANT,KEY_3);assert(s.structures[PLANT].powered)
	await use_mode(AIR,KEY_5);assert(s.structures[AIR].powered)
	if armed:
		await select_guard();var tool:Button=g.hud._miner_buttons["pusher"][0]
		assert(tool.is_visible_in_tree() and not tool.disabled)
		input_click(tool.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(s.workers[GUARD].state=="fetching_tool" and s.workers[GUARD].get("tool_pending")=="pusher" and not s.workers[GUARD].tools.has("pusher"))
		if fetch_only:
			steps(4)
			assert(s.workers[GUARD].state=="fetching_tool" and s.workers[GUARD].get("tool_pending")=="pusher" and not s.workers[GUARD].tools.has("pusher"))
			key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[GUARD]==s.workers[GUARD])
			print("M24_LAVA_PUSHER_TOOL_TRANSIT_F5_OK tick=",s.elapsed_ticks," real approaching Tool Store, no tool on belt yet");quit();return
	await use_mode(SOURCE,KEY_1)
	clock_until("genuine ordinary western crystal mined",func():return s.cells[SOURCE] in ["floor","rubble"] and s.piles.get(SOURCE,{}).get("crystal",0)==1,20.)
	assert(s.workers[CARRIER].cell==Vector2i(5,10) and s.workers[CARRIER].state=="idle" and s.crystals==3 and s.delivered_crystals==0)
	if armed:
		clock_until("same selected guard retrieves pusher at actual Tool Store",func():return s.workers[GUARD].state=="idle" and s.workers[GUARD].tools.has("pusher"),15.)
		assert(s.workers[GUARD].tools==["drill","pusher"]);await move_to(GUARD,post)
	assert(not s.defense_alert_active and hits.is_empty())
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a or "unarmed" in a or "molten" in a or "bat" in a or "fetch" in a:
		await launch_row(23,true);g.set_process(false);g._process(0.)
		var s=g.sim
		await genuine_start(not ("unarmed" in a),Vector2i(12,10) if "bat" in a else LAVA_POST if "molten" in a else POST,"fetch" in a)
		if "fetch" in a:return
		if "bat" in a:
			await alert(true)
			var bat_id:int=s.monsters.find_custom(func(m):return m.kind=="bat" and m.den==Vector2i(10,10))
			assert(bat_id>=0)
			var bat:Dictionary=s.monsters[bat_id]
			clock_until("real visible bat approaches aligned dry guard",func():return bat.cell==Vector2i(10,10) and bat.next==Vector2i(11,10) and bat.pos.x>=10.5,45.)
			assert(s.revealed.has(bat.cell) and s.revealed.has(bat.next) and s.workers[GUARD].cell==Vector2i(12,10) and s.workers[GUARD].stun<=0. and s.defense_alert_active and hits.is_empty())
			clock_until("bat completes physical dry edge without Pusher reaction",func():return bat.cell==Vector2i(11,10),10.)
			assert(hits.is_empty() and not bat.has("pusher_recovery") and not bat.has("defense_cooldown") and s.monsters_repelled==0)
			print("M24_LAVA_PUSHER_BAT_EDGE_DENIED_OK actual visible aligned bat stays flying, no pusher, guard armed and alarm ON");quit();return
		if "molten" in a:
			await alert(true)
			clock_until("genuine lava monster crosses molten edge with equipped aligned guard",func():return s.monsters[0].cell==Vector2i(6,8) and s.monsters[0].next==Vector2i(5,8) and s.monsters[0].pos.x<6.45,40.)
			var mon:Dictionary=s.monsters[0]
			assert(s.cells[mon.cell]=="lava" and s.cells[mon.next]=="floor" and s.workers[GUARD].cell==LAVA_POST and s.defense_alert_active and hits.is_empty())
			# The ordinary real edge proceeds; no recoil may be assigned
			# while the creature is still on the liquid-to-dry segment.
			clock_until("lava creature reaches the dry rim without pusher through lava",func():return mon.cell==LAVA_POST and mon.next==Vector2i(-1,-1),8.)
			assert(hits.is_empty() and not mon.has("pusher_recovery") and s.piles[SOURCE].crystal==1)
			print("M24_LAVA_PUSHER_MOLTEN_EDGE_DENIED_OK actual lava→dry edge, active equipped aligned guard, no pusher");quit();return
		if "unarmed" in a:
			clock_until("real building damage sounds original alarm",func():return s.defense_alert_active,40.)
			assert(alarms.size()==1 and alarms[0][0]==690 and alarms[0][2]==65 and s.structures[PLANT].integrity==65 and hits.is_empty())
			clock_until("unarmed original lava monster consumes actual western loose crystal",func():return not bites.is_empty(),15.)
			assert(bites.size()==1 and not s.piles.has(SOURCE) and hits.is_empty() and s.crystals==3 and s.delivered_crystals==0 and s.monsters_repelled==0 and not s.finished)
			protected_west();print("M24_LAVA_PUSHER_UNARMED_OLD_RISK_OK actual alarm, no tool/hit, real meal once ",bites);quit();return
		clock_until("real lava crosses the old dry perimeter before automatic alarm",func():return s.elapsed_ticks>=688,45.)
		assert(s.monsters[0].kind=="lava" and s.monsters[0].cell==Vector2i(4,8) and s.monsters[0].next==Vector2i(4,9) and s.workers[GUARD].cell==POST and s.workers[GUARD].state=="idle" and not s.defense_alert_active and s.structures[PLANT].get("integrity",100)==100 and hits.is_empty() and alarms.is_empty() and s.piles[SOURCE].crystal==1)
		protected_west();key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m24" and slot.state.workers==s.workers and slot.state.monsters==s.monsters and slot.state.resource_priority.lava_field_pusher and not slot.state.defense_alert_active and slot.state.piles[SOURCE].crystal==1)
		print("M24_LAVA_PUSHER_PREALARM_F5_OK tick=",s.elapsed_ticks," actual guard=",GUARD," post=",POST," source=",SOURCE," lava=",s.monsters[0]);quit();return
	var original:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;listen();protected_west()
	assert(s.lava_field_pusher() and s.workers==original.state.workers and s.monsters==original.state.monsters and s.elapsed_ticks==original.state.elapsed_ticks and s.piles==original.state.piles and s.oxygen_remaining==original.state.oxygen_remaining)
	assert(s.workers[GUARD].tools.has("pusher") and s.piles[SOURCE].crystal==1 and s.delivered_crystals==0 and s.crystals==3)
	if "hit" in a:
		assert(not s.defense_alert_active and s.structures[PLANT].get("integrity",100)==100 and s.workers[GUARD].cell==POST)
		for f in 500:
			var old_pos:Vector2=s.monsters[0].pos;var old_cell:Vector2i=s.monsters[0].cell;var old_next:Vector2i=s.monsters[0].next
			steps(1)
			if not hits.is_empty():
				var new_pos:Vector2=s.monsters[0].pos
				assert(old_cell==s.monsters[0].cell and old_next==s.monsters[0].next and is_equal_approx(old_pos.distance_to(new_pos),.5) and new_pos.distance_to(Vector2(old_cell))<old_pos.distance_to(Vector2(old_cell)))
				assert(s.cells[old_cell] in ["floor","rubble","base"] and s.cells[old_next] in ["floor","rubble","base"])
				print("ACTUAL LAVA SHOVE prior=",old_pos," after=",new_pos," dry edge ",old_cell,"→",old_next," tick=",s.elapsed_ticks);break
		assert(hits.size()==1 and hits[0][1]==GUARD and hits[0][2]==0 and hits[0][4]=="lava" and is_equal_approx(hits[0][3],.5) and alarms.size()==1 and alarms[0][0]==690 and alarms[0][1] and alarms[0][2]==65 and s.defense_alert_active and s.structures[PLANT].integrity==65)
		assert(s.monsters[0].has("pusher_recovery") and s.monsters[0].has("defense_cooldown") and not s.monsters[0].has("defense_frozen") and not s.monsters[0].repelled and s.monsters_repelled==0 and bites.is_empty() and s.piles[SOURCE].crystal==1 and s.crystals==3 and s.delivered_crystals==0)
		assert(s.monsters.filter(func(m):return m.kind=="bat").all(func(m):return not m.has("pusher_recovery") and not m.has("defense_cooldown")))
		var held:Dictionary=s.monsters[0].duplicate(true);var tick:int=s.elapsed_ticks
		key(KEY_SPACE);steps(70);assert(s.elapsed_ticks==tick and s.monsters[0]==held);key(KEY_SPACE)
		await alert(false);assert(s.monsters[0]==held)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters[0]==held and slot.state.piles[SOURCE].crystal==1 and not slot.state.defense_alert_active)
		print("M24_LAVA_PUSHER_HIT_F5_OK auto damage event=",alarms[0]," contact=",hits[0]," physical loose crystal retained");quit();return
	assert("recover" in a and s.monsters[0].has("pusher_recovery") and not s.defense_alert_active)
	if "cooldown_only" in a:
		clock_until("real lava recoil expires without replay",func():return not s.monsters[0].has("pusher_recovery"),5.)
		assert(s.monsters[0].has("defense_cooldown") and hits.is_empty() and bites.is_empty() and s.piles[SOURCE].crystal==1)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters[0]==s.monsters[0] and slot.state.piles[SOURCE].crystal==1)
		print("M24_LAVA_PUSHER_COOLDOWN_ONLY_F5_OK tick=",s.elapsed_ticks," monster=",s.monsters[0]);quit();return
	await shift_pick(CARRIER,SOURCE)
	var bank:int=s.crystals;var delivered:int=s.delivered_crystals
	clock_until("saved impulse wears off without replay and cargo physically picked up",func():return not s.monsters[0].has("pusher_recovery") and s.workers[CARRIER].cargo=="crystal" and s.workers[CARRIER].state=="hauling",15.)
	assert(hits.is_empty() and bites.is_empty() and not s.piles.has(SOURCE) and s.crystals==bank and s.delivered_crystals==delivered and not s.monsters[0].repelled)
	clock_until("actual protected-west crystal reaches real Tool Store",func():return s.delivered_crystals==delivered+1,45.)
	assert(receipts.size()==1 and s.crystals==bank+1 and s.workers[CARRIER].cargo.is_empty() and not hits.any(func(k):return k[4]!="lava") and bites.is_empty() and s.monsters_repelled==0 and not s.finished)
	protected_west()
	print("M24_LAVA_PUSHER_PROTECTED_RECEIPT_OK actual western mineral delivered once, bank ",bank,"→",s.crystals,", tick=",s.elapsed_ticks," air=",s.oxygen_remaining);quit()
