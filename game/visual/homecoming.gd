extends Control
## Authored epilogue. Its own World3D contains no mission or simulation nodes.
signal dismissed
const Crew=preload("res://game/visual/crew_renderer_model.gd")
const Crystal=preload("res://game/visual/classic_energy_crystal_art.gd")
var stage:=Node3D.new()
var cam:=Camera3D.new()
var crew:Array[Node3D]=[]
var gem:=MeshInstance3D.new()
var socket_light:=OmniLight3D.new()
var socket_foley:=AudioStreamPlayer.new()
var pilot_lamps:Array[StandardMaterial3D]=[]
var skip:=Button.new()
var caption:=Label.new()
var elapsed:=0.
var done:=false
var _started_us:int
var _field_view:Viewport
var _field_3d_disabled:bool

var _finishes:Dictionary={}
var joints:Array[Node3D]=[]

func finish(color:Color,glow:bool=false)->StandardMaterial3D:
	var id:=str(color.to_html(false),glow)
	if _finishes.has(id):return _finishes[id]
	var m:=StandardMaterial3D.new();m.albedo_color=color;m.metallic=.23;m.roughness=.60
	if glow:m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=1.
	_finishes[id]=m
	return m

func part(mesh:Mesh,at:Vector3)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=mesh;n.position=at;stage.add_child(n);return n

func box(at:Vector3,extent:Vector3,color:Color,glow:=false)->MeshInstance3D:
	var b:=BoxMesh.new();b.size=extent;b.material=finish(color,glow)
	return part(b,at)

func collar(y:float,outer:float,inner:float,height:float,shade:Color):
	var ring:=TorusMesh.new();ring.inner_radius=inner;ring.outer_radius=outer;ring.rings=24;ring.ring_segments=6;ring.material=finish(shade)
	var n:=part(ring,Vector3(.2,y,0));n.scale.y=height/(outer-inner)

func socket():
	var shell:=Color("#70858a");var steel:=Color("#9daaaa");var inset:=Color("#26383c");var brass:=Color("#bc9159")
	# Low, bolted sled supports flank a recessed load well. Leave the delivery
	# path open at the left, and keep the rim lower than the crystal's foot.
	box(Vector3(.2,.026,0),Vector3(.82,.05,.62),inset)
	for x in [-.12,.52]:
		box(Vector3(x,.065,0),Vector3(.13,.08,.56),shell)
		for z in [-.21,.21]:
			var brace:=box(Vector3(x,.168,z),Vector3(.084,.25,.085),steel)
			brace.rotation.z=-.29 if x<0 else .29
	box(Vector3(.2,.29,0),Vector3(.70,.19,.52),shell)
	box(Vector3(.2,.388,0),Vector3(.67,.04,.48),inset)
	collar(.409,.216,.143,.044,brass);collar(.418,.152,.111,.030,steel)
	for x in [-.088,.488]:
		for z in [-.176,.176]:
			var bolt:=CylinderMesh.new();bolt.radial_segments=6;bolt.rings=0;bolt.height=.018;bolt.top_radius=.023;bolt.bottom_radius=.023;bolt.material=finish(steel);part(bolt,Vector3(x,.416,z))
		for j in 3:box(Vector3(x,.412,-.071+j*.066),Vector3(.058,.012,.022),shell)
	# Amber lifting points frame a dark inset, not a row of giant green buttons.
	box(Vector3(.2,.289,.269),Vector3(.53,.105,.023),inset)
	for x in [-.112,.512]:box(Vector3(x,.297,.271),Vector3(.047,.128,.03),brass)
	for i in 5:
		var panel:=box(Vector3(.033+i*.083,.291,.285),Vector3(.051,.035,.012),Color("#546f51"),true)
		var unique:=finish(Color("#546f51"),true).duplicate() as StandardMaterial3D
		panel.material_override=unique;pilot_lamps.append(unique)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_STOP
	var container:=SubViewportContainer.new();add_child(container);container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);container.stretch=true;container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var view:=SubViewport.new();view.own_world_3d=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS;container.add_child(view);view.add_child(stage)
	# The separate scene must respect the same quality preset as the mine.
	view.msaa_3d=get_viewport().msaa_3d
	view.scaling_3d_mode=get_viewport().scaling_3d_mode
	view.scaling_3d_scale=get_viewport().scaling_3d_scale
	view.screen_space_aa=get_viewport().screen_space_aa
	socket_foley.bus=&"Mine SFX"
	socket_foley.stream=preload("res://game/audio/field/store_crystal_seat.wav")
	socket_foley.volume_db=-9.
	add_child(socket_foley)
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#101b25");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#bed4de");env.ambient_light_energy=.75
	cam.environment=env;cam.fov=36;stage.add_child(cam);cam.current=true
	var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-53,-32,0);key.light_color=Color("#ffe6b4");key.light_energy=1.25;stage.add_child(key)
	box(Vector3(0,-.17,0),Vector3(8,.26,6),Color("#213541"))
	for x in range(-4,5):
		for z in range(-3,4):box(Vector3(x*.76,-.065,z*.67),Vector3(.746,.105,.652),Color("#324853") if posmod(x+z,2)==0 else Color("#394e58"))
	for x in [-2.5,2.5]:
		box(Vector3(x,1.05,-1.55),Vector3(.19,2.2,.3),Color("#33545c"))
		box(Vector3(x,.96,-1.35),Vector3(.042,1.5,.03),Color("#69b9c9"),true)
	box(Vector3(0,2.12,-1.55),Vector3(5.15,.22,.33),Color("#42626b"))
	# Distant lights through the observation window, fixed and non-flashing.
	var rng:=RandomNumberGenerator.new();rng.seed=410
	for i in 64:
		var s:=rng.randf_range(.012,.036);box(Vector3(rng.randf_range(-6.,6.),rng.randf_range(.1,3.8),-5.),Vector3.ONE*s,Color("#9fb7cb"),true)
	# Embedded loading rails stop at the socket, not a luminous destination marker.
	for side in [-1,1]:
		var x:float=.2+side*.44
		box(Vector3(x,-.003,.94),Vector3(.033,.014,1.14),Color("#647b80"))
		for j in 3:box(Vector3(x,.003,.48+j*.29),Vector3(.064,.012,.042),Color("#c29a68"))
	socket()
	for pos in [Vector3(-1.35,0,.24),Vector3(.51,0,-.48),Vector3(1.,0,.18)]:
		var n:=Crew.instantiate();stage.add_child(n);n.position=pos;crew.append(n)
	for pair in [[0,"LegLeft"],[0,"LegRight"],[0,"ArmRight"],[0,"ArmLeft"],[2,"ArmRight"]]:
		joints.append(crew[pair[0]].find_child(pair[1],true,false))
	gem.mesh=Crystal.build(.2,.42);stage.add_child(gem)
	socket_light.position=Vector3(.2,.73,.12);socket_light.light_color=Color("#a3e86b");socket_light.omni_range=2.3;stage.add_child(socket_light)
	var bar:=PanelContainer.new();add_child(bar);bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);bar.offset_top=-56
	var row:=HBoxContainer.new();bar.add_child(row);row.add_theme_constant_override("separation",20)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;row.add_child(caption)
	skip.text="Вернуться к отчёту";row.add_child(skip);skip.pressed.connect(close);skip.grab_focus()
	# The film fills the screen. Do not draw the hidden world underneath it.
	_field_view=get_viewport();_field_3d_disabled=_field_view.disable_3d;_field_view.disable_3d=true
	pose(0.)
	_started_us=Time.get_ticks_usec()

func pose(t:float):
	var walking:=smoothstep(0.,2.8,t)
	var carrier:=crew[0];carrier.position.x=lerpf(-1.35,-.18,walking);carrier.rotation.y=1.18
	var gait:=sin(walking*TAU*3.)*sin(PI*walking)
	joints[0].rotation.x=gait*.51
	joints[1].rotation.x=-gait*.51
	var seat:=smoothstep(2.8,4.2,t)
	joints[2].rotation.x=lerpf(-.98,-.1,seat)
	joints[3].rotation.x=lerpf(-.85,-.13,seat)
	gem.position=Vector3(carrier.position.x+.20,.37,.31).lerp(Vector3(.2,.45,.0),seat)
	gem.position.y+=.13*sin(seat*PI)
	crew[1].rotation.y=.15;crew[2].rotation.y=-.95
	joints[4].rotation.x=-.1-1.6*sin(smoothstep(4.2,6.6,t)*PI)
	var power:=smoothstep(3.9,5.9,t)
	socket_light.light_energy=.17+power*.8
	for i in pilot_lamps.size():
		var on:=smoothstep(3.95+i*.25,4.4+i*.25,t)
		pilot_lamps[i].emission=Color("#253a3a").lerp(Color("#9deb83"),on)
	cam.position=Vector3(1.05,1.08,2.55).lerp(Vector3(.23,1.07,2.9),smoothstep(0.,7.5,t));cam.look_at(Vector3(-.05,.40,0))
	caption.text="Погрузочная палуба  /  Последний кристалл" if t<4.2 else "Двигатели готовы. Берём курс домой."

func _process(_dt):
	# Render delta is capped by the engine on a slow GPU. A non-interactive
	# eight-second epilogue should not stretch to forty seconds on that path.
	_advance_to((Time.get_ticks_usec()-_started_us)*.000001)

func _advance_to(t:float):
	if done:return
	var prev:=elapsed
	elapsed=maxf(prev,t);pose(elapsed)
	# Play one mechanical contact at the seating gesture, and nothing if
	# the player skipped the scene or muted the ordinary SFX channel.
	var bus:=AudioServer.get_bus_index(socket_foley.bus)
	if prev<4.2 and elapsed>=4.2 and elapsed<8. and bus>=0 and not AudioServer.is_bus_mute(bus) and DisplayServer.get_name()!="headless":
		socket_foley.play()
	if elapsed>=8.:close()

func _input(e):
	if done:return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled();close()

func close():
	if done:return
	done=true;socket_foley.stop();_restore_field();dismissed.emit()

func _restore_field():
	if is_instance_valid(_field_view):
		_field_view.disable_3d=_field_3d_disabled
		_field_view=null

func _exit_tree():
	_restore_field()
