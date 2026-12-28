extends "res://tests/m23_last_receipt_frontend_test.gd"

func live_slugs()->Array:
	return g.sim.monsters.filter(func(m):return m.kind=="slug" and m.state!="gone")
func live_dens()->Array:
	return live_slugs().map(func(m):return m.den)
func census()->Array:
	return live_slugs().map(func(m):return [m.den,m.cell,m.pos,m.state,m.next])
func visible_live()->bool:
	return live_slugs().all(func(m):return g.sim.revealed.has(m.den) and g.sim.revealed.has(Vector2i(Vector2(m.pos).round())))

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	g.set_process(false)
	var slot:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m23" and s.crystals==44 and s.delivered_crystals==44 and s.active_worker_count()==9 and not s.finished and not s.failed and not s.auto_collect)
	if "before" in a:
		assert(not s.resource_priority.has("basics_five_holes") and s.stock_slug.dens.size()==3 and s.stock_slug.dens.all(func(c):return s.revealed.has(c)))
		var high:=[live_slugs().size()]
		clock_until("natural high-stock overlap reaches old three-den ceiling",func():
			var live:=live_slugs();high[0]=maxi(high[0],live.size())
			assert(live.size()<=3 and live_dens().all(func(c):return live_dens().count(c)==1) and live_dens().all(func(p):return s.stock_slug.dens.has(p)))
			return live.size()==3,180.)
		assert(high[0]==3 and visible_live())
		print("M23_THREE_SLUG_OLD_REAL high stock=",s.crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks," live=",census())
		var horizon:int=s.elapsed_ticks+900
		clock_until("continue natural high-stock cycles with no duplicate active den",func():
			var ds:=live_dens()
			assert(ds.size()<=3 and ds.all(func(c):return ds.count(c)==1))
			return s.elapsed_ticks>=horizon,45.)
		assert(high[0]==3 and s.crystals==44 and not s.finished and not s.failed)
		print("M23_THREE_SLUG_OLD_CEILING_OK active_distinct_max=3, three revealed dens, no extra live slots")
		g.queue_free();await process_frame;await process_frame;quit();return
	assert(s.resource_priority.get("basics_five_holes",false) and s.stock_slug.dens.size()==5 and s.stock_slug.dens.all(func(c):return s.revealed.has(c)))
	if "overlap" in a:
		clock_until("natural five distinct visible active slugs at real late stock",func():
			var ds:=live_dens()
			assert(ds.size()<=5 and ds.all(func(c):return ds.count(c)==1))
			return ds.size()==5 and visible_live(),180.)
		var live:=live_slugs();assert(live.size()==5 and live_dens().all(func(c):return s.stock_slug.dens.has(c)) and s.crystals==44)
		var rendered:Array=[]
		var moving:int=0
		for i in s.monsters.size():
			var m:Dictionary=s.monsters[i]
			if m.kind!="slug" or m.state=="gone":continue
			var model:Node3D=g.world._monster_models.get(i)
			assert(model!=null and model.is_visible_in_tree() and model.get_meta("den")==m.den)
			rendered.append(model)
			if m.next!=s.NONE and Vector2(m.pos).distance_squared_to(Vector2(m.cell))>.00001:moving+=1
		assert(rendered.size()==5 and moving>0)
		key(KEY_F5)
		var written:=Save.read_slot()
		assert(written.state.monsters==s.monsters and written.state.stock_slug==s.stock_slug)
		var indices:Array=[]
		for i in written.state.monsters.size():
			if written.state.monsters[i].kind=="slug" and written.state.monsters[i].state!="gone":indices.append(i)
		assert(indices.size()==5)
		for issue in ["marker","registered_den","duplicate_den","unknown_den"]:
			var bad:=written.duplicate(true)
			match issue:
				"marker":bad.state.resource_priority.erase("basics_five_holes")
				"registered_den":
					assert(bad.state.cells.get(Vector2i(20,17))=="floor" and Vector2i(20,17) not in bad.state.stock_slug.dens)
					bad.state.stock_slug.dens[4]=Vector2i(20,17)
				"duplicate_den":bad.state.monsters[indices[1]].den=bad.state.monsters[indices[0]].den
				"unknown_den":bad.state.monsters[indices[0]].den=Vector2i(-1,-1)
			assert(Save._prepare(bad).is_empty(),issue)
		assert(Save.read_slot().state.monsters==written.state.monsters)
		print("M23_FIVE_SLUG_BAD_SLOT_CASES_OK four rejected copies")
		print("M23_FIVE_REAL_ACTIVE_SLUGS_F5 distinct=",live_dens()," moving=",moving," stock=",s.crystals," air=",s.oxygen_remaining," current drain=",s.slug_drains," census=",census())
	elif "cold" in a:
		assert(s.monsters==slot.state.monsters and s.stock_slug==slot.state.stock_slug and live_slugs().size()==5 and visible_live())
		var events:Array=[]
		var listener:=func(kind,site,creature,actor):
			if kind=="drain" and creature=="slug":
				var others:=live_slugs().filter(func(m):return m.den!=actor.den and m.next!=s.NONE)
				if not others.is_empty():events.append([site,actor.den,s.elapsed_ticks,others.map(func(m):return [m.den,m.pos,m.state]),s.structures[site].powered])
		s.threat_dispatch.connect(listener)
		clock_until("natural drain of building while other distinct slugs remain in motion",func():return not events.is_empty(),120.)
		s.threat_dispatch.disconnect(listener)
		var ev:Array=events[0]
		assert(s.slug_drains.has(ev[0]) and not ev[4] and not s.structures[ev[0]].powered and s.monsters.any(func(m):return m.kind=="slug" and m.den==ev[1] and m.state=="retreating"))
		var others:Dictionary={}
		for row in ev[3]:others[row[0]]=row[1]
		clock_until("an independent slug continues physical movement despite separate outage",func():return live_slugs().any(func(m):return others.has(m.den) and Vector2(m.pos).distance_squared_to(others[m.den])>.001),3.)
		assert(s.crystals==44 and s.delivered_crystals==44 and not s.finished and not s.failed)
		print("M23_FIVE_SLUG_COLD_INDEPENDENT_DRAIN_OK site=",ev[0]," actor den=",ev[1]," tick=",ev[2]," other actual paths=",ev[3]," power=",ev[4]," live=",census())
		clock_until("spare paid station is naturally powered and not occupied",func():return s.structures[SPARE].powered and s.building_return_error(SPARE).is_empty(),90.)
		key(KEY_1);await click_map(SPARE)
		var b:Button=g.hud._return_action
		assert(b.is_visible_in_tree() and not b.disabled and s.building_return_value(SPARE)==Vector2i(2,1) and s.crystals==44 and not s.auto_collect)
		var ore:int=s.ore
		input_click(b.get_global_rect().get_center());await process_frame
		var dialog:Window=g._evacuation_dialog;assert(dialog.visible)
		var ok:Button=dialog.get_ok_button()
		input_click(Vector2(dialog.position)+ok.get_global_transform_with_canvas()*(ok.size/2.));await process_frame;await process_frame;g._process(0.)
		assert(not s.structures.has(SPARE) and s.piles[SPARE]=={"ore":2,"crystal":1,"return_crystal":1} and s.ore==ore and s.crystals==44 and s.delivered_crystals==44 and not s.finished)
		key(KEY_F5);assert(Save.read_slot().state.piles==s.piles)
		print("M23_FIVE_HOLES_REAL_LAST_SALVAGE_F5 no immediate credit, air=",s.oxygen_remaining)
	elif "win" in a:
		assert(not s.structures.has(SPARE) and s.piles[SPARE].return_crystal==1 and not s.auto_collect)
		await auto_on()
		clock_until("physically carried returned crystal crosses stock goal",func():return s.finished,45.)
		assert(not s.failed and s.crystals==45 and s.delivered_crystals==44 and s.active_worker_count()==9)
		print("M23_FIVE_HOLES_REAL_WIN_OK stock=",s.crystals," actual mined=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks)
	else:assert(false,"required mode")
	g.queue_free();await process_frame;await process_frame;quit()
