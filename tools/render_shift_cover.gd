extends SceneTree
## Offline still, staged with project assets. Not loaded or simulated by the menu.
const CAVE = preload("res://game/visual/cavern_art.gd")
const RIG = preload("res://game/visual/chrome_crusher_model.gd")
const CREW = preload("res://game/visual/crew_renderer_model.gd")
var scene:=Node3D.new()
func put(n:Node3D,p:Vector3,s:=Vector3.ONE,yaw:=0.0):
	scene.add_child(n); n.position=p; n.scale=s; n.rotation.y=yaw
	return n
func bar(p:Vector3,sz:Vector3,col:Color,emission:=false):
	var n:=MeshInstance3D.new();var m:=BoxMesh.new();m.size=sz
	var mat:=StandardMaterial3D.new();mat.albedo_color=col;mat.roughness=.65;mat.metallic=.25
	if emission:mat.emission_enabled=true;mat.emission=col;mat.emission_energy_multiplier=3
	m.material=mat;n.mesh=m;put(n,p);return n
func lamp(p:Vector3,c:Color,power:float,radius:float):
	var a:=OmniLight3D.new();a.light_color=c;a.light_energy=power;a.omni_range=radius;a.shadow_enabled=true;put(a,p)
func _initialize():call_deferred("bake")
func bake():
	var vp:=SubViewport.new();vp.size=Vector2i(1056,1080);vp.msaa_3d=Viewport.MSAA_4X;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;vp.own_world_3d=true;root.add_child(vp);vp.add_child(scene)
	var we:=WorldEnvironment.new();var env:=Environment.new();we.environment=env
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#16222b");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#a8b8c5");env.ambient_light_energy=.55
	env.fog_enabled=true;env.fog_light_color=Color("#384952");env.fog_density=.027;scene.add_child(we)
	var cave=CAVE.new()
	for z in range(-10,6):
		for x in range(-7,6):
			var k="empty"
			if x<=-4 or x>=4 or z<=-8:k="wall"
			if x==-3 and z in [-5,-4,2]:k="crystal"
			var n=cave.tile(k,x*31+z*13)
			put(n,Vector3(x,0,z),Vector3(1,2.4 if k=="wall" else 1,1))
	# Three pools of light define the green face, steel rig and warmer service corridor.
	for z in [-3.6,-5.7,-7.55]:
		for side in [-1,1]:
			var x=side*1.5
			bar(Vector3(x,1.05,z),Vector3(.17,2.1,.24),Color("#38454e"))
			var brace=bar(Vector3(x-side*.16,1.93,z),Vector3(.10,.57,.19),Color("#71808a"))
			brace.rotation.z=-side*.64
			for i in 3:
				bar(Vector3(x,.23+i*.12,z+.13),Vector3(.18,.05,.03),Color("#ac8442"))
			bar(Vector3(x,1.92,z+.15),Vector3(.31,.10,.08),Color("#ffb553"),true)
		bar(Vector3(0,2.16,z),Vector3(3.2,.23,.26),Color("#49535a"))
		lamp(Vector3(.95,1.6,z+.32),Color("#ffa34e"),2.6,4.0)
	var rig=RIG.new().create(true);put(rig,Vector3(-.14,.02,-.25),Vector3.ONE*1.33,-.55)
	var worker=CREW.instantiate();put(worker,Vector3(.97,.015,.69),Vector3.ONE,-1.34)
	var crew2=CREW.instantiate();put(crew2,Vector3(-1.6,.01,-1.45),Vector3.ONE,-.9)
	lamp(Vector3(-2.2,1.4,1.4),Color("#8fdca1"),2.0,4)
	lamp(Vector3(1.7,2.8,2.8),Color("#ffc285"),2.6,7)
	lamp(Vector3(-.6,2.15,-1.65),Color("#9bcddd"),3.6,5)
	var cam:=Camera3D.new();put(cam,Vector3(2.60,1.61,3.78));cam.fov=39;cam.look_at(Vector3(-.17,.71,-.25));cam.current=true
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var im=vp.get_texture().get_image();im.convert(Image.FORMAT_RGB8);im.resize(792,810,Image.INTERPOLATE_LANCZOS);assert(im.save_webp(OS.get_cmdline_user_args()[0],false,.85)==OK)
	print("BAKED ",im.get_size());quit()
