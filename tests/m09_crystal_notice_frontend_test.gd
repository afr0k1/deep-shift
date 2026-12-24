extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var g
func _initialize():call_deferred("go")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m09");g.set_process(false)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	var wall:=Vector2i(8,13);var crystal:=Vector2i(11,13);var point:=Vector2i(7,13)
	g.hud.select_mode("dig");g.world.tile_pressed.emit(wall)
	for i in 1450:
		g.sim.advance(.05)
		if i%6==0:g._update_fog()
		if g.sim.revealed.has(crystal) and g.sim.cells[wall] in ["rubble","floor"]:break
	print("opened ",g.sim.cells[wall]," disclosed ",g.sim.revealed.has(crystal)," stock ",g.sim.cells[crystal]," rubble ",g.sim.rubble_depth)
	g.hud.select_mode("dig");g.world.tile_pressed.emit(crystal)
	for i in 1200:
		g.sim.advance(.05)
		if i%6==0:g._update_fog()
		if g.sim.piles.get(crystal,{}).get("crystal",0)>0:break
	g._update_fog();g._process(0.)
	assert(g.sim.rubble_depth.size()==2 and g.sim.rubble_depth[point]>=2)
	assert(g.sim.piles[crystal].crystal==1 and g._last_crystal_contact==crystal)
	assert(g.hud._erosion_warning.text.begins_with("Щебень:") and g.hud.can_focus_crystal())
	assert(g.hud._erosion_warning.self_modulate.a==0.)
	assert(g.hud._status.text=="Энергокристалл найден. Автосбор выключен.")
	# Make sure clicking does more than show a decorative badge.
	g.hud._crystal_contact.pressed.emit()
	var center:=Vector2(g.world.center.x+g.world.pan.x,g.world.center.z+g.world.pan.z)
	assert(center.is_equal_approx(Vector2(crystal)))
	# Can't keep tracking a stored unit after physical collection.
	g.hud.select_mode("collect");g.world.tile_pressed.emit(crystal)
	for i in 1000:
		g.sim.advance(.05)
		if not g.sim.piles.has(crystal):break
	g._process(0.)
	assert(not g.sim.piles.has(crystal) and not g.hud.can_focus_crystal())
	assert(g.hud._erosion_warning.visible and g.hud._erosion_warning.self_modulate.a==1.)
	print("M09_CRYSTAL_RUBBLE_PRIORITY_OK real cut, two rubble cells; click focused exact cell; pickup restored rubble count")
	g.queue_free();await process_frame;await process_frame;quit()
