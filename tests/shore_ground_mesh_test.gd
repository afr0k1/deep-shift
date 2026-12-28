extends SceneTree
const Art:=preload("res://game/visual/cavern_art.gd")
const Save:=preload("res://game/mission_save.gd")
const Shore:=preload("res://game/shore_ground.gd")
func _initialize():
	var art:=Art.new();var count:=0
	var flat=art.tile_with_neighbors("floor",2,0)
	for grade in [1,2]:
		var ground=art.tile_with_neighbors("floor",2,0,1,false,0,0,Vector2i.ZERO,grade)
		assert(ground.mesh!=flat.mesh and ground.get_meta("shore_grade")==grade)
		var a:PackedVector3Array=ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		assert(a.size()==Shore.N*Shore.N*6)
		for k in range(0,a.size(),3):
			var p:Vector3=.28*a[k]+.30*a[k+1]+.42*a[k+2]
			var h=Shore.height(grade,Vector2(p.x,p.z));assert(absf(h-p.y)<.00001,str([grade,k,h,p,a[k],a[k+1],a[k+2]]))
			var eye:=p+Vector3(.32,1.3,-.17);var q=Shore.hit(grade,eye,eye.direction_to(p))
			assert(q!=null and q.distance_to(p)<.00001);count+=1
		for i in 11:
			for e in [Vector2(-.5,float(i)/10.-.5),Vector2(.5,float(i)/10.-.5),Vector2(float(i)/10.-.5,-.5),Vector2(float(i)/10.-.5,.5)]:assert(is_zero_approx(Shore.height(grade,e)))
		ground.free()
	assert(Shore.height(0,Vector2.ZERO)==0.);flat.free()
	var legacy:=Save.read_slot("res://tests/fixtures/pre_uneven_shore_m19.rrs")
	assert(not legacy.is_empty() and not legacy.state.resource_priority.has("uneven_shore"))
	var opted:Dictionary=legacy.duplicate(true);opted.state.resource_priority["uneven_shore"]=true
	assert(not Save._prepare(opted).is_empty())
	var c:Vector2i=Shore.CELLS[0]
	for bad in ["type","coast","footing","occupied","unfinished","mission"]:
		var slot:Dictionary=opted.duplicate(true)
		match bad:
			"type":slot.state.resource_priority.uneven_shore=1
			"coast":slot.state.cells[c+Vector2i.LEFT]="floor"
			"footing":slot.state.cells[c]="rubble"
			"occupied":slot.state.structures[c]=slot.state.structures[slot.state.base].duplicate(true)
			"unfinished":slot.state.construction_sites[c]={"kind":"tool_store","field_store_front":Vector2i.DOWN,"ore":0,"crystals":0,"total":1,"delivered":0}
			"mission":slot.mission_id="m11"
		assert(Save._prepare(slot).is_empty(),bad)
	print("SHORE_SCHEMA_OK 6 impossible shoreline variants rejected, genuine old state still reads")
	print("SHORE_GROUND_64_TRIANGLES_OK mesh barycentric samples, slanted sightlines, 88 joined perimeter samples, ordinary floor untouched: ",count)
	quit()
