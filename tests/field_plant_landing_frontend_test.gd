extends "res://tests/m17_generator_intake_frontend_test.gd"
# From an authentic F5 during a real station-bound carry in M17 / M18.
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	if "cold-standing" in args or "crowd" in args or "crowd-cold" in args:
		var ix:int=s.workers.find_custom(func(w):return w.has("intake_landing") and w.path.is_empty() and w.state=="idle")
		assert(ix>=0)
		var worker:Dictionary=s.workers[ix]
		var at:Vector2i=worker.cell
		var side:Vector2i=s.DIRECTIONS[worker.intake_landing.x]
		var waiting:=func():
			var ids:Array=[]
			for i in s.workers.size():
				var current:Dictionary=s.workers[i]
				if current.cell==at and current.has("intake_landing") and current.intake_landing.x==s.DIRECTIONS.find(side) and current.state=="idle" and current.path.is_empty():ids.append(i)
			return ids
		if "crowd" in args:
			var targets:Array=[]
			for c in s.revealed:
				if s.cells[c]!="crystal":continue
				var path=s._route(c,at,false,false,false,true,false,{"cargo":"crystal","vehicle":""})
				# A wall isn't traversable until mined; project a real last side from the adjacent approach instead.
				if path==null:
					for d in s.DIRECTIONS:
						if s.cells.get(c+d) not in ["floor","rubble"]:continue
						path=s._route(c+d,at,false,false,false,true,false,{"cargo":"crystal","vehicle":""})
						if path!=null and path.size()>1 and path[-2]-at==side:break
				if path!=null and path.size()>1 and path[-2]-at==side:targets.append(c)
			targets.sort_custom(func(a,b):return a.distance_squared_to(at)<b.distance_squared_to(at))
			assert(targets.size()>=3,str(targets))
			targets=targets.slice(0,3)
			for c in targets:point(c)
			clock_until("three actual minerals ready",func():return targets.all(func(c):return s.piles.get(c,{}).get("crystal",0)>0),60.)
			for c in targets:g.hud.select_mode("collect");point(c,KEY_NONE)
			clock_until("two workers at same intake face",func():return waiting.call().size()>=2,40.)
			key(KEY_F5)
			assert(Save.read_slot().state.workers.filter(func(w):return w.has("intake_landing")).size()>=2)
		if "crowd" in args or "crowd-cold" in args:
			var ids:Array=waiting.call();assert(ids.size()>=2)
			var seen:Dictionary={};var places:Array=[]
			for i in ids:
				var lane:int=s.workers[i].intake_landing.y
				var pos:Vector3=g.world.miners[i].position
				assert(not seen.has(lane));seen[lane]=true
				for other in places:assert(pos.distance_to(other)>.37,str([pos,places]))
				places.append(pos)
			var bad:Dictionary=Save.read_slot().duplicate(true)
			bad.state.workers[ids[1]].intake_landing=bad.state.workers[ids[0]].intake_landing
			assert(Save._write_data(bad,"user://bad_intake.rrs")==ERR_INVALID_DATA)
			print("PLANT_LANDING_CROWD_OK ",args," ids=",ids," spots=",places)
			quit();return
		var miner:Node3D=g.world.miners[ix]
		var expect:=Vector3(at.x+.425*side.x,.15576,at.y+.425*side.y)
		assert(miner.position.distance_to(expect)<.002)
		var snapshot:Dictionary=Save.read_slot()
		for issue in ["diagonal","negative","too_many","type","flag","wrong_cell"]:
			var bad:Dictionary=snapshot.duplicate(true)
			match issue:
				"diagonal":bad.state.workers[ix].intake_landing.x=4
				"negative":bad.state.workers[ix].intake_landing.y=-1
				"too_many":bad.state.workers[ix].intake_landing.y=bad.state.workers.size()
				"type":bad.state.workers[ix].intake_landing=1
				"flag":bad.state.resource_priority.erase("field_crystal_intake")
				"wrong_cell":bad.state.workers[ix].cell=s.base
			assert(Save._write_data(bad,"user://bad_intake.rrs")==ERR_INVALID_DATA,issue)
		g.hud.select_mode("dig");g.world.miner_pressed.emit(ix)
		var dest:=at-side
		if s.cells.get(dest) not in ["floor","rubble","base"]:dest=at+Vector2i(-side.y,side.x)
		g.world.ground_command.emit(dest)
		assert(not worker.path.is_empty() and worker.path.back()==dest)
		var previous:Vector3=miner.position
		var jump:=0.
		for f in 180:
			g._process(1./30.)
			jump=maxf(jump,miner.position.distance_to(previous));previous=miner.position
			if worker.cell!=at:break
		assert(worker.cell==dest and not worker.has("intake_landing") and jump<.24,str([worker.cell,dest,jump]))
		print("PLANT_LANDING_COLD_EXIT_OK ",g.current_id," restored ",expect," next order ",dest," max jump ",jump)
		quit();return
	var ix:=carrier("crystal");assert(ix>=0)
	var w:Dictionary=s.workers[ix]
	var anchor:Vector2i=w.path.back()
	if w.has("intake_landing"):
		var damaged:Dictionary=Save.read_slot().duplicate(true)
		damaged.state.workers[ix].intake_landing.x=(w.intake_landing.x+1)%4
		assert(Save._write_data(damaged,"user://bad_intake.rrs")==ERR_INVALID_DATA)
	assert(s.structures[anchor].kind=="power_station")
	var prior:int=s.crystals
	var miner:Node3D=g.world.miners[ix]
	var near_berth:=false
	var max_jump:=0.;var prev:Vector3=miner.position
	var side:=Vector2i.ZERO
	for f in 1000:
		if w.path.size()==1 and w.path[0]==anchor:side=w.cell-anchor
		if w.cell==anchor and w.path.is_empty():break
		g._process(1./30.)
		max_jump=maxf(max_jump,miner.position.distance_to(prev));prev=miner.position
		if Vector2(w.pos).distance_to(Vector2(anchor))<.4 and miner.has_meta("depot_berth"):near_berth=true
	assert(w.cell==anchor and w.path.is_empty() and w.cargo=="crystal" and s.crystals==prior)
	var relative:=miner.position-Vector3(anchor.x,0,anchor.y)
	var model:MeshInstance3D=g.world.buildings[anchor].node.get_child(0)
	var roof:float=top(model,Vector2(miner.position.x,miner.position.z))
	print("PLANT_LANDING_MEASUREMENT ",g.current_id," site ",anchor," arrival side ",side," worker local=",relative," true mesh top=",roof," nearest depot=",near_berth," max motion=",max_jump)
	if "baseline" in args:
		assert((roof>1. and relative.y<.12) or near_berth)
		for edge in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var v:=Vector2(-edge.y,edge.x)
			print("DECK_SAMPLE edge ",edge," ",[top(model,Vector2(anchor)+Vector2(edge)*.425+v*(-.24)),top(model,Vector2(anchor)+Vector2(edge)*.425),top(model,Vector2(anchor)+Vector2(edge)*.425+v*.24)])
		print("PLANT_LANDING_OLD_CLIP_OK miner beneath reactor, ",g.current_id)
		quit();return
	assert(maxf(absf(relative.x),absf(relative.z))>.39 and relative.y>0. and absf(roof-miner.position.y)<.035 and not near_berth)
	assert(max_jump<.20)
	var at_drop:=miner.position
	key(KEY_SPACE)
	for unused in 10:g._process(1./30.)
	assert(miner.position==at_drop and w.cargo=="crystal" and s.crystals==prior)
	key(KEY_SPACE)
	clock_until("signed physical crystal receipt",func():return s.crystals==prior+1,2.)
	assert(miner.position.distance_to(at_drop)<.02)
	key(KEY_F5);assert(Save.read_slot().state.workers[ix].cell==anchor)
	print("PLANT_LANDING_OK side=",side," at=",miner.position," no depot berth")
	quit()
func top(model:MeshInstance3D,at:Vector2)->float:
	var last:=0.
	var a:=model.to_local(Vector3(at.x,3.,at.y))
	var b:=model.to_local(Vector3(at.x,-.1,at.y))
	var faces:=model.mesh.get_faces()
	for i in range(0,faces.size(),3):
		var hit=Geometry3D.segment_intersects_triangle(a,b,faces[i],faces[i+1],faces[i+2])
		if hit!=null:last=maxf(last,model.to_global(hit).y)
	return last
