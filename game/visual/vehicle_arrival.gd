extends Node3D
## A short, simulation-clock driven landing sweep. This is independently
## authored; the retail vehicle-specific teleport scenes establish the
## separate action, not the exact light choreography or duration.
const DURATION:=.88
var band:Node3D
var feet_light:Node3D
var lamp:OmniLight3D
var stripe:StandardMaterial3D
var base_mat:StandardMaterial3D
var ray_mat:StandardMaterial3D
var rays:Array[MeshInstance3D]=[]
var half_width:float
var half_length:float
var height:float

func setup(bounds:AABB,scale_:Vector3)->void:
	name="VehicleMaterialization"
	half_width=clampf(bounds.size.x*scale_.x*.5+.08,.27,.87)
	half_length=clampf(bounds.size.z*scale_.z*.5+.08,.36,1.30)
	height=clampf(bounds.size.y*scale_.y,.4,1.45)
	stripe=_glow(Color(.32,.89,.98,.85),1.3)
	base_mat=_glow(Color(.11,.72,.82,.6),.85)
	ray_mat=_glow(Color(.10,.56,.67,.23),.65)
	band=Node3D.new();band.name="ScanBand";add_child(band)
	feet_light=Node3D.new();feet_light.name="DeckPulse";add_child(feet_light)
	for sign_ in [-1,1]:
		var sign:float=sign_
		_strip(band,Vector3(0,0,sign*half_length),Vector3(2.*half_width,.024,.024),stripe)
		_strip(band,Vector3(sign*half_width,0,0),Vector3(.024,.024,2.*half_length),stripe)
		# Short corner accents echo the two real portal transmitters.
		for z in [-1,1]:
			var at:=Vector3(sign*half_width,.045,float(z)*half_length)
			_strip(feet_light,at,Vector3(.075,.020,.20),base_mat)
			_strip(feet_light,at,Vector3(.20,.020,.075),base_mat)
			rays.append(_strip(self,Vector3(at.x,.5,at.z),Vector3(.018,1.,.018),ray_mat))
	lamp=OmniLight3D.new()
	lamp.light_color=Color("#72e5f5")
	lamp.omni_range=2.1
	lamp.shadow_enabled=false
	add_child(lamp)
	pose(0.0)

func _glow(color:Color,intensity:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color=color
	m.emission_enabled=true
	m.emission=color
	m.emission_energy_multiplier=intensity
	return m

func _strip(root:Node3D,at:Vector3,extent:Vector3,mat:StandardMaterial3D)->MeshInstance3D:
	var part:=MeshInstance3D.new()
	var box:=BoxMesh.new();box.size=extent
	part.mesh=box;part.material_override=mat;part.position=at
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	return part

func pose(progress:float)->void:
	var t:=clampf(progress,0.,1.)
	var pulse:=smoothstep(0.,.16,t)*(1.-smoothstep(.59,1.,t))
	band.position.y=lerpf(height+.30,.045,smoothstep(.04,.77,t))
	stripe.albedo_color.a=.12+.80*pulse
	base_mat.albedo_color.a=.08+.67*pulse
	ray_mat.albedo_color.a=.03+.24*pulse
	for ray in rays:
		ray.position.y=band.position.y*.5
		ray.scale.y=maxf(.02,band.position.y)
	feet_light.scale=Vector3.ONE*(1.+.07*sin(PI*t))
	lamp.position.y=band.position.y
	lamp.light_energy=.48*pulse
