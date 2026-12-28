extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
# Real pointer/keyboard orders; cold branches start from one native F5.
const GAP09:=Vector2i(4,13)
const POWER09:=Vector2i(4,12)
const FENCE09:=Vector2i(4,14)
func site09(p:Vector2i,k:Key):
	key(k)
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);await process_frame;return
	assert(false,str([p,g.mode]))
func save09():
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m09" and slot.state.elapsed_ticks==g.sim.elapsed_ticks and slot.state.workers==g.sim.workers and slot.state.monsters==g.sim.monsters)
	return slot
var zaps:Array=[]
var bites:Array=[]
func heard(c:String,p:Vector2i):
	if c=="fence_shock":zaps.append([g.sim.elapsed_ticks,p])
	elif c=="monster_crunch":bites.append([g.sim.elapsed_ticks,p])
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(8,true)
	else:
		var old:=Save.read_slot()
		input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
		assert(g.sim.workers==old.state.workers and g.sim.monsters==old.state.monsters and g.sim.elapsed_ticks==old.state.elapsed_ticks)
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m09" and s.oxygen_capacity==100. and not s.defense_alert_active and not s.recovered_vehicle)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Подход к складу")==("legacy" not in a));key(KEY_F4)
	if "fresh" in a:
		var walker:int=s.workers.find_custom(func(w):return w.cell==GAP09)
		await route_to(walker,Vector2i(2,15));clock_until("worker leaves main entrance",func():return s.workers[walker].state=="idle",15.)
		await site09(GAP09,KEY_2);assert(s.roads.has(GAP09))
		await site09(FENCE09,KEY_F);assert(not s.construction_sites.has(FENCE09) and not s.structures.has(FENCE09) and s.ore==4)
		await site09(POWER09,KEY_3);assert(s.construction_sites.has(POWER09))
		clock_until("generator physically built",func():return s.structures.get(POWER09,{}).get("powered",false),40.)
		assert(s.ore==2 and s.crystals==1)
		await site09(FENCE09,KEY_F);assert(s.construction_sites[FENCE09].portable_fence and s.ore==0 and not s.structures.has(FENCE09))
		clock_until("worker physically fetched section",func():return s.workers.any(func(w):return w.cargo=="fence_kit"),15.)
		assert(s.fence_gap_endpoints(GAP09,Vector2i.DOWN).is_empty() and not s.structures.has(FENCE09))
		var slot:Dictionary=save09()
		for flag in ["fence_spans","field_fence_kit","ice_field_pusher"]:
			var malformed:=slot.duplicate(true);malformed.state.resource_priority.erase(flag);assert(Save._prepare(malformed).is_empty(),flag)
		print("M09_FENCE_KIT_F5 t=",s.elapsed_ticks," bank=",s.ore," porter=",s.workers.find_custom(func(w):return w.cargo=="fence_kit"));quit();return
	if "kit" in a or "cancel" in a:
		assert(s.ore==0 and not s.structures.has(FENCE09) and s.construction_sites[FENCE09].portable_fence and s.workers.any(func(w):return w.cargo=="fence_kit"))
		if "cancel" in a:
			await site09(FENCE09,KEY_F);steps(150)
			assert(s.ore==2 and s.crystals==1 and not s.construction_sites.has(FENCE09) and not s.structures.has(FENCE09) and g.world._fence_spans.is_empty() and not s.workers.any(func(w):return w.cargo=="fence_kit"))
			print("M09_CANCEL_TRANSIT_NO_FIELD_OK t=",s.elapsed_ticks);quit();return
		clock_until("fence commissioned",func():return s.structures.get(FENCE09,{}).get("powered",false),30.)
		assert(s.fence_gap_endpoints(GAP09,Vector2i.DOWN)==[FENCE09,POWER09] and not s.structures.has(GAP09))
		# Move the installer off the fence; avoid catching a worker earlier than the field.
		var porter:int=s.workers.find_custom(func(w):return w.cell==FENCE09)
		if porter>=0:
			await route_to(porter,Vector2i(2,11));clock_until("installer clear",func():return s.workers[porter].state=="idle",14.)
		await site09(GATE,KEY_1);assert(s.queued.has(GATE))
		clock_until("gate physically drilled",func():return s.cells[GATE] in ["floor","rubble"],50.)
		var digger:int=s.workers.find_custom(func(w):return w.pos.distance_to(Vector2(GATE))<2)
		assert(digger>=0);await route_to(digger,Vector2i(2,15))
		clock_until("ice outside field",func():return s.monsters[0].cell==Vector2i(5,13),38.)
		assert(not s.monsters[0].repelled and s.monsters_repelled==0 and s.crystals==1 and not s.finished and not s.revealed.has(s.recover_cell))
		save09();print("M09_ICE_FIELD_COLD_APPROACH_OK t=",s.elapsed_ticks);quit();return
	s.creature_audio_event.connect(heard)
	if "return" in a:
		assert(s.monsters[0].repelled and s.monsters[0].state=="retreating" and s.monsters_repelled==0)
		clock_until("ice reaches den before credit",func():return s.monsters_repelled==1,45.)
		assert(s.monsters[0].state=="gone" and s.monsters[0].cell==s.monsters[0].den and not s.finished and not s.recovered_vehicle and bites.is_empty() and zaps.is_empty() and s.crystals==1)
		await site09(Vector2i(17,14),KEY_1);clock_until("separate recovery, a miner physically reaches Tunnel Transport",func():return s.finished,110.)
		assert(s.workers.any(func(w):return w.cell==s.recover_cell) and s.recovered_vehicle and not s.failed and s.monsters_repelled==1)
		print("M09_FIELD_TRANSPORT_WIN_OK air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	assert(s.monsters[0].cell==Vector2i(5,13) and s.crystals==1 and s.monsters_repelled==0 and s.structures[FENCE09].powered)
	if "dark" in a:
		await site09(FENCE09,KEY_1);var b:Button=g.hud._power_action
		assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());g._process(0.)
		assert(not s.structures[FENCE09].powered and s.structures[POWER09].powered)
	if "dark" in a or "legacy" in a:
		assert(s.fence_gap_endpoints(GAP09,Vector2i.DOWN).is_empty())
		clock_until("unprotected store loses its crystal",func():return s.crystals==0,15.)
		assert(zaps.is_empty() and bites.size()==1 and bites[0][1]==s.base and not s.monsters[0].repelled and s.monsters_repelled==0 and s.monsters[0].cell==s.base and not s.finished)
		print("M09_ICE_UNPROTECTED_STORE_OK ",a," bite=",bites);quit();return
	assert(s.fence_gap_endpoints(GAP09,Vector2i.DOWN)==[FENCE09,POWER09] and g.world._fence_spans.size()==1)
	key(KEY_SPACE);var paused:int=s.elapsed_ticks;g._process(.5);assert(s.elapsed_ticks==paused);key(KEY_SPACE)
	clock_until("ice strikes open field gap",func():return not zaps.is_empty(),15.)
	assert(zaps.size()==1 and zaps[0][1]==GAP09 and bites.is_empty() and s.monsters[0].cell==GAP09 and s.monsters[0].repelled and s.monsters_repelled==0 and s.crystals==1 and not s.finished)
	save09();print("M09_ICE_MIDPOINT_REPELLED_OK real gap=",zaps," protected stock=",s.crystals);quit()
