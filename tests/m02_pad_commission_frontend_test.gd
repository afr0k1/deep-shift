extends SceneTree
# Original PC VOD 868960299, 3:25–3:30: arrivals do not stop adjacent miners.
const Game=preload("res://game/main.tscn")
const S=Vector2i(1,3)
const ROAD=Vector2i(1,4)
var g:Node
var receipts:Array[String]=[]

func _initialize()->void:call_deferred("_test")
func act(mode:String,c:Vector2i)->void:
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func tick()->void:
	g.sim.advance(1./30.);g._update_fog();g.world.render(g.sim,1./30.);g.construction.render(g.sim)
func stock()->Vector3i:return Vector3i(g.sim.ore,g.sim.crystals,g.sim.studs)
func receipt(cue:String,c:Vector2i)->void:
	if c==S:receipts.append(cue)
func _test()->void:
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.completed=["m01"];g.menu.mission_selected.emit("m02")
	g.sim.construction_audio_event.connect(receipt)
	act("upgrade",g.sim.base);act("road",ROAD)
	for i in 1300:
		if g.sim.roads.get(ROAD,false):break
		tick()
	assert(g.sim.roads.get(ROAD,false))
	var initial:=stock()
	act("teleport_pad",S);g.construction.render(g.sim)
	assert(g.sim.construction_sites[S].total==8)
	var paid:=stock();assert(initial-paid==Vector3i(8,0,0))
	var pre_tick:=paid
	var last_supplier:=-1
	for i in 3400:
		if g.sim.structures.has(S):break
		pre_tick=stock()
		if int(g.sim.construction_sites[S].delivered)==7:
			for i_worker in g.sim.workers.size():
				var w:Dictionary=g.sim.workers[i_worker]
				if w.state=="supply_deliver" and w.cell==S and w.cargo=="ore":last_supplier=i_worker
		tick()
	assert(g.sim.structures.has(S) and not g.sim.construction_sites.has(S))
	assert(receipts.count("construction_ore")==8 and receipts.count("construction_complete")==1)
	assert(receipts[-2]=="construction_ore" and receipts[-1]=="construction_complete" and stock()==pre_tick)
	assert(last_supplier>=0)
	var positions:Dictionary={}
	for i in g.sim.workers.size():
		if i!=last_supplier:positions[i]=Vector2(g.sim.workers[i].pos)
	var assembly:Node3D=g.world._assembly_jobs[S].node
	var overlay:ShaderMaterial
	for obj in assembly.find_children("*","MeshInstance3D",true,false):
		var mesh:=obj as MeshInstance3D
		if mesh.is_visible_in_tree() and mesh.material_overlay is ShaderMaterial:
			overlay=mesh.material_overlay;break
	if DisplayServer.get_name()=="headless":
		var foundation:Node3D=assembly.find_child("Foundation",true,false)
		assert(foundation.is_visible_in_tree() and foundation.has_meta("arrival_overlay"))
		overlay=foundation.get_meta("arrival_overlay")
	assert(overlay!=null and float(overlay.get_shader_parameter("field_strength"))>0.)
	var field:=g.construction._pulses[S] as MeshInstance3D
	assert(field.has_meta("pad_start"))
	var shader:=field.material_override as ShaderMaterial
	assert(shader!=null and Vector2(field.position.x,field.position.z).distance_to(Vector2(S))<.01)
	g.construction.render(g.sim) # Evaluate the default phase at the unchanged completion clock.
	var start:=float(shader.get_shader_parameter("phase"))
	var strength:=float(overlay.get_shader_parameter("field_strength"))
	g.world.animation_paused=true
	await create_timer(.14).timeout
	g.world.render(g.sim,.14);g.construction.render(g.sim)
	assert(is_equal_approx(start,float(shader.get_shader_parameter("phase"))))
	assert(is_equal_approx(strength,float(overlay.get_shader_parameter("field_strength"))))
	g.world.animation_paused=false
	for i in 12:tick()
	var during:=float(shader.get_shader_parameter("phase"))
	assert(during>start+.15 and during<1.)
	assert(float(overlay.get_shader_parameter("field_strength"))<strength)
	var displacement:=0.
	for i in positions:displacement=maxf(displacement,positions[i].distance_to(Vector2(g.sim.workers[i].pos)))
	assert(displacement>.05,"independent walking task was frozen by the arrival")
	var saved_stock:=stock()
	g.hud.save_requested.emit()
	for i in 45:tick()
	assert(not g.world._assembly_jobs.has(S) and not g.construction._pulses.has(S))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.structures.has(S) and not g.sim.construction_sites.has(S))
	for i in 5:tick()
	assert(not g.world._assembly_jobs.has(S) and not g.construction._pulses.has(S))
	assert(stock()==saved_stock and receipts.count("construction_complete")==1)
	print("M02_PAD_COMMISSION_OK paid 8 ore; 8 receipts -> 1 completion; module + floor pause; phase %.3f -> %.3f; independent miner +%.3f tiles; fade and mid-arrival Save/Continue no replay" % [start,during,displacement])
	quit(0)
