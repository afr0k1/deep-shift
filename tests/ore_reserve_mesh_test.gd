extends "res://tests/crystal_seam_reserve_mesh_test.gd"
func _test():
	var art:=Cavern.new();var cases:=0;var face_rows:=[0,0,0,0];var visible_last:=0;var open_faces:=0
	var peaks:=[0,0,0,0]
	for seed in 9:
		for mask in 16:
			var full:=art.tile_with_neighbors("ore",seed,mask) as MeshInstance3D
			var initial:=art.tile_with_neighbors("ore",seed,mask,1,false,0,4) as MeshInstance3D
			assert(full.mesh==initial.mesh and initial.get_meta("staged_ore_units")==4 and not full.has_meta("staged_ore_units"))
			var previous:Array=full.mesh.surface_get_arrays(2);var base:float=full.get_meta("pick_height")
			for left in [4,3,2,1]:
				var node:=art.tile_with_neighbors("ore",seed,mask,1,false,0,left) as MeshInstance3D
				var copy:=art.tile_with_neighbors("ore",seed,mask,1,false,0,left) as MeshInstance3D
				assert(node.mesh==copy.mesh and node.get_meta("staged_ore_units")==left and not node.has_meta("staged_crystal_units") and node.get_meta("pick_height")==base)
				assert(node.mesh.surface_get_arrays(0)==full.mesh.surface_get_arrays(0) and node.mesh.surface_get_arrays(1)==full.mesh.surface_get_arrays(1))
				var arr:Array=node.mesh.surface_get_arrays(2);var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
				if left<4:assert(subset(previous,arr),str([seed,mask,left]));cases+=1
				previous=arr;var total:int=(node.mesh.surface_get_array_len(0)+node.mesh.surface_get_array_len(1)+verts.size())/3
				peaks[4-left]=maxi(peaks[4-left],total);assert(total<3000)
				for d in 4:
					if (mask&(1<<d))!=0:continue
					var points:=0
					for j in range(0,verts.size(),3):
						var center:Vector3=(verts[j]+verts[j+1]+verts[j+2])/3.
						if center.y>.08 and center.y<.8 and center.dot(Cavern.AXES[d])>.25:points+=1
					face_rows[4-left]+=points
					if left==1:
						open_faces+=1
						if points>0:visible_last+=1
				node.free();copy.free()
			full.free();initial.free()
	assert(cases==432 and face_rows[0]>face_rows[1] and face_rows[1]>face_rows[2] and face_rows[2]>face_rows[3] and visible_last>open_faces/2)
	print("ORE_RESERVE_MESH_OK nested variants=",cases," exposed mineral triangles=",face_rows," last visible faces=",visible_last,"/",open_faces," triangle peaks=",peaks);quit()
