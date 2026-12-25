extends RefCounted

## Own Blender model: open rectangular bay, separated pylons and flexible loops.
## Compact legacy pad remains available for old saves; new pad spans two blocks.
const Industrial := preload("res://game/visual/industrial_art.gd")
const Y := Vector3.UP
var _geo := Industrial.new()
var _rotor: ArrayMesh
class TransitRing extends Node3D:
	# Keep the authored .83 rad per real second at normal game pace.
	const ANGULAR_PER_SIM_SECOND:=.83/.8
	func pose(seconds:float,site:Vector2i)->void:
		rotation.y=fposmod(maxf(0.,seconds)*ANGULAR_PER_SIM_SECOND+TAU*posmod(site.x*19+site.y*37,23)/23.,TAU)

func create(powered: bool, level: int = 1, expanded := false) -> Node3D:
	var root := Node3D.new()
	root.name = "SuperTeleport"
	root.set_meta("pick_extents",Vector3(1.944 if expanded else .972,.89,.939))
	root.add_child(_part("HeavyLoadingPlatform",_geo._blender("super_teleport_expanded" if expanded else "super_teleport",powered,level)))
	if powered:
		if _rotor == null:
			if _geo.mats.is_empty(): _geo._materials()
			for i in 4:
				_arc(5,.073,.080,i*TAU/4+.14,.65,0.0,12)
			_rotor = ArrayMesh.new()
			for st in _geo.buckets.values():
				st.index()
				st.commit(_rotor)
			_geo.buckets.clear()
		var rotor := TransitRing.new()
		rotor.name = "TransitRing"
		rotor.position = Vector3(0,.151,-.095)
		rotor.add_child(_part("CalibrationBands",_rotor))
		root.add_child(rotor)
	return root

func _part(label_text: String, mesh: Mesh) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label_text
	item.mesh = mesh
	return item

func _arc(material: int, inside: float, outside: float, start: float, length: float, y: float, cuts: int) -> void:
	for i in cuts:
		var a := Vector3(cos(start+i*length/cuts),0,sin(start+i*length/cuts))
		var b := Vector3(cos(start+(i+1)*length/cuts),0,sin(start+(i+1)*length/cuts))
		_geo._face(material,a*inside+Y*y,a*outside+Y*y,b*outside+Y*y,b*inside+Y*y,Y)
