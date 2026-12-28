extends "res://tests/m24_northwest_salvage_frontend_test.gd"

func view_cut(at:Vector2i,left:int,old:bool)->float:
	var s=g.sim;var world=g.world;var tile:MeshInstance3D=world.terrain[at]
	var art=world.cavern_art
	var seed:=absi(at.x*751+at.y*2371+at.x*at.y*29)
	var axis:=Vector2i.RIGHT if at==NW else Vector2i.DOWN
	var ordinary:MeshInstance3D=art.tile_with_neighbors("crystal",seed,world.topology[at],1,false,left)
	assert(s.cells[at]=="crystal" and tile.get_meta("staged_crystal_units")==left)
	if old:
		assert(tile.mesh==ordinary.mesh and not tile.has_meta("cut_face"))
		var y:float=tile.get_meta("pick_height");ordinary.free()
		print("M24_OLD_UNSLOPED_SAME_MESH ",at," left=",left," original pick=",y);return y
	assert(tile.get_meta("cut_face")==axis and tile.mesh!=ordinary.mesh)
	var baseline:Array=ordinary.mesh.surface_get_arrays(1)
	var cut:Array=tile.mesh.surface_get_arrays(1)
	assert(baseline[Mesh.ARRAY_VERTEX].size()==cut[Mesh.ARRAY_VERTEX].size() and tile.mesh.surface_get_arrays(0)==ordinary.mesh.surface_get_arrays(0))
	var front:=Vector2.ZERO;var back:=Vector2.ZERO
	for surf in [1,2]:
		var expected:Array=ordinary.mesh.surface_get_arrays(surf)
		var actual:Array=tile.mesh.surface_get_arrays(surf)
		assert(expected[Mesh.ARRAY_COLOR]==actual[Mesh.ARRAY_COLOR] and expected[Mesh.ARRAY_VERTEX].size()==actual[Mesh.ARRAY_VERTEX].size())
		for j in actual[Mesh.ARRAY_VERTEX].size():
			var p:Vector3=expected[Mesh.ARRAY_VERTEX][j];var q:Vector3=actual[Mesh.ARRAY_VERTEX][j]
			assert(absf(p.x-q.x)<.00001 and absf(p.z-q.z)<.00001 and q.y<=p.y+.00001)
			var n:Vector3=actual[Mesh.ARRAY_NORMAL][j];assert(n.is_finite())
			if p.y>.4 and surf==1:
				var pos:=p.x*axis.x+p.z*axis.y
				if pos>.22:front+=Vector2(p.y-q.y,1.)
				elif pos<-.22:back+=Vector2(p.y-q.y,1.)
	assert(front.y>0 and back.y>0 and front.x/front.y>back.x/back.y+.08)
	var height:float=tile.get_meta("pick_height");assert(height<ordinary.get_meta("pick_height"))
	ordinary.free()
	print("M24_REAL_CUT_GEOMETRY ",at," remaining=",left," front drop=",front.x/front.y," rear drop=",back.x/back.y," pick=",height)
	return height

func slope_pixel(at:Vector2i)->Vector2:
	var s=g.sim;var world=g.world;var tile:MeshInstance3D=world.terrain[at]
	var axis:Vector2i=tile.get_meta("cut_face")
	var p:=Vector3(.24*axis.x,0.,.24*axis.y)
	var real_height:float=world.cavern_art._seam_bed(tile.mesh.get_faces(),p)
	for yaw in [-.7,.7,1.4,-1.4,2.1,-2.1,0.,2.8]:
		world.focus_cell(at,8.,yaw);world.render(s,0.)
		var pixel:Vector2=world.cam.unproject_position(tile.to_global(Vector3(p.x,real_height,p.z)))
		if world._pick(pixel)==at and not world._is_crew_pointer_blocked(pixel):
			print("M24_ROOF_PIXEL ",at," measured local y=",real_height," actual picker=",world._pick(pixel)," pixel=",pixel," yaw=",yaw)
			return pixel
	return Vector2.INF

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	assert(not g.menu._continue_button.disabled)
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var a:=OS.get_cmdline_user_args();var s=g.sim;assert(g.current_id=="m24")
	var host:=NW if "north" in a else CAP
	var side:=PAD if host==NW else FACE
	var count:int=s.staged_seam_remaining(host)
	if "old" in a:
		assert(count==3 and not s.resource_priority.has("graded_hot_seams"))
		view_cut(host,3,true);print("M24_GRADED_LEGACY_OK");quit();return
	assert(is_same(s.resource_priority.get("graded_hot_seams"),true))
	if "read" in a:
		assert(count==1 and not s.queued.has(host))
		view_cut(host,1,false);var pixel:=slope_pixel(host);assert(pixel.is_finite())
		var stock:int=s.crystals;var seen:Dictionary=s.revealed.duplicate()
		if "finish" not in a:
			steps(200);assert(s.cells[host]=="crystal" and s.staged_seam_remaining(host)==1 and seen==s.revealed and s.crystals==stock)
			print("M24_GRADED_COLD_SEALED_OK t=",s.elapsed_ticks);quit();return
		assert(host==CAP);key(KEY_1);input_click(pixel);await process_frame
		assert(s.queued.has(host))
		clock_until("final cut actually uncaps lava",func():return s.staged_seam_remaining(host)==0,40.)
		assert(s.revealed.has(INNER) and s.cells[host] in ["floor","rubble"] and not g.world.terrain[host].has_meta("cut_face"))
		clock_until("liquid eventually reaches former workface",func():return s.cells[side]=="lava",35.)
		assert(not g.world.terrain[side].has_meta("cut_face"))
		print("M24_GRADED_BREACH_OK t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	assert(count==3 and s.queued.has(host))
	var prev:=view_cut(host,3,false)
	for remaining in [2,1]:
		clock_until("physical chip leaves this side",func():return s.staged_seam_remaining(host)==remaining,25.)
		var height:=view_cut(host,remaining,false);assert(height<prev-.02);prev=height
		if host==CAP:assert(not s.revealed.has(INNER))
	var tick:int=s.elapsed_ticks;var bank:int=s.crystals;var produced:int=s.piles[side].crystal
	key(KEY_1);var at:=slope_pixel(host);assert(at.is_finite())
	input_click(at);await process_frame;g._process(0.)
	assert(not s.queued.has(host) and s.cells[host]=="crystal" and s.staged_seam_remaining(host)==1 and s.crystals==bank and s.piles[side].crystal==produced)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m24" and slot.state.staged_seams[host]==1 and not slot.state.queued.has(host))
	var malformed:Dictionary=slot.duplicate(true);malformed.state.resource_priority.graded_hot_seams=1;assert(Save._prepare(malformed).is_empty())
	print("M24_CANCEL_ON_ACTUAL_SLOPE_OK ",host," ticks=",tick," bank=",bank," loose=",produced);quit()
