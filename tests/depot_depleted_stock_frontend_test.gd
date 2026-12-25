extends "res://tests/m24_empty_large_cutter.gd"

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var depot:Node3D=g.world.buildings[g.sim.base].node
	var shelf:Node3D=depot.get_node_or_null("DepletedCrystalStock")
	if not check(g.current_id=="m24" and g.sim.discharged_crystals==6 and shelf!=null and int(shelf.get_meta("stock_count"))==6,"actual cold 6 depleted purple samples"):return
	var pre:Dictionary=g.sim.piles.duplicate(true)
	var faces:PackedVector3Array=(depot.get_child(0) as MeshInstance3D).mesh.get_faces()
	var t:Transform3D=(depot.get_child(0) as MeshInstance3D).transform
	var bounds:Array[AABB]=[]
	for i in 6:
		var gem:MeshInstance3D=shelf.get_node("Spent_%d"%i)
		var box:AABB=gem.transform*gem.get_aabb()
		print("GEM_DIAG ",i," ",gem.visible," ",box," local=",gem.position," scale=",gem.scale)
		if not check(gem.visible and box.has_volume() and box.position.y>=.621 and absf(box.get_center().x)<.49 and absf(box.get_center().z)<.49,"visible model and physical seat "+str(i)):return
		for j in bounds:
			# Actual mesh AABBs must not intersect or stack.
			if not check(not box.intersects(j),"nonoverlapping crystals "+str(box)+str(j)):return
		bounds.append(box)
		for j in gem.mesh.get_surface_count():
			var m:StandardMaterial3D=gem.mesh.surface_get_material(j)
			if not check(m.albedo_color.b>m.albedo_color.g and m.emission_energy_multiplier<.30,"existing depleted-purple material"):return
	var tray:MeshInstance3D=shelf.get_node("Tray")
	var tray_box:AABB=tray.transform*tray.get_aabb()
	# Measure the actual imported mesh surface below the newly attached
	# tray, not a fictional primitive bounding box. Cabinet brackets can
	# deliberately attach to switchgear, but the tray itself must be clear.
	var highest:=0.
	for x in [.235,.286,.335,.384,.435]:
		for z in [.038,.055,.09,.16,.234,.265,.284]:
			for i in range(0,faces.size(),3):
				var hit=Geometry3D.ray_intersects_triangle(Vector3(x,3,z),Vector3.DOWN,t*faces[i],t*faces[i+1],t*faces[i+2])
				if hit is Vector3:highest=maxf(highest,hit.y)
	if not check(tray_box.position.y>=highest+.008,"tray clearing measured cabinet geometry "+str(highest)+str(tray_box)):return
	for i in 12:g.world.render(g.sim,0.)
	if not check(depot.get_node("DepletedCrystalStock")==shelf and g.sim.piles==pre and g.sim.discharged_crystals==6,"stable display, no artificial collectible or stock change"):return
	# Assess projection only; this headless host cannot supply a raster.
	focus(g.sim.base)
	var runs:=0
	var clear:=0
	var gem:MeshInstance3D=shelf.get_node("Spent_0")
	for i in 9:
		var center:Vector3=gem.to_global(gem.get_aabb().get_center())
		var ground:Vector2=g.world.cam.unproject_position(center)
		if Rect2(Vector2.ZERO,Vector2(root.size)).has_point(ground) and not g.hud.blocks_crew_pointer(ground):
			runs+=1
			var start:Vector3=depot.to_local(g.world.cam.global_position)
			var end:Vector3=depot.to_local(center)
			var ray:Vector3=(end-start).normalized()
			var near:=start.distance_to(end)
			var blocked:=false
			for j in range(0,faces.size(),3):
				var hit=Geometry3D.ray_intersects_triangle(start,ray,t*faces[j],t*faces[j+1],t*faces[j+2])
				if hit is Vector3 and start.distance_to(hit)<near-.015:blocked=true;break
			clear+=int(not blocked)
		key(KEY_Q);g.world.render(g.sim,0.)
	if not check(clear>0,"at least one actual projected view unoccluded by depot geometry, no raster claim"):return
	print("DEPOT_STOCK_REAL_MODEL_OK ",g.sim.discharged_crystals," six purple meshes, cabinet height=",highest,", tray bottom=",tray_box.position.y,", projected clear depots=",clear,"/",runs," display=",DisplayServer.get_name())
	# Isolated non-saved diagnostic: the stock display must not disclose a
	# hidden base, and the sample cap is independent of the exact inventory.
	var saved_reveal:Dictionary=g.sim.revealed.duplicate()
	g.sim.revealed.erase(g.sim.base)
	g.world.render(g.sim,0.);await process_frame
	if not check(not g.world.buildings.has(g.sim.base) and not is_instance_valid(shelf),"hidden depot has no stale visible stock"):return
	g.sim.revealed=saved_reveal
	g.sim.discharged_crystals=8
	g.world.render(g.sim,0.);g._process(0.);await process_frame
	depot=g.world.buildings[g.sim.base].node
	shelf=depot.get_node_or_null("DepletedCrystalStock")
	if not check(shelf!=null and int(shelf.get_meta("stock_count"))==8 and g.hud._discharged.text=="Разряж. 8" and shelf.find_children("Spent_*","MeshInstance3D",true,false).size()==6,"six physical sockets, exact eight in HUD fixture"):return
	print("DEPOT_STOCK_FOG_AND_CAP_FIXTURE_OK hidden base absent, actual inventory remains exact")
	quit()
