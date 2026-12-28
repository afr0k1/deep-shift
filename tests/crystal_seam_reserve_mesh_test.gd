extends SceneTree
# Geometry-only tests. Full veins and the opaque mineral host stay identical;
# partial reserves remove pieces without changing the surviving vertices.
const Cavern=preload("res://game/visual/cavern_art.gd")
const Collapse=preload("res://game/visual/collapse_fx.gd")
const Classic=preload("res://game/visual/classic_energy_crystal_art.gd")
func subset(parent:Array,child:Array)->bool:
	var p:PackedVector3Array=parent[Mesh.ARRAY_VERTEX];var q:PackedVector3Array=child[Mesh.ARRAY_VERTEX]
	var pn:PackedVector3Array=parent[Mesh.ARRAY_NORMAL];var qn:PackedVector3Array=child[Mesh.ARRAY_NORMAL]
	var pc:PackedColorArray=parent[Mesh.ARRAY_COLOR];var qc:PackedColorArray=child[Mesh.ARRAY_COLOR]
	if q.is_empty() or q.size()>=p.size():return false
	var i:=0
	for j in q.size():
		while i<p.size() and (p[i]!=q[j] or pn[i]!=qn[j] or pc[i]!=qc[j]):i+=1
		if i>=p.size():return false
		i+=1
	return true
# Crystal clipped crown centres are actual cap triangle vertices (not
# generic green matrix streaks). Count distinct side crowns before/after
# each reserve; top pair stays separately tested by triangle subset.
func side_crowns(mesh:ArrayMesh,outward:Vector3)->Dictionary:
	var a:=mesh.surface_get_arrays(2)
	var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var result:Dictionary={}
	for k in range(0,verts.size(),3):
		var color:=colors[k].to_html(false)
		if color not in ["ade75c","8ecd43"]:continue
		var point:=verts[k]
		if point.y>.83 or point.y<.10 or point.dot(outward)<.20:continue
		result[point]=true
	return result
func _initialize():call_deferred("_test")
func _test():
	var art:=Cavern.new()
	var cases:=0
	var open_faces:=0;var final_reductions:=0;var final_visible:=0;var total_crowns:=[0,0,0,0]
	for mask:int in [0,1,3,7,15]:
		for seed:int in range(9):
			var ordinary:=art.tile_with_neighbors("crystal",seed,mask) as MeshInstance3D
			var complete:=art.tile_with_neighbors("crystal",seed,mask,1,false,4) as MeshInstance3D
			assert(complete.mesh==ordinary.mesh and complete.get_meta("staged_crystal_units")==4 and not ordinary.has_meta("staged_crystal_units"))
			var old:Array=ordinary.mesh.surface_get_arrays(2)
			var before_faces:Array=[]
			for d:int in 4:
				if (mask&(1<<d))==0:
					var f:=side_crowns(ordinary.mesh,Cavern.AXES[d]);before_faces.append(f);total_crowns[0]+=f.size();open_faces+=1
				else:before_faces.append({})
			for left:int in [3,2,1]:
				var node:=art.tile_with_neighbors("crystal",seed,mask,1,false,left) as MeshInstance3D
				var copy:=art.tile_with_neighbors("crystal",seed+9,mask,1,false,left) as MeshInstance3D
				assert(node.mesh==copy.mesh and node.mesh.get_surface_count()==3 and node.get_meta("staged_crystal_units")==left)
				assert(node.get_meta("pick_height")==ordinary.get_meta("pick_height"))
				for surf in [0,1]:assert(node.mesh.surface_get_arrays(surf)==ordinary.mesh.surface_get_arrays(surf))
				var next:Array=node.mesh.surface_get_arrays(2)
				assert(subset(old,next),"reserve removes original triangle groups, no new/repositioned material")
				for point:Vector3 in next[Mesh.ARRAY_VERTEX]:assert(absf(point.x)<.501 and absf(point.z)<.501)
				for d:int in 4:
					if (mask&(1<<d))!=0:continue
					var crowns:=side_crowns(node.mesh,Cavern.AXES[d])
					assert(crowns.keys().all(func(k):return before_faces[d].has(k)))
					total_crowns[4-left]+=crowns.size()
					if left==1:
						if crowns.size()<before_faces[d].size():final_reductions+=1
						if crowns.size()>0:final_visible+=1
					before_faces[d]=crowns
				old=next;node.free();copy.free();cases+=1
			var ore:=art.tile_with_neighbors("ore",seed,mask) as MeshInstance3D
			var control:=art.tile_with_neighbors("ore",seed,mask,1,false,3) as MeshInstance3D
			assert(ore.mesh==control.mesh and not control.has_meta("staged_crystal_units"))
			ore.free();control.free();ordinary.free();complete.free()
	print("SIDE_CROWN_DISTRIBUTION ",total_crowns," open_faces=",open_faces," final_facet_reductions=",final_reductions," final_visible_faces=",final_visible)
	assert(total_crowns[0]>total_crowns[1] and total_crowns[1]>total_crowns[2] and total_crowns[2]>total_crowns[3] and final_reductions>open_faces/2 and final_visible>open_faces/2)
	var fx:=Collapse.new()
	var from:=Vector3(0,.82,0);var to:=Vector3(1,.1,0)
	var rock:=fx.burst(from,to,501,"seam","wall");var crystal:=fx.burst(from,to,501,"seam","crystal")
	root.add_child(rock);root.add_child(crystal)
	var rm:Dictionary=rock.get_meta("motion");var cm:Dictionary=crystal.get_meta("motion")
	assert(rm.bits.size()==10 and cm.bits.size()==10 and rm.plumes.size()==cm.plumes.size())
	var shards:=0
	for i in rm.bits.size():
		var a:Dictionary=rm.bits[i];var b:Dictionary=cm.bits[i]
		for k in ["start","end","delay","fall","spin","size","angle","hop","major"]:assert(a[k]==b[k])
		if str(b.node.name).begins_with("CrystalShard"):
			shards+=1
			assert(b.node.material_override==null and b.node.mesh.get_surface_count()==5)
			for surface in b.node.mesh.get_surface_count():
				var material:StandardMaterial3D=b.node.mesh.surface_get_material(surface)
				assert(material.albedo_color.to_html(false)==Classic.LIVE[surface] and material.emission_enabled)
		else:assert(a.node.mesh==b.node.mesh and a.node.material_override==b.node.material_override)
	assert(shards==4)
	fx.pose(rock,.55,Vector3(0,5,8));fx.pose(crystal,.55,Vector3(0,5,8))
	for i in rm.bits.size():assert(rm.bits[i].node.transform==cm.bits[i].node.transform and rm.bits[i].node.visible==cm.bits[i].node.visible)
	fx.pose(crystal,Collapse.LIFETIME,Vector3(0,5,8))
	assert(cm.bits.all(func(bit):return not bit.node.visible))
	rock.free();crystal.free()
	print("CRYSTAL_SEAM_RESERVE_MESH_OK ",cases," partial variants, nested stable facets & unchanged host/pick, ordinary stone unchanged, four tiny green faceted yield fragments");quit()
