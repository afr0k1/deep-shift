extends RefCounted
## Original PC RockFall differentiated wall shapes, large/medium/small stones
## and animated dust. Here the fragments are authored, visual-only, and driven
## by the simulation clock rather than real-world time.
const CAVERN := preload("res://game/visual/cavern_art.gd")
const CRYSTAL := preload("res://game/visual/classic_energy_crystal_art.gd")
const DUST := preload("res://game/visual/collapse_dust.gdshader")
const STONE := preload("res://game/visual/rock_fragment.gdshader")
const STRATA := preload("res://game/visual/cave_stone.png")
const LIFETIME := 2.25
var _stones: Array[Mesh] = []
var _crystal_seam_chip:Mesh
var _dust_quad := QuadMesh.new()
var _materials := {}

# The original bulldozer asset list contains a distinct Scoop_Rubble.
# These stones are decorative matter inside the bucket, never inventory.
func bucket_rubble(geology: String) -> Node3D:
	_prime()
	var root:=Node3D.new()
	root.name="ScoopRubble"
	var mats:=_stone_material(geology)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1804
	var spots:=[Vector3(-.34,-.145,.04),Vector3(-.17,-.14,.11),Vector3(.02,-.145,.05),
		Vector3(.20,-.13,.13),Vector3(.34,-.145,.025),Vector3(-.28,-.115,.17),
		Vector3(-.07,-.12,.19),Vector3(.13,-.115,.17),Vector3(.29,-.12,.19),
		Vector3(-.20,-.06,.10),Vector3(.04,-.055,.12),Vector3(.23,-.063,.09)]
	for j in spots.size():
		var chip:=MeshInstance3D.new()
		chip.mesh=_stones[j%_stones.size()]
		chip.material_override=mats[j%mats.size()]
		chip.position=spots[j]+Vector3(rng.randf_range(-.018,.018),rng.randf_range(-.014,.014),rng.randf_range(-.018,.018))
		chip.rotation=Vector3(rng.randf_range(-.7,.7),rng.randf_range(-PI,PI),rng.randf_range(-.6,.6))
		chip.scale=Vector3(.152,.112,.133)*rng.randf_range(.74,1.26)
		root.add_child(chip)
	return root

func burst(origin: Vector3, landing: Vector3, seed: int, mode := "slide", geology := "wall") -> Node3D:
	_prime()
	var fx := Node3D.new()
	fx.name = "Rockfall"
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var bits := []
	var height := maxf(.5, origin.y-landing.y)
	var outward := Vector3(landing.x-origin.x,0,landing.z-origin.z).normalized()
	# Keep the ordinary rock biome's loose face, its flying slabs and its
	# contact dust on the same weathered clay palette. Other tools and strata
	# retain their own materials, including ice and volcanic fragments.
	var crystal_yield:bool=mode=="seam" and geology=="crystal"
	var surface := "wall" if crystal_yield else ("loose_face" if geology=="wall" and mode=="wall" else geology)
	var material := _stone_material(surface)
	if crystal_yield and _crystal_seam_chip==null:_crystal_seam_chip=CRYSTAL.build_shard()
	var count := 34 if mode == "wall" else (23 if mode == "slide" else (7 if mode=="shovel" else (4 if mode=="hammer" else 10)))
	for i in count:
		var rock := MeshInstance3D.new()
		if crystal_yield and i<4:
			rock.mesh=_crystal_seam_chip
			rock.name="CrystalShard%d"%i
		else:
			rock.mesh = _stones[i%_stones.size()]
			rock.material_override = material[i%material.size()]
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i < 12 and mode != "seam" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(rock)
		rock.hide()
		var heading := random.randf_range(-PI,PI)
		var radial := Vector3(cos(heading),0,sin(heading))
		var major := i<18 if mode == "wall" else i<8 and mode == "slide"
		var size := random.randf_range(.27,.44) if major else random.randf_range(.035,.13)
		if mode == "wall" and major: size=random.randf_range(.36,.53)
		if mode in ["seam","shovel","hammer","dozer"]: size *= .65
		if mode=="hammer":size*=.47
		var start := origin
		var delay := random.randf_range(0.,.20)
		if mode == "wall" and major:
			# Three staggered rock courses, spanning the complete exposed volume.
			var course := i/6
			var slot := i%6
			var angle := TAU*float(slot)/6.0+float(course)*.38
			start = Vector3(landing.x,landing.y+height*(.18+.32*course),landing.z)+Vector3(cos(angle),0,sin(angle))*.25
			delay += float(course)*.085
		elif mode == "wall":
			start = landing+Vector3(random.randf_range(-.39,.39),height*random.randf_range(.27,1.02),random.randf_range(-.39,.39))
		elif mode == "slide":
			start += Vector3(-outward.z,0,outward.x)*random.randf_range(-.36,.36)+Vector3.UP*random.randf_range(-.44,.19)
		else:
			start += radial*random.randf_range(.02,.12)
		var shift := radial*random.randf_range(.04,.13) if mode=="hammer" else radial*random.randf_range(.14,.43)
		if mode == "wall" and major: shift = Vector3(start.x-landing.x,0,start.z-landing.z)*.65+radial*.14
		var end := landing+shift
		var dims := Vector3(size*random.randf_range(.80,1.28),size*random.randf_range(.72,1.24),size*random.randf_range(.8,1.35))
		if mode == "wall" and major: dims.y *= maxf(1.0,height/1.65)
		end.y += dims.y*.32
		var fall := clampf(sqrt(maxf(.04,start.y-end.y)*2./7.9),.22,.81)
		var spin := Vector3(random.randf_range(-2.7,2.7),random.randf_range(-2.4,2.4),random.randf_range(-3.3,3.3))
		bits.append({"node":rock,"start":start,"end":end,"delay":delay,"fall":fall,"spin":spin,"size":dims,"angle":heading,"hop":random.randf_range(.04,.16) if major else .17,"major":major})
	# Windows footage shows a dark face spreading sideways with short, local
	# pale bursts beneath it. These paths/timings are authored, not retail data.
	if mode=="wall":
		for i in 18:
			var b:Dictionary=bits[i]
			var course:=floori(i/6.)
			var dir:=Vector3(b.start.x-landing.x,0,b.start.z-landing.z).normalized()
			var tangent:=Vector3(-dir.z,0,dir.x)
			b.course=course
			b.travel_dir=dir
			b.tip=float(course)*.17
			b.end=Vector3(b.start.x,b.end.y,b.start.z)+dir*(.064+.146*course)+tangent*random.randf_range(-.057,.057)
			b.hop=float(b.hop)*(.34+.23*course)
		# Reuse eight existing chip meshes and eight existing plumes. Selected
		# contacts on separated azimuths and height bands anchor both effects.
		for i in 8:
			var chip:Dictionary=bits[26+i]
			var parent_index:int=[0,2,4,7,9,12,14,16][i]
			var b:Dictionary=bits[parent_index]
			var point:=Vector3(b.end.x,landing.y,b.end.z)
			chip.impact_bit=parent_index
			chip.contact=point
			chip.start=point+Vector3.UP*float(chip.size.y)*.45
			chip.end=Vector3(chip.start)+Vector3(b.travel_dir).rotated(Vector3.UP,random.randf_range(-.6,.6))*random.randf_range(.085,.20)
			chip.delay=float(b.delay)+float(b.fall)
			chip.fall=random.randf_range(.14,.25)
			chip.hop=random.randf_range(.045,.115)
	var plumes := []
	var puff_count := 12 if mode == "wall" else (9 if mode == "slide" else (2 if mode=="shovel" else (1 if mode=="hammer" else 3)))
	for i in puff_count:
		var puff := MeshInstance3D.new()
		puff.mesh = _dust_quad
		var mat := ShaderMaterial.new()
		mat.shader = DUST
		mat.set_shader_parameter("tint",_dust_color(surface).lightened(.27) if mode=="wall" else _dust_color(surface))
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.hide()
		fx.add_child(puff)
		var angle := random.randf_range(-PI,PI)
		var direction := Vector3(cos(angle),0,sin(angle))
		var low := i < puff_count*2/3
		plumes.append({"node":puff,"dir":direction,"delay":random.randf_range(.20,.55) if low else random.randf_range(.02,.25),"rise":random.randf_range(.09,.30) if low else random.randf_range(.45,.85),"height":0.07 if low else height*random.randf_range(.32,.68),"extent":random.randf_range(.58,.98) if mode not in ["seam","shovel","hammer","dozer"] else .42,"drift":random.randf_range(.27,.55),"spin":random.randf_range(-.4,.4)})
		if mode=="wall":
			var plume:Dictionary=plumes.back()
			if i<8:
				var chip:Dictionary=bits[26+i]
				plume.impact_bit=chip.impact_bit
				plume.contact=chip.contact
				plume.delay=chip.delay
				plume.height=.045
				plume.rise=random.randf_range(.10,.21)
				plume.extent=random.randf_range(.38,.60)
				plume.drift=random.randf_range(.085,.18)
			else:
				# Small face dust starts on an actual breaking course, not
				# all at the center of the empty tile.
				var b:Dictionary=bits[6+(i-8)*3]
				plume.contact=b.start
				plume.delay=b.delay
				plume.height=0.
				plume.rise=.14
				plume.extent=.43
				plume.drift=.13
	fx.set_meta("motion",{"origin":origin,"landing":landing,"bits":bits,"plumes":plumes,"mode":mode})
	return fx

func pose(fx: Node3D, time_sec: float, eye: Vector3):
	var motion: Dictionary = fx.get_meta("motion")
	var landing: Vector3 = motion.landing
	for bit in motion.bits:
		var rock: MeshInstance3D = bit.node
		var age := time_sec-float(bit.delay)
		# Major wall volumes appear already in place, then break loose in courses.
		var held: bool = motion.mode == "wall" and bit.major and age < 0.
		var life := 1.-smoothstep(1.28 if bit.major else .98,1.83 if bit.major else 1.39,time_sec)
		rock.visible = (held or age >= 0.0) and life > .001
		if not rock.visible: continue
		var t := clampf(age/float(bit.fall),0.,1.)
		var after := maxf(age-float(bit.fall),0.)
		var p: Vector3 = Vector3(bit.start).lerp(bit.end,t)
		p.y=lerpf(bit.start.y,bit.end.y,t*t)+absf(sin(after*18.))*exp(-after*8.6)*float(bit.hop)
		var drift := Vector3(bit.end)-Vector3(bit.start)
		drift.y=0.
		p+=drift*.11*(1.-exp(-after*4.))
		var tip_rotation:=Vector3.ZERO
		if bit.has("course"):
			# The top rocks first tilt and swing clear of their support;
			# flatter basal courses mostly settle where they stood.
			var dir:Vector3=bit.travel_dir
			var lever:=sin(t*PI)*float(bit.tip)
			p+=dir*(.32*lever)
			tip_rotation=Vector3(dir.z,0,-dir.x)*float(bit.tip)*smoothstep(0.,.60,t)
		elif bit.has("impact_bit"):
			p=Vector3(bit.start).lerp(bit.end,t)+Vector3.UP*(4.*t*(1.-t)*float(bit.hop))
		rock.position=p
		rock.rotation=Vector3(0,float(bit.angle),0)+Vector3(bit.spin)*(t*.81+(1.-exp(-after*4.))*.45)+tip_rotation
		rock.scale = Vector3(bit.size)*life
	for plume in motion.plumes:
		var puff: MeshInstance3D = plume.node
		var age := time_sec-float(plume.delay)
		var density := smoothstep(.0,.17,age)*(1.-smoothstep(.42,1.60,age))
		if plume.has("contact"):
			density=smoothstep(0.,.085,age)*(1.-smoothstep(.20,.75,age))
		puff.visible = age>0. and density>.003
		if not puff.visible: continue
		puff.position=Vector3(plume.get("contact",landing))+Vector3(plume.dir)*((0. if plume.has("contact") else .08)+age*float(plume.drift))+Vector3.UP*(float(plume.height)+pow(age,.7)*float(plume.rise))
		var view := eye-puff.global_position
		if view.length_squared()>.0001:
			puff.look_at(eye,Vector3.UP if absf(view.normalized().y)<.98 else Vector3.FORWARD)
		puff.rotation.z+=float(plume.spin)*(1.+age)
		puff.scale=Vector3(1.,.64+float(plume.rise)*.28,1.)*float(plume.extent)*(.53+age*.64)
		(puff.material_override as ShaderMaterial).set_shader_parameter("density",density*(.62 if motion.mode=="wall" else .49))
		(puff.material_override as ShaderMaterial).set_shader_parameter("motion_time",time_sec)

func _dust_color(geology: String) -> Color:
	match geology:
		"loose_face": return CAVERN.LOOSE_WALL_PAINT.lightened(.20) * Color(1.13,1.0,.86,1.)
		"ice": return Color("8ca5af")
		"lava": return Color("776356")
		"dirt": return Color("9b795a")
	return Color("8b8073")

func _stone_material(geology: String) -> Array:
	if _materials.has(geology): return _materials[geology]
	var base := Color("48515c")
	match geology:
		"loose_face": base=CAVERN.LOOSE_WALL_PAINT * Color(1.15,.97,.79,1.)
		"ice": base=Color("7892a7")
		"lava": base=Color("474148")
		"dirt": base=Color("78533a")
		"hard","hard_rock": base=Color("434c59")
		"ore","crystal": base=Color("6e5740")
	var mats := []
	for i in 5:
		var mat := ShaderMaterial.new()
		mat.shader=STONE
		mat.set_shader_parameter("strata",STRATA)
		mat.set_shader_parameter("stone_tint",base.lightened(float(i)*.025))
		mat.set_shader_parameter("stone_roughness",.91 if geology!="ice" else .58)
		mats.append(mat)
	_materials[geology]=mats
	return mats

func _prime():
	if not _stones.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed=123881
	for k in 6:
		var surf := SurfaceTool.new()
		surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings: Array[PackedVector3Array]=[]
		var sides := 5+k%3
		for row in 4:
			var ring := PackedVector3Array()
			for j in sides:
				var a := TAU*float(j)/float(sides)+rng.randf_range(-.20,.20)
				var h := (float(row)/3.-.5)*.95+rng.randf_range(-.08,.08)
				var r := rng.randf_range(.28,.50)*float([.63,1.,.94,.69][row])
				ring.append(Vector3(cos(a)*r+.09*h,h,sin(a)*r))
			rings.append(ring)
		for row in 3:
			for j in sides:
				var n := (j+1)%sides
				_facet(surf,rings[row][j],rings[row][n],rings[row+1][n],rng)
				_facet(surf,rings[row][j],rings[row+1][n],rings[row+1][j],rng)
		for j in sides:
			_facet(surf,Vector3(.04,.49,.01),rings[3][j],rings[3][(j+1)%sides],rng)
			_facet(surf,Vector3(0,-.51,0),rings[0][(j+1)%sides],rings[0][j],rng)
		_stones.append(surf.commit())

func _facet(surf: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,rng: RandomNumberGenerator) -> void:
	var n := (c-a).cross(b-a).normalized()
	var col := Color.WHITE.darkened(rng.randf_range(.0,.24))
	for pt in [a,b,c]:
		surf.set_normal(n)
		surf.set_color(col)
		surf.add_vertex(pt)

func warning(geology: String) -> Node3D:
	_prime()
	var root := Node3D.new()
	root.name="WallStressGrit"
	var material := _stone_material(geology)
	for i in 12:
		var chip := MeshInstance3D.new()
		chip.mesh=_stones[i%_stones.size()]
		chip.material_override=material[i%material.size()]
		chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(chip)
		chip.hide()
	return root

func pose_warning(root: Node3D, source: Vector2i, direction: Vector3, height: float, stress: float, clock: float) -> void:
	var center := Vector3(source.x,0,source.y)
	var tangent := direction.cross(Vector3.UP)
	for i in root.get_child_count():
		var rock := root.get_child(i) as MeshInstance3D
		var step := fposmod(clock*(.71+.30*stress)+i*.173,1.)
		var size := (.035+.012*float(i%4))*(.72+.28*stress)
		rock.visible=stress>.14 and i<3+9*stress and step<.91
		if not rock.visible: continue
		var top := height*(.45+.48*float(i%5)/4.)
		rock.position=center+direction*(.54+step*.18)+tangent*(float(i%7)-3.)*.085+Vector3.UP*(.09+maxf(.0,top-.09)*(1.-step*step))
		rock.rotation=Vector3(step*3.2,float(i)*.83,step*4.8)
		rock.scale=Vector3(size,size*.79,size*1.18)*(1.-smoothstep(.80,.92,step))
