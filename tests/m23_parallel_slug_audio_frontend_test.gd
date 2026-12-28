extends "res://tests/m24_empty_large_cutter.gd"

func moving_records()->Dictionary:
	var rec:Dictionary={}
	for i in g.sim.monsters.size():
		var m:Dictionary=g.sim.monsters[i]
		if m.kind!="slug" or m.state not in ["roaming","retreating"] or m.next==Sim.NONE or m.get("defense_frozen",0.)>0:continue
		var p:Vector2=m.pos
		if p.distance_squared_to(Vector2(m.cell))<.000001:continue
		var tile:=Vector2i(p.round());var point:=Vector3(p.x,.18,p.y)
		if not g.sim.revealed.has(tile) or not g.world.cam.is_position_in_frustum(point):continue
		var w:float=g._world_audio_weight(point)
		if w>.001:rec[i]={"position":g.world.cam.unproject_position(point),"weight":w}
	return rec
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	await launch_row(22);g.set_process(false);g._process(0.)
	assert(g.current_id=="m23" and g.sim.crystals==3)
	act("power_station",Vector2i(2,8));act("energy_fence",Vector2i(2,9))
	act("dig",Vector2i(10,6))
	clock_until("real middle gallery surveyed",func():return g.sim.revealed.has(Vector2i(11,9)),35.)
	var max_sources:=0;var max_separation:=0.;var samples:=0;var desired_total:=0.;var cue:="slug_slide_loop"
	for wave in 35:
		if wave<10 and g.sim.crystals<27:
			var choices:Array=[]
			for c in g.sim.revealed:
				if g.sim.cells[c]=="crystal" and not g.sim.queued.has(c) and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
			choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
			for c in choices.slice(0,maxi(0,8-g.sim.queued.size())):act("dig",c)
		g.world.focus_cell(Vector2i(7,7),17.0);g.world.render(g.sim,0.)
		for n in 150:
			g._process(1./30.);g._sync_creature_loops(1./30.)
			assert(not g.sim.failed and not g.sim.finished)
			var rec:=moving_records()
			max_sources=maxi(max_sources,rec.size())
			if rec.size()<2:continue
			var weight:float=rec.values().reduce(func(total,r):return total+float(r.weight),0.)
			var gain:=minf(.68,.57*sqrt(weight))
			var slots:Array=g.get("_creature_loop_slots")[cue]
			var active:Array=slots.filter(func(s):return rec.has(s.actor) and s.level>.001 and s.voice.playing)
			if active.size()<2:continue
			var total:float=slots.reduce(func(level,s):return level+float(s.level),0.)
			assert(total<=.681 and absf(total-float(g._machine_levels[cue]))<.001)
			var distance:float=active[0].voice.position.distance_to(active[1].voice.position)
			if distance>50. and absf(total-gain)<.02:
				samples+=1
				max_separation=maxf(max_separation,distance);desired_total=total
				if samples>=10:break
		if samples>=10:break
	assert(samples>=10 and max_sources>=2 and g.sim.crystals>20 and g.sim.stock_slug.dens==(Campaign.M23_FIVE_HOLES if g.sim.resource_priority.has("basics_five_holes") else Campaign.M23_LEGACY_HOLES))
	print("M23_SLUG_AUDIO_REAL_OK stock=",g.sim.crystals," real simultaneous movement samples=",samples," max_separation=",max_separation," aggregate=",desired_total)
	quit()
