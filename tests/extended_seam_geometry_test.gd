extends SceneTree
## Headless geometry only. Full/reserve matrix plus directional variants.
## Exit nonzero on every detected issue; no raster or frame-rate claim.
const Art=preload("res://game/visual/cavern_art.gd")
const EXPECTED_CASES=1584
const EXPECTED_FULL=288
const LIMIT=3000
const BOUND=.501

var failure_count:=0
var failures:Array=[]
var peaks:Dictionary={}
var picks:Dictionary={}
var footprint:Dictionary={}
var duplicates:=0
var degenerates:=0
var cases:=0
var full_cases:=0

func bad(e:Array)->void:
	failure_count+=1
	if failures.size()<12:failures.append(e)

func triangle_key(a:Vector3,b:Vector3,c:Vector3)->Array[Vector3]:
	var key:Array[Vector3]=[a,b,c]
	key.sort_custom(func(x,y):return x.x<y.x if x.x!=y.x else x.y<y.y if x.y!=y.y else x.z<y.z)
	return key

func inspect_triangles(pts:PackedVector3Array,label:String,surf:int,check_dupes:bool)->void:
	if pts.is_empty() or pts.size()%3!=0:
		bad([label,"empty/invalid triangle array",surf]);return
	var seen:Dictionary={}
	var kind:String=label.get_slice("/",0)
	var max_extent:float=footprint.get(kind,0.)
	for k in range(0,pts.size(),3):
		var a:=pts[k];var b:=pts[k+1];var c:=pts[k+2]
		if not a.is_finite() or not b.is_finite() or not c.is_finite():
			bad([label,"nonfinite",surf,k]);continue
		var extent:=maxf(maxf(absf(a.x),absf(a.z)),maxf(maxf(absf(b.x),absf(b.z)),maxf(absf(c.x),absf(c.z))))
		max_extent=maxf(max_extent,extent)
		if extent>BOUND:bad([label,"footprint",surf,k,extent])
		if (b-a).cross(c-a).length_squared()<1e-18:
			degenerates+=1;bad([label,"degenerate",surf,k])
		if check_dupes:
			# Full exact vertex key (including engine equality on a hash
			# collision); order-independent, no fuzzy tolerance or dedup edit.
			var key:=triangle_key(a,b,c)
			if seen.has(key):
				duplicates+=1;bad([label,"duplicate triangle",surf,k])
			else:seen[key]=true
	footprint[kind]=max_extent

func inspect(n:MeshInstance3D,label:String,check_dupes:bool)->void:
	cases+=1
	if check_dupes:full_cases+=1
	if n==null or n.mesh==null or n.mesh.get_surface_count()!=3:
		bad([label,"missing three-surface mesh"]);return
	var count:=0
	var h:float=n.get_meta("pick_height",-1.)
	var peak:=n.get_aabb().end.y
	if not is_finite(h) or h<=0. or h>peak+.001 or not n.get_aabb().has_volume():bad([label,"pick/AABB",h,peak])
	var kind:String=label.get_slice("/",0)
	var limits:Array=picks.get(kind,[99.,0.])
	picks[kind]=[minf(limits[0],h),maxf(limits[1],h)]
	for surf in n.mesh.get_surface_count():
		var arrays:Array=n.mesh.surface_get_arrays(surf)
		var pts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		# CavernArt emits unindexed triangles. Do not silently undercount
		# a change to indexed geometry or treat a new index format as vertices.
		if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty():bad([label,"unexpected indexed triangle geometry",surf])
		count+=int(pts.size()/3.)
		inspect_triangles(pts,label,surf,check_dupes)
	peaks[kind]=maxi(peaks.get(kind,0),count)
	if count>=LIMIT:bad([label,"budget",count])

func usable(n:MeshInstance3D,label:String)->bool:
	if n==null or n.mesh==null or n.mesh.get_surface_count()!=3:
		bad([label,"missing geometry"]);return false
	return true

func _initialize()->void:
	# Negative contract exercises the exact same duplicate detector, with
	# swapped winding and no production geometry change. Expected exit is 1.
	if "negative-duplicate" in OS.get_cmdline_user_args():
		var a:=Vector3(0,.1,0);var b:=Vector3(.2,.1,0);var c:=Vector3(0,.1,.2)
		inspect_triangles(PackedVector3Array([a,b,c,c,b,a]),"negative/duplicate",0,true)
		print("SEAM_GEOMETRY_NEGATIVE duplicate=",duplicates," failures=",failure_count)
		quit(1 if failure_count>0 else 0);return
	for mask in 16:
		# Bound cache lifetime per mask while retaining all pairs being tested.
		var art:=Art.new()
		for seed in 9:
			for kind in ["ore","crystal"]:
				var tag:="%s/%d/%d"%[kind,mask,seed]
				var full=art.tile_with_neighbors(kind,seed,mask) as MeshInstance3D
				var full4=art.tile_with_neighbors(kind,seed+9,mask,1,false,4 if kind=="crystal" else 0,4 if kind=="ore" else 0) as MeshInstance3D
				if not usable(full,tag) or not usable(full4,tag):
					if full:full.free()
					if full4:full4.free()
					continue
				if full.mesh!=full4.mesh:bad([tag,"full reserve seed cache"])
				inspect(full,tag+"/full",true)
				var last_count=full.mesh.surface_get_array_len(2)
				for units in [3,2,1]:
					var label:="%s/%d"%[tag,units]
					var partial=art.tile_with_neighbors(kind,seed,mask,1,false,units if kind=="crystal" else 0,units if kind=="ore" else 0) as MeshInstance3D
					var copy=art.tile_with_neighbors(kind,seed+9,mask,1,false,units if kind=="crystal" else 0,units if kind=="ore" else 0) as MeshInstance3D
					if not usable(partial,label) or not usable(copy,label):
						if partial:partial.free()
						if copy:copy.free()
						continue
					if partial.mesh!=copy.mesh or partial.get_meta("pick_height",-1.)!=full.get_meta("pick_height",-1.) or partial.mesh.surface_get_arrays(0)!=full.mesh.surface_get_arrays(0) or partial.mesh.surface_get_arrays(1)!=full.mesh.surface_get_arrays(1) or partial.mesh.surface_get_array_len(2)>=last_count:bad([label,"reserve/host/cache"])
					last_count=partial.mesh.surface_get_array_len(2)
					inspect(partial,label,false)
					if kind=="crystal" and mask in [0,5,10,15]:
						for axis in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
							var cut_label:="cut/%d/%d/%d/%s"%[mask,seed,units,axis]
							var cut=art.tile_with_neighbors(kind,seed,mask,1,false,units,0,axis) as MeshInstance3D
							var again=art.tile_with_neighbors(kind,seed+9,mask,1,false,units,0,axis) as MeshInstance3D
							if not usable(cut,cut_label) or not usable(again,cut_label):
								if cut:cut.free()
								if again:again.free()
								continue
							if cut.mesh!=again.mesh or cut.get_meta("cut_face",Vector2i.ZERO)!=axis or cut.mesh.surface_get_arrays(0)!=partial.mesh.surface_get_arrays(0):bad([cut_label,"directional cache/floor"])
							for surf in [1,2]:
								var start:PackedVector3Array=partial.mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]
								var end:PackedVector3Array=cut.mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]
								if start.size()!=end.size():
									bad([cut_label,"directional topology",surf]);continue
								for i in start.size():
									if start[i].x!=end[i].x or start[i].z!=end[i].z or end[i].y>start[i].y+.00001:
										bad([cut_label,"direction moved vertex",surf,i]);break
							inspect(cut,cut_label,false)
							cut.free();again.free()
					partial.free();copy.free()
				full.free();full4.free()
	if cases!=EXPECTED_CASES or full_cases!=EXPECTED_FULL:bad(["matrix coverage",cases,full_cases])
	print("EXTENDED_SEAM_GEOMETRY cases=",cases," full duplicate coverage=",full_cases," peaks=",peaks," XZ max extent=",footprint," pick ranges=",picks," exact duplicates=",duplicates," degenerates=",degenerates," failures=",failure_count)
	if failure_count>0:
		printerr("EXTENDED_SEAM_GEOMETRY_FAIL first=",failures);quit(1)
	else:
		print("EXTENDED_SEAM_GEOMETRY_OK all 1584 cases within original strict budget");quit(0)
