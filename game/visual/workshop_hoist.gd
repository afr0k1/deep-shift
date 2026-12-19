extends Node3D
## Two independent steel link chains and a magnetic pickup, matching the
## retail Windows crane silhouette. Motion follows real service progress.
var chains:Array[MeshInstance3D]=[]
var magnet:Node3D
var service_light:OmniLight3D
var held:Node3D
var held_kind:=""
const TOP:=1.055
const SPACING:=.033

func setup()->void:
	name="WorkshopHoist"
	var steel:=StandardMaterial3D.new()
	steel.albedo_color=Color("#654b35")
	steel.metallic=.78
	steel.roughness=.43
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color("#323b3f")
	dark.metallic=.68
	dark.roughness=.32
	var rim:=StandardMaterial3D.new()
	rim.albedo_color=Color("#77848a")
	rim.metallic=.7
	var link:=TorusMesh.new()
	link.inner_radius=.010
	link.outer_radius=.021
	link.rings=16
	link.ring_segments=10
	for side in [-1,1]:
		for i in 15:
			var segment:=MeshInstance3D.new()
			segment.mesh=link
			segment.material_override=steel
			segment.rotation=Vector3(PI*.5,float(i%2)*PI*.5,0)
			segment.scale=Vector3(.83,1,1.20)
			segment.position=Vector3(1,TOP-i*SPACING,side*.074)
			add_child(segment)
			chains.append(segment)
	magnet=Node3D.new()
	magnet.name="PickupMagnet"
	add_child(magnet)
	var foot:=CylinderMesh.new()
	foot.top_radius=.064
	foot.bottom_radius=.085
	foot.height=.042
	foot.radial_segments=8
	var end:=MeshInstance3D.new()
	end.mesh=foot
	end.material_override=rim
	magnet.add_child(end)
	var body:=BoxMesh.new()
	body.size=Vector3(.109,.044,.154)
	var head:=MeshInstance3D.new()
	head.mesh=body
	head.material_override=dark
	head.position.y=.031
	magnet.add_child(head)
	service_light=OmniLight3D.new()
	service_light.light_color=Color("#ffe6a3")
	service_light.omni_range=.78
	service_light.omni_attenuation=1.2
	service_light.shadow_enabled=false
	add_child(service_light)
	pose(0.0,false,false)

# Workshop-fitting prop; not the machine's installed upgrade, which is
# still awarded solely by the paid simulation job when it completes.
func show_drill_part(kind:String,source:Node3D,bounds:AABB,progress:float)->void:
	if kind.is_empty() or source==null or not bounds.has_volume():
		if held!=null:held.hide()
		return
	if held==null or kind!=held_kind:
		if held!=null:
			magnet.remove_child(held)
			held.queue_free()
		held=source.duplicate() as Node3D
		held.name="SuspendedEngineKit" if kind in ["chrome_engine","digger_engine","truck_engine","hover_engine","dozer_engine"] else "SuspendedScannerKit" if kind=="digger_scanner" else "SuspendedCargoKit" if kind=="dozer_cargo" else "SuspendedDrillKit"
		magnet.add_child(held)
		var fit:=.32/maxf(.001,maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z)))
		held.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*fit),-bounds.get_center()*fit-Vector3(0,bounds.size.y*fit*.5+.026,0))
		held_kind=kind
	held.visible=progress<.79

func pose(progress:float,working:bool,powered:bool)->void:
	var drop:=.13
	if working:
		# Ease down, hold for the actual fitting, retract at the end.
		drop+=.35*minf(smoothstep(0.0,.22,progress),1.0-smoothstep(.78,1.0,progress))
	for i in chains.size():
		var offset:=float(i%15)*SPACING
		chains[i].visible=offset<drop
	magnet.position=Vector3(1,TOP-drop-.012,0)
	service_light.position=magnet.position-Vector3(0,.18,0)
	service_light.visible=working and powered
	service_light.light_energy=.34
