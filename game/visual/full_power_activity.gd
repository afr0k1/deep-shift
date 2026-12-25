extends Node3D
## Operational cues on the authored L-shaped station. All motion is sampled
## from the simulation clock, never TIME or an independently running process.
## The original manual establishes extraction, not the modern cue's timing.
const BUS: Array[Vector3] = [Vector3(-.70,.19,-.22),Vector3(-.58,.15,-.27),Vector3(-.42,.15,-.27),Vector3(-.31,.17,-.19)]
const PERIOD:=2.8
static var _bus_mesh:TorusMesh
static var _head_mesh:TorusMesh
var bank:StandardMaterial3D
var cyan:StandardMaterial3D
var bank_base:=1.0
var cyan_base:=1.0
var _phase_offset:=0.0
var rings:Array[MeshInstance3D]=[]
var head:MeshInstance3D
var powered:=false
var phase:=0.0

func setup(model:MeshInstance3D,cell:Vector2i)->void:
	name="FullPowerActivity"
	_phase_offset=float(posmod(cell.x*37+cell.y*73,97))/97.
	# Imported surfaces are shared between station instances. The override
	# has to be private, otherwise one dark station would change every bank.
	for i in model.mesh.get_surface_count():
		var source:=model.mesh.surface_get_material(i) as StandardMaterial3D
		if source==null or source.resource_name not in ["CrystalFeed","LampCyan"]:continue
		var copy:=source.duplicate() as StandardMaterial3D
		model.set_surface_override_material(i,copy)
		if source.resource_name=="CrystalFeed":
			bank=copy;bank_base=source.emission_energy_multiplier
		else:
			cyan=copy;cyan_base=source.emission_energy_multiplier
	if _bus_mesh==null:
		_bus_mesh=TorusMesh.new();_bus_mesh.inner_radius=.028;_bus_mesh.outer_radius=.037
		_bus_mesh.rings=16;_bus_mesh.ring_segments=8
		_head_mesh=TorusMesh.new();_head_mesh.inner_radius=.059;_head_mesh.outer_radius=.073
		_head_mesh.rings=24;_head_mesh.ring_segments=8
	for i in 2:
		var ring:=_glow_ring("BusPulse%d"%i,_bus_mesh)
		rings.append(ring)
	head=_glow_ring("ExtractorField",_head_mesh)
	head.position=Vector3(0,1.14,-.045)
	hide()

func _glow_ring(label:String,mesh:Mesh)->MeshInstance3D:
	var ring:=MeshInstance3D.new();ring.name=label;ring.mesh=mesh
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(.42,.91,.26,0.)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	ring.material_override=mat
	add_child(ring)
	return ring

func _bus_sample(t:float)->Array:
	var segment:=clampi(floori(t*3.),0,2)
	var fraction:=t*3.-segment
	return [BUS[segment].lerp(BUS[segment+1],fraction),(BUS[segment+1]-BUS[segment]).normalized()]

func pose(clock:float,active:bool)->void:
	powered=active;visible=active
	phase=fposmod(clock/PERIOD+_phase_offset,1.)
	if bank!=null:
		bank.emission_enabled=active
		bank.emission_energy_multiplier=bank_base*(.84+.42*pow(.5+.5*cos(TAU*phase),2.)) if active else 0.
	if cyan!=null:
		cyan.emission_enabled=active
		cyan.emission_energy_multiplier=cyan_base*(.66+.34*pow(.5+.5*cos(TAU*(phase-.22)),2.)) if active else 0.
	if not active:return
	for i in rings.size():
		var t:=fposmod(phase*1.35+float(i)*.5,1.)
		var sample:=_bus_sample(t);var ring:=rings[i]
		ring.position=sample[0]
		ring.basis=Basis(Quaternion(Vector3.UP,sample[1]))
		(ring.material_override as StandardMaterial3D).albedo_color.a=.42*pow(sin(PI*t),.8)
	var pulse:=pow(.5+.5*cos(TAU*(phase-.48)),1.6)
	head.position.y=1.135+.055*pulse
	head.scale=Vector3.ONE*(.92+.10*pulse)
	(head.material_override as StandardMaterial3D).albedo_color.a=.10+.24*pulse
