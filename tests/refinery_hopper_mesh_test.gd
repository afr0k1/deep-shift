extends SceneTree
const Art=preload("res://game/visual/industrial_art.gd")
func _initialize():call_deferred("go")
func triangle_map(mesh:Mesh,basis:Transform3D,counts:Dictionary)->int:
	var count:=0
	for s in mesh.get_surface_count():
		var arr:Array=mesh.surface_get_arrays(s)
		var positions:PackedVector3Array=arr[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL];var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV];var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():idx=PackedInt32Array(range(positions.size()))
		for k in range(0,idx.size(),3):
			var values:=PackedInt32Array()
			for i in [idx[k],idx[k+1],idx[k+2]]:
				var p:Vector3=basis*positions[i];var n:Vector3=(basis.basis*normals[i]).normalized()
				for j in [p.x,p.y,p.z,n.x,n.y,n.z,uv[i].x,uv[i].y]:values.append(roundi(j*10000.))
			var h:=hash(values);counts[h]=int(counts.get(h,0))+1;count+=1
	return count
func go():
	var artist=Art.new()
	var fixture:=ConfigFile.new();var baseline:bool="baseline" in OS.get_cmdline_user_args()
	if not baseline:assert(fixture.load("user://refinery-mesh-reference.cfg")==OK)
	for kind in ["ore_refinery","ore_refinery_expanded"]:
		var resource:PackedScene=load(Art.BLENDER_MODELS[kind]);var raw:Node3D=resource.instantiate()
		var source_count:Dictionary={};var total:=0
		for part:MeshInstance3D in raw.find_children("*","MeshInstance3D",true,false):total+=triangle_map(part.mesh,part.transform,source_count)
		for power in [true,false]:
			var model:MeshInstance3D=artist.building(kind,power)
			var key:=str(power);var actual:Dictionary={};var fixed:=triangle_map(model.mesh,Transform3D.IDENTITY,actual)
			if baseline:
				assert(fixed==total and model.get_node_or_null("RefineryHopper")==null)
				fixture.set_value(kind,key,actual);fixture.set_value(kind,key+"-aabb",model.mesh.get_aabb());model.free();continue
			var pivot:Node3D=model.get_node("RefineryHopper");var hopper:MeshInstance3D=pivot.get_node("HopperMesh")
			var movable:=triangle_map(hopper.mesh,pivot.transform*hopper.transform,actual)
			var previous:Dictionary=fixture.get_value(kind,key)
			assert(movable==476 and fixed+movable==total and actual==previous,str([kind,power,total,fixed,movable,actual.keys().filter(func(k):return actual[k]!=previous.get(k,0)).size()]))
			var bounds:=model.mesh.get_aabb().merge(hopper.mesh.get_aabb());var old_bounds:AABB=fixture.get_value(kind,key+"-aabb")
			assert(bounds.size.is_equal_approx(model.get_meta("pick_extents")) and bounds.is_equal_approx(old_bounds))
			pivot.rotation.x=-.12
			var active_bound:AABB=(pivot.transform*hopper.transform)*hopper.mesh.get_aabb()
			assert(bounds.encloses(active_bound),str([bounds,active_bound]))
			model.free();print("REFINERY_HOPPER_MESH_OK ",kind," power=",power," body=",fixed," hopper=",movable," previous baked triangle multiset, normals, UVs, rest and active bounds")
		raw.free()
	if baseline:
		assert(fixture.save("user://refinery-mesh-reference.cfg")==OK);print("REFINERY_HOPPER_BASELINE_MESH captured preceding exact packed geometry")
	quit()
