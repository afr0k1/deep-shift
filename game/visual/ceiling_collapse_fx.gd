extends RefCounted
## Decorative ceiling-only cave-in. No terrain, navigation or fog side effects.
## Caller owns the returned nodes, visibility under fog, and deletion.

const DUST := preload("res://game/visual/collapse_dust.gdshader")
const BURST_DURATION := 1.95
const IMPACT_TIME := 0.34

var _random := RandomNumberGenerator.new()
var _chunks: Array[Mesh] = []
var _dust_quad := QuadMesh.new()
var _dust_template := ShaderMaterial.new()

func _init() -> void:
	_dust_template.shader = DUST

func _piece(parent: Node3D,mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _prime() -> void:
	if not _chunks.is_empty(): return
	_random.seed = 288401
	for k in 6:
		var surf := SurfaceTool.new()
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(["63564a","7c6f60","4e4c4a","706253","534e4d","997f62"][k])
		mat.vertex_color_use_as_albedo = true
		mat.roughness = .91
		mat.metallic_specular = .17
		surf.set_material(mat)
		var rings: Array[PackedVector3Array] = []
		var sides := 5+k%3
		for row in 4:
			var layer := PackedVector3Array()
			for i in sides:
				var a := TAU*float(i)/float(sides)+_random.randf_range(-.24,.24)
				var ridge := [.52,.99,.97,.55][row] as float
				var y := (float(row)/3.-.5)*.87+_random.randf_range(-.12,.12)
				var r := _random.randf_range(.33,.51)*ridge
				layer.append(Vector3(cos(a)*r+.13*y,y,sin(a)*r))
			rings.append(layer)
		for row in 3:
			for i in sides:
				var j := (i+1)%sides
				_facet(surf,rings[row][i],rings[row][j],rings[row+1][j])
				_facet(surf,rings[row][i],rings[row+1][j],rings[row+1][i])
		for i in sides:
			_facet(surf,Vector3(.09,.49,-.05),rings[3][i],rings[3][(i+1)%sides])
			_facet(surf,Vector3(.02,-.52,.04),rings[0][(i+1)%sides],rings[0][i])
		_chunks.append(surf.commit())

func _facet(surf: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var n := (c-a).cross(b-a).normalized()
	var color := Color.WHITE.darkened(_random.randf_range(.03,.29))
	for pt in [a,b,c]:
		surf.set_color(color)
		surf.set_normal(n)
		surf.add_vertex(pt)

func warning() -> Node3D:
	_prime()
	var root := Node3D.new()
	root.name = "CeilingGrit"
	for i in 16:
		var chip := _piece(root,_chunks[i%_chunks.size()])
		chip.hide()
	root.set_meta("power",0.)
	return root

## remaining is time in seconds until failure; controls warning intensity.
func pose_warning(node: Node3D,now: float,remaining: float = 1.0) -> void:
	var tension := 1.0-smoothstep(.04,1.26,maxf(remaining,0.))
	var power := .22 + .78*tension
	node.set_meta("power",power)
	for i in node.get_child_count():
		var rock := node.get_child(i) as MeshInstance3D
		if rock == null: continue
		var clock := fposmod(now*(.57+.26*power) + float(i)*.138,1.)
		var az := float(i)*2.39996323
		var span := .10+.26*float(i%7)/6.
		var size := (.014+.008*float(i%4))*(.77+.34*tension)
		rock.visible = float(i) < 6.0+10.*tension and clock < .93
		if not rock.visible: continue
		rock.position = Vector3(cos(az)*span+.14*clock,2.52*(1.-clock*clock)+.03,sin(az)*span)
		rock.rotation = Vector3(az+clock*4.,az*.65,clock*5.2)
		rock.scale = Vector3(size,size*.81,size*1.24)*(1.-smoothstep(.85,.96,clock))

func burst(impact: Vector3,seed: int) -> Node3D:
	_prime()
	var roll := RandomNumberGenerator.new()
	roll.seed = seed
	var root := Node3D.new()
	root.name = "CeilingCollapse"
	root.position = impact
	var bits := []
	var puffs := []
	for i in 22:
		var rock := _piece(root,_chunks[i%_chunks.size()])
		rock.hide()
		var primary := i<9
		var az := roll.randf_range(-PI,PI)
		var radial := Vector3(cos(az),0,sin(az))
		var size := roll.randf_range(.12,.32) if primary else roll.randf_range(.026,.075)
		bits.append({
			"node":rock,"at":radial*roll.randf_range(.09,.43),"angle":az,
			"height":roll.randf_range(2.4,4.0) if primary else roll.randf_range(1.38,3.8),
			"land":IMPACT_TIME+roll.randf_range(-.045,.14) if primary else IMPACT_TIME+roll.randf_range(-.18,.27),
			"start_delay":roll.randf_range(0.,.062),"fall_shift":radial*roll.randf_range(-.06,.115),
			"kick":radial*roll.randf_range(.16,.54),"hop":roll.randf_range(.07,.22),
			"size":Vector3(size*roll.randf_range(.75,1.22),size,size*roll.randf_range(.87,1.39)),
			"spin":Vector3(az,roll.randf_range(-2.2,2.2),az*.61),
		})
	for i in 13:
		var cloud := _piece(root,_dust_quad)
		cloud.material_override = _dust_template.duplicate()
		cloud.hide()
		var az := roll.randf_range(-PI,PI)
		var lift := i>=8
		puffs.append({
			"node":cloud,"dir":Vector3(cos(az),0,sin(az)),
			"spread":roll.randf_range(.44,.94) if lift else roll.randf_range(.65,1.23),
			"drift":roll.randf_range(.20,.61) if lift else roll.randf_range(.34,.79),
			"rise":roll.randf_range(.51,.91) if lift else roll.randf_range(.07,.23),
			"delay":roll.randf_range(.13,.33) if lift else roll.randf_range(-.01,.22),
			"spin":roll.randf_range(-.42,.42),
		})
	# A restrained warm glint in the debris, not a screen-wide flash.
	var glow := OmniLight3D.new()
	glow.position = Vector3(.10,.48,-.10)
	glow.light_color = Color("ffaa5f")
	glow.omni_range = 1.12
	glow.omni_attenuation = 1.4
	glow.light_specular = .06
	glow.light_energy = 0.
	root.add_child(glow)
	root.set_meta("bits",bits)
	root.set_meta("puffs",puffs)
	root.set_meta("glow",glow)
	return root

## Returns false when all particles are ready for deletion.
func pose_burst(node: Node3D,elapsed: float,camera: Vector3) -> bool:
	if elapsed >= BURST_DURATION:
		node.hide()
		return false
	for bit in node.get_meta("bits"):
		var rock := bit.node as MeshInstance3D
		var t := clampf((elapsed-float(bit.start_delay))/(float(bit.land)-float(bit.start_delay)),0.,1.)
		var dt := maxf(elapsed-float(bit.land),0.)
		var life := 1.-smoothstep(.92,1.30,elapsed)
		rock.visible = elapsed >= float(bit.start_delay) and life > .01
		if not rock.visible: continue
		var y := (1.-t*t)*float(bit.height)+.055
		y += absf(sin(dt*20.))*float(bit.hop)*exp(-dt*7.9)*smoothstep(0.,.027,dt)
		rock.position = Vector3(bit.at)+Vector3(bit.fall_shift)*t+Vector3(bit.kick)*(1.-exp(-dt*5.1))+Vector3.UP*y
		rock.rotation = Vector3(bit.spin)*(t*1.7+(1.-exp(-dt*4.))*1.6)+Vector3(0,float(bit.angle),0)
		rock.scale = Vector3(bit.size)*life
	for puff in node.get_meta("puffs"):
		var cloud := puff.node as MeshInstance3D
		var dt := elapsed - IMPACT_TIME - float(puff.delay)
		var a := smoothstep(.0,.18,dt)*(1.-smoothstep(.39,1.29,dt))
		cloud.visible = a > .005
		if not cloud.visible: continue
		var expand := clampf(dt,0.,1.4)
		cloud.position = Vector3(puff.dir)*(expand*float(puff.drift)+.12)+Vector3.UP*(.10+pow(expand,.68)*float(puff.rise))
		var at := cloud.global_position if is_instance_valid(cloud) and cloud.is_inside_tree() else node.position+cloud.position
		var view := camera-at
		if view.length_squared()>.00001:
			var up := Vector3.UP if absf(view.normalized().y)<.96 else Vector3.FORWARD
			cloud.rotation = Basis.looking_at(view,up).get_euler()
			cloud.rotation.z += float(puff.spin)*(1.+expand)
		cloud.scale = Vector3(1.,.51+float(puff.rise)*.50,1.)*float(puff.spread)*(.46+expand*.82)
		(cloud.material_override as ShaderMaterial).set_shader_parameter("density",a*.56)
		# Freeze the actual dust noise too, not only its billboard transform.
		(cloud.material_override as ShaderMaterial).set_shader_parameter("motion_time",maxf(0.,elapsed))
	var glow := node.get_meta("glow") as OmniLight3D
	var t := elapsed - IMPACT_TIME
	glow.light_energy = .18*smoothstep(-.032,.067,t)*(1.-smoothstep(.10,.44,t))
	return true
