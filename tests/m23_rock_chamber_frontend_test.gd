extends "res://tests/m23_life_support_frontend_test.gd"
const STONE_GATE:=Vector2i(2,10)
const HOME1:=Vector2i(2,13)
const HOME2:=Vector2i(2,15)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m23" and s.resource_priority.has("basics_crew_port"))
	if "old" in a:
		assert(s.cells[STONE_GATE]=="floor" and s.revealed.has(HOME1) and s.revealed.has(HOME2) and s.monsters.filter(func(m):return m.kind=="rock").size()==2)
		if "fresh" in a:
			await no_auto();steps(480);assert(s.monsters[0].state=="warning" and s.monsters[1].state=="warning")
			key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters)
		var count:=[0];var hear:=func(kind,p):if kind=="monster_roar":count[0]+=1
		s.creature_audio_event.connect(hear)
		clock_until("two historical rock monsters exit their already-open cul-de-sac",func():return s.monsters.all(func(m):return m.kind!="rock" or m.state=="roaming"),35.)
		s.creature_audio_event.disconnect(hear);assert(count[0]==2 and s.cells[STONE_GATE]=="floor" and s.crystals==3)
		print("M23_PRE_GATE_TWO_UNPROMPTED_ROCKS t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("монстры заперты"));key(KEY_F4)
	var rocks:=func():return s.monsters.filter(func(m):return m.kind=="rock")
	var hits:Array=[];var scare:=func(kind,site,creature,actor):if creature=="rock":hits.append([kind,site,actor])
	s.threat_dispatch.connect(scare)
	if "fresh" in a:
		await no_auto();assert(s.resource_priority.get("basics_rock_chamber")==false and s.revealed.has(STONE_GATE) and s.cells[STONE_GATE]=="wall" and not s.revealed.has(HOME1) and not s.revealed.has(HOME2) and rocks.call().is_empty())
		key(KEY_3);await click_map(GEN);assert(s.structures[GEN].powered)
		key(KEY_5);await click_map(AIR);assert(s.structures[AIR].powered)
		steps(1050);assert(s.elapsed_ticks>540 and s.structures[GEN].get("integrity",100)==100 and s.crystals==1 and rocks.call().is_empty() and hits.is_empty())
		key(KEY_F5);assert(Save.read_slot().state.cells[STONE_GATE]=="wall");s.threat_dispatch.disconnect(scare);print("M23_CLOSED_CHAMBER_BEYOND_OLD_RAID t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	if "peace" in a:
		assert(rocks.call().is_empty() and not s.revealed.has(HOME1))
		await auto_on();await finish_field()
		assert(s.finished and not s.failed and s.crystals==45 and s.cells[STONE_GATE]=="wall" and rocks.call().is_empty() and hits.is_empty() and s.monsters_repelled==0)
		s.threat_dispatch.disconnect(scare);print("M23_CLOSED_ROCK_OPTION_TRUE_WIN bank=",s.crystals," mined=",s.delivered_crystals," reserve=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "drill" in a:
		assert(s.cells[STONE_GATE]=="wall" and rocks.call().is_empty())
		if "fence" in a:
			var btn:Button=g.hud._tools.energy_fence[0]
			if not btn.is_visible_in_tree():input_click(g.hud._page_buttons.build.get_global_rect().get_center());await process_frame
			assert(btn.is_visible_in_tree() and not btn.disabled,str([btn.tooltip_text,s.ore,s.crystals,s.structures,s.allowed_modes,g.hud._mode_selectable("energy_fence")]))
			input_click(btn.get_global_rect().get_center());g._process(0.);await process_frame;assert(g.mode=="energy_fence")
			var site:=Vector2i(2,9)
			for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
				g.world.focus_cell(site,8.,angle);g.world.render(s,0.);var at:=screen_cell(site)
				if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);await process_frame;break
			assert(s.structures.get(site,{}).get("powered",false),str([s.message,g.mode,s.single_cell_placement_preview(site,"energy_fence"),s.ore,s.crystals,s.structures.keys()]))
		key(KEY_1);await click_map(STONE_GATE)
		clock_until("worker physically drills closed southern wall",func():return s.workers.any(func(w):return w.target==STONE_GATE and w.progress>.2),38.)
		await click_map(STONE_GATE);assert(s.cells[STONE_GATE]=="wall" and not s.queued.has(STONE_GATE) and rocks.call().is_empty())
		await click_map(STONE_GATE);clock_until("real southern wall partial second attempt",func():return s.workers.any(func(w):return w.target==STONE_GATE and w.progress>.28),40.)
		assert(not s.revealed.has(HOME1) and not s.revealed.has(HOME2) and hits.is_empty())
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
		var bad:=slot.duplicate(true);bad.state.resource_priority.basics_rock_chamber=true;assert(Save._prepare(bad).is_empty())
		s.threat_dispatch.disconnect(scare);print("M23_SOUTHERN_DRILL_F5_NO_ACTORS t=",s.elapsed_ticks," fence=",s.structures.has(Vector2i(2,9)));quit();return
	if "breach" in a:
		assert(rocks.call().is_empty() and s.workers.any(func(w):return w.target==STONE_GATE and w.progress>.28))
		clock_until("southern chamber physically broken open",func():return s.cells[STONE_GATE] in ["floor","rubble"],35.)
		assert(s.revealed.has(HOME1) and s.revealed.has(HOME2) and s.resource_priority.basics_rock_chamber and rocks.call().size()==2 and rocks.call().all(func(m):return m.state=="warning" and m.warning>0 and m.cell==m.den) and hits.is_empty())
		steps(120)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters)
		var bad:=slot.duplicate(true);bad.state.monsters.remove_at(bad.state.monsters.find_custom(func(m):return m.kind=="rock"));assert(Save._prepare(bad).is_empty())
		s.threat_dispatch.disconnect(scare);print("M23_ACTUAL_BREACH_BOTH_DENS_COLD_F5 t=",s.elapsed_ticks," remaining=",rocks.call()[0].warning);quit();return
	if "raid" in a:
		assert(rocks.call().size()==2 and rocks.call().all(func(m):return m.state=="warning"))
		clock_until("two rock threats start after discovery and cold Continue",func():return hits.size()>=2,40.)
		assert(hits.size()==2 and hits[0][0]=="monster" and hits[1][0]=="monster")
		if s.structures.has(Vector2i(2,9)):
			clock_until("both discovered rock monsters repelled by the prepared fence",func():return rocks.call().all(func(m):return m.repelled),45.)
			assert(s.crystals==1 and s.structures[GEN].get("integrity",100)==100)
		else:
			var start:int=s.crystals
			clock_until("a real unguarded base suffers raid",func():return s.crystals<start or s.structures[GEN].get("integrity",100)<100 or s.structures[s.base].get("integrity",100)<100,65.)
		s.threat_dispatch.disconnect(scare);print("M23_POST_DISCOVERY_OUTCOME fence=",s.structures.has(Vector2i(2,9))," bank=",s.crystals," power integrity=",s.structures[GEN].get("integrity",100)," rock states=",rocks.call().map(func(m):return m.state));quit();return
	assert(false,"unknown phase")
