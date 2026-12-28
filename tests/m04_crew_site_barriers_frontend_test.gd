extends "res://tests/m04_standard_camera_air.gd"
const Save=preload("res://game/mission_save.gd")
const Pad:=Vector2i(1,4)
var cues:Array=[]

func sample():
	g.sim.construction_audio_event.connect(func(cue,where):
		if cue=="construction_barrier":cues.append(where))
func brief(present:bool):
	var t:int=g.sim.elapsed_ticks;key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("принесут ограждения")==present)
	key(KEY_F4);assert(g.sim.elapsed_ticks==t)
func rail_toggle():
	var b:Button=g.hud._barrier_priority_button
	assert(b.is_visible_in_tree() and not b.disabled)
	var prev:bool=g.sim.site_barrier_priority_enabled();input_click(b.get_global_rect().get_center());await process_frame
	assert(g.sim.site_barrier_priority_enabled()!=prev)
func carriers(target:Vector2i)->int:
	return g.sim.workers.filter(func(w):return w.supply_site==target and w.cargo=="barrier").size()
func is_site(p:Vector2i):return g.sim.construction_sites.has(p)
func get_site(p:Vector2i)->Dictionary:return g.sim.construction_sites[p]
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "before" in a or "start" in a:
		assert(Campaign.entry("m04",g.completed).unlocked);await launch_row(3,true);g.set_process(false);g._process(0.)
		assert(g.sim.active_worker_count()==2 and g.sim.oxygen_capacity==85. and g.sim.ore==5 and g.sim.crystals==2);sample()
		if "before" in a:
			assert(not g.sim.site_barrier_priority_available());brief(false);cell(Station,KEY_3)
			clock_until("old generator ore actually carried",func():return g.sim.workers.any(func(w):return w.cargo=="ore"),20.)
			assert(cues.is_empty() and not get_site(Station).has("barriers_placed"));key(KEY_F5)
			assert(Save.read_slot().state.workers.any(func(w):return w.cargo=="ore"));print("M04_PREVIOUS_ORE_FIRST_OK");quit();return
		brief(true);cell(Station,KEY_3);assert(is_site(Station) and not get_site(Station).has("barriers_placed"))
		clock_until("emergency generator unchanged",func():return g.sim.structures.get(Station,{}).get("powered",false),40.)
		assert(cues.is_empty());await rail_toggle();cell(Pad,KEY_4);assert(is_site(Pad))
		var t:int=g.sim.elapsed_ticks;var paid:=[g.sim.ore,g.sim.crystals]
		clock_until("work withheld while barrier priority off",func():return g.sim.elapsed_ticks>=t+45,5.)
		assert(get_site(Pad).delivered==0 and get_site(Pad).barriers_placed==0 and carriers(Pad)==0 and not g.sim.structures.has(Pad))
		await rail_toggle();clock_until("first barrier leaving store",func():return carriers(Pad)==1,15.)
		await rail_toggle();assert(not g.sim.site_barrier_priority_enabled() and carriers(Pad)==1)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.resource_priority.barriers_enabled==false and slot.state.construction_sites[Pad].barriers_placed==0 and [g.sim.ore,g.sim.crystals]==paid)
		print("M04_BARRIER_IN_TRANSIT_OK cargo=barrier, no mineral handoffs, paid=",paid," air=",g.sim.oxygen_remaining);quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.);sample()
	if "legacy-pad" in a:
		assert(not g.sim.site_barrier_priority_available());brief(false)
		clock_until("legacy generator",func():return g.sim.structures.get(Station,{}).get("powered",false),40.);cell(Pad,KEY_4)
		assert(not get_site(Pad).has("barriers_placed"));clock_until("legacy unaltered port",func():return g.sim.structures.get(Pad,{}).get("powered",false),40.)
		assert(cues.is_empty());print("M04_OLD_UNFENCED_PAD_OK stock=",[g.sim.ore,g.sim.crystals]);quit();return
	if "legacy" in a:
		assert(not g.sim.site_barrier_priority_available() and not get_site(Station).has("barriers_placed"));brief(false)
		clock_until("old paid generator",func():return g.sim.structures.has(Station),45.);cell(Support,KEY_5)
		assert(not get_site(Support).has("barriers_placed"));clock_until("old air station",func():return g.sim.finished,70.)
		assert(cues.is_empty());print("M04_OLD_UNFENCED_WIN_OK air=",g.sim.oxygen_remaining," tick=",g.sim.elapsed_ticks);quit();return
	brief(true)
	if "layout" in a:
		var t:int=g.sim.elapsed_ticks;var counter:=0
		for sz in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080)]:
			root.size=sz;await process_frame;await process_frame
			for scale in ["auto","compact","large"]:
				g.hud.set_ui_scale(scale);g.radar.set_ui_scale(scale);g._process(0.);await process_frame
				var b:Button=g.hud._barrier_priority_button;var rect:=b.get_global_rect()
				assert(b.is_visible_in_tree() and g.hud._priority.get_global_rect().encloses(rect) and Rect2(Vector2.ZERO,Vector2(sz)).encloses(rect))
				for other in [g.hud._oxygen,g.hud._main_recruit_button,g.radar.panel]:
					if other.is_visible_in_tree():assert(not rect.intersects(other.get_global_rect()))
				await rail_toggle();await rail_toggle();counter+=1
		assert(g.sim.elapsed_ticks==t and not g.sim.site_barrier_priority_enabled() and carriers(Pad)==1)
		print("M04_BARRIERS_HUD_OK ",counter," density/size combinations; real toggle input no elapsed time or cargo loss");quit();return
	if "cancel" in a:
		assert(carriers(Pad)==1 and not g.sim.site_barrier_priority_enabled())
		cell(Pad,KEY_4);assert(not is_site(Pad) and carriers(Pad)==0 and g.sim.ore==3 and g.sim.crystals==1)
		cell(Support,KEY_5);assert(is_site(Support) and not get_site(Support).has("barriers_placed"))
		clock_until("refunded supplies finish real air station",func():return g.sim.finished,70.)
		assert(cues.is_empty() and not g.sim.failed and g.sim.structures[Support].powered)
		print("M04_OPTIONAL_PAD_CANCEL_WIN_OK both minerals refunded once, air=",g.sim.oxygen_remaining);quit();return
	if "continue" in a:
		assert(not g.sim.site_barrier_priority_enabled() and carriers(Pad)==1);var paid:=[g.sim.ore,g.sim.crystals]
		clock_until("already carried rail reaches pad",func():return get_site(Pad).barriers_placed==1,20.)
		var t:int=g.sim.elapsed_ticks;clock_until("second rail still disabled",func():return g.sim.elapsed_ticks>=t+30,4.)
		assert(cues==[Pad] and get_site(Pad).delivered==0 and [g.sim.ore,g.sim.crystals]==paid)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.construction_sites[Pad].barriers_placed==1)
		for issue in ["early_supply","overfilled","unmarked","wrong_mission","emergency_plant","missing_count"]:
			var edit:=slot.duplicate(true)
			match issue:
				"early_supply":edit.state.construction_sites[Pad].delivered=1
				"overfilled":edit.state.construction_sites[Pad].barriers_placed=3
				"unmarked":edit.state.resource_priority.erase("emergency_pad_barriers")
				"missing_count":edit.state.construction_sites[Pad].erase("barriers_placed")
				"wrong_mission":edit.mission_id="m09"
				"emergency_plant":edit.state.construction_sites[Pad].kind="power_station"
			assert(Save._prepare(edit).is_empty())
		print("M04_PAD_FIRST_RAIL_OK cold and no materials before fence, air=",g.sim.oxygen_remaining);quit();return
	assert(get_site(Pad).barriers_placed==1 and get_site(Pad).delivered==0);await rail_toggle()
	clock_until("remaining pad rail",func():return get_site(Pad).barriers_placed==2,20.)
	assert(cues==[Pad] and get_site(Pad).delivered==0 and not g.sim.finished)
	clock_until("optional port actually powered",func():return g.sim.structures.get(Pad,{}).get("powered",false),60.)
	assert(not g.sim.failed and not g.sim.finished and g.sim.structures[Station].powered and g.sim.ore==1 and g.sim.crystals==0)
	cell(Pad,KEY_1);await process_frame
	var b:Button=g.hud._reinforcement_button;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;assert(g.sim.pending_reinforcement.cell==Pad)
	clock_until("actual specialist from newly fenced pad",func():return g.sim.active_worker_count()==3,5.)
	assert(g.sim.workers[2].cell.distance_to(Pad)==1. and g.sim.pending_reinforcement.is_empty())
	print("M04_FENCED_PAD_ARRIVAL_OK both rails and minerals handed over; actual port arrival; air=",g.sim.oxygen_remaining," tick=",g.sim.elapsed_ticks);quit()
