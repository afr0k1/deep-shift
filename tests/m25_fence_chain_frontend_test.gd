extends "res://tests/m25_fence_kit_delivery_frontend_test.gd"
const SOURCE:=Vector2i(3,9)
const RELAY:=Vector2i(3,7)
const END:=Vector2i(5,7)
const CROSSING:=Vector2i(4,7)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(24,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m25")
	if "fresh" in a:
		assert(s.auto_collect and s.ore==10 and s.crystals==4)
		input_click(g.hud._auto_button.get_global_rect().get_center());point(SOURCE,KEY_3)
		assert(s.structures[SOURCE].powered and s.ore==8 and s.crystals==3 and s.roads.is_empty())
		key(KEY_F5);assert(SaveFile.read_slot().state.ore==8)
	if "before" in a or "old" in a:
		assert(not s.resource_priority.has("fence_spans") and not s._touches_power_network(RELAY))
		await order_post(RELAY);assert(not s.construction_sites.has(RELAY) and not s.structures.has(RELAY) and s.ore==8)
		print("M25_OLD_REMOTE_POST_REFUSED ",s.message," stock=",s.ore," t=",s.elapsed_ticks);quit();return
	if "fresh" in a:
		assert(s.resource_priority.has("fence_spans"))
		await order_post(END)
		assert(s.ore==8 and not s.construction_sites.has(END))
		await order_post(RELAY);assert(s.ore==6 and s.construction_sites[RELAY].portable_fence and not s.structures.has(RELAY))
		await order_post(END);assert(s.ore==6 and not s.construction_sites.has(END))
		clock_until("first two-ore kit carried then installed",func():return s.structures.get(RELAY,{}).get("powered",false),16.)
		assert(not s._connected.has(RELAY) and g.world._fence_spans.size()==1)
		await order_post(END);assert(s.ore==4 and not s.structures.has(END) and s.construction_sites[END].portable_fence)
		clock_until("second section in porter's arms",func():return hauling(END)>=0,12.)
		var porter:=hauling(END);check_bundle(porter)
		key(KEY_F5);assert(SaveFile.read_slot().state.workers[porter].cargo=="fence_kit")
		print("M25_CHAIN_COLD_BEFORE_SECOND porter=",porter," t=",s.elapsed_ticks," stock=",s.ore);quit();return
	if "restore" in a:
		assert(s.structures[RELAY].manual_off and not s.structures[END].powered and g.world._fence_spans.is_empty() and not s._connected.has(END) and s.monsters_repelled==0)
		point(RELAY,KEY_1);await process_frame
		var b:Button=g.hud._power_action;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
		assert(s.structures[RELAY].powered and s.structures[END].powered and g.world._fence_spans.size()==2 and s.ore==4 and not s._connected.has(END) and s.message.contains("Запитанных секций: 2"))
		clock_until("three patrols repelled after restoring original relay",func():return s.monsters_repelled==3,70.)
		print("M25_CHAIN_COLD_REPOWER both restored without payment, patrol=",s.monsters_repelled," t=",s.elapsed_ticks);quit();return
	assert(hauling(END)>=0 and s.structures[RELAY].powered and not s.structures.has(END) and g.world._fence_spans.size()==1)
	clock_until("carried end section goes live across the passage",func():return s.structures.get(END,{}).get("powered",false),18.)
	assert(s.fence_gap_endpoints(CROSSING,Vector2i.RIGHT)==[RELAY,END] and g.world._fence_spans.size()==2 and s.roads.is_empty() and not s._connected.has(END))
	# Only fence kits can use this remote span; neighboring ordinary roads must still use the real base network.
	var spot:=Vector2i(-1,-1)
	for at in [END+Vector2i.DOWN,RELAY+Vector2i.RIGHT,RELAY+Vector2i.LEFT,END+Vector2i.RIGHT]:
		if s._construction_terms(at,"road").get("short_error","")=="Нужно соседство с базой или энергосетью.":spot=at;break
	assert(spot!=Vector2i(-1,-1));point(spot,KEY_2);assert(not s.roads.has(spot) and s.ore==4 and s.message.contains("рядом с базой"))
	var contacts:Array=[];var on_contact:=func(i,p):contacts.append([i,p,g.sim.monsters[i].cell])
	s.fence_contact.connect(on_contact)
	if "off" in a:
		point(RELAY,KEY_1);await process_frame;var b:Button=g.hud._power_action
		assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
		assert(not s.structures[RELAY].powered and not s.structures[END].powered and s.structures[SOURCE].powered and g.world._fence_spans.is_empty() and s.ore==4 and s.message.contains("Запитанных секций: 0"))
		key(KEY_F5);assert(SaveFile.read_slot().state.structures[RELAY].manual_off and not SaveFile.read_slot().state.structures[END].powered)
		clock_until("unprotected patrol passes through crossing",func():return s.monsters.any(func(m):return m.state=="roaming" and m.cell==CROSSING),70.)
		assert(contacts.is_empty() and s.monsters_repelled==0);s.fence_contact.disconnect(on_contact);print("M25_CHAIN_DARK_CROSSING patrolling=",s.monsters[0].cell," t=",s.elapsed_ticks);quit();return
	clock_until("three patrols return after entering the field",func():return s.monsters_repelled==3,70.)
	assert(contacts.size()==3 and contacts.all(func(hit):return hit[1]==RELAY and hit[2]==CROSSING) and s.ore==4 and s.crystals==3 and not s.finished)
	s.fence_contact.disconnect(on_contact);print("M25_CHAIN_THREE_REAL_CONTACTS ",contacts," t=",s.elapsed_ticks)
	input_click(g.hud._auto_button.get_global_rect().get_center());assert(s.auto_collect)
	for gate in [Vector2i(11,14),Vector2i(23,14)]:
		point(gate);clock_until("open gallery",func():return s.cells[gate] in ["floor","rubble"],50.)
	await collect(50)
	assert(s.crystals==50 and g.hud._victory.visible and g.hud._finale_epilogue.visible and s.active_worker_count()==6)
	print("M25_CHAIN_FINALE_50 stock=",s.crystals," mined=",s.delivered_crystals," tick=",s.elapsed_ticks);quit()
