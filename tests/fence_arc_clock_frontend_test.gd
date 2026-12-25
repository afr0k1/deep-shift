extends SceneTree
# Real M24 connected fence pair before creature contact; no forced power/creature.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const A:=Vector2i(4,8)
const B:=Vector2i(4,7)
var g
func _initialize():call_deferred("go")
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func arc(cell:Vector2i)->Node3D:
	return g.world.buildings[cell].node.get_child(0).get_node_or_null("Arc")
func material(cell:Vector2i)->StandardMaterial3D:
	return arc(cell).get_child(0).material_override
func state(cell:Vector2i)->Array:
	var a:=arc(cell)
	return [material(cell).emission_energy_multiplier,a.get_children().map(func(n):return n.transform)]
func exact(a:Array,b:Array)->bool:
	if absf(a[0]-b[0])>.000001:return false
	for i in a[1].size():
		if not a[1][i].is_equal_approx(b[1][i]):return false
	return true
func validate_shape(cell:Vector2i):
	var a:=arc(cell)
	assert(a.get_child_count()==7)
	var first:Vector3=Vector3(-.326,.44,0);var last:Vector3=first
	for i in a.get_child_count():
		var seg:MeshInstance3D=a.get_child(i)
		var tr:=seg.transform;var span:=tr.basis.z.normalized()*(tr.basis.z.length()-.012)*.5
		var start:=tr.origin-span;var end:=tr.origin+span
		assert(start.distance_to(last)<.00001)
		assert(absf(start.y-.44)<.06 and absf(start.z)<.04 and absf(end.y-.44)<.06 and absf(end.z)<.04)
		assert(is_equal_approx(tr.basis.x.length(),.018) and is_equal_approx(tr.basis.y.length(),.018))
		last=end
	assert(last.distance_to(Vector3(.326,.44,0))<.00001)
func start():
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m24");g.set_process(false)
	var stock:int=g.sim.ore
	act("power_station",Vector2i(3,7));var after:int=g.sim.ore
	act("energy_fence",A);act("energy_fence",B)
	g._process(0.)
	assert(stock>after and g.sim.ore==after-4)
	assert(g.sim.structures.get(A,{}).get("powered",false) and g.sim.structures.get(B,{}).get("powered",false),g.sim.message)
func validate_phase(cell:Vector2i):
	var clock:float=g.sim.elapsed_active_seconds()/.8
	var offset:=TAU*posmod(cell.x*19+cell.y*37,23)/23.
	var expected:=1.24+.32*sin(clock*17.+offset)+.23*sin(clock*29.+offset*1.7)
	assert(absf(material(cell).emission_energy_multiplier-expected)<.000001)
	validate_shape(cell)
func toggle(cell:Vector2i):
	act("dig",cell);g.hud.structure_power_requested.emit();g._process(0.)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	if "read" in OS.get_cmdline_user_args():
		g.menu.continue_requested.emit();g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and g.sim.structures[A].powered and not g.sim.structures[B].powered)
		var snapshot:=ConfigFile.new();assert(snapshot.load("user://fence-arc.cfg")==OK)
		assert(g.sim.elapsed_ticks==snapshot.get_value("proof","tick") and exact(state(A),snapshot.get_value("proof","a")))
		assert(arc(B)==null)
		toggle(B)
		assert(g.sim.structures[B].powered and arc(B)!=null)
		validate_phase(A);validate_phase(B)
		print("FENCE_ARC_COLD_OK: powered pose/emission exact, independent dark fence remained absent, actual repower returns")
		quit();return
	start()
	assert(arc(A)!=null and arc(B)!=null and material(A)!=material(B))
	assert(absf(material(A).emission_energy_multiplier-material(B).emission_energy_multiplier)>.01)
	var initial_tiles:Dictionary=g.sim.revealed.duplicate();var initial_stock:int=g.sim.crystals
	var a:=state(A);var b:=state(B)
	var clocks:Array=[]
	for recipe in [[.2,5],[1./30.,30],[.1,5]]:
		if clocks.size()==2:
			while g.speed<2.:g.hud.time_requested.emit("faster")
		var tick:int=g.sim.elapsed_ticks
		for i in int(recipe[1]):g._process(float(recipe[0]))
		clocks.append(g.sim.elapsed_ticks-tick)
		validate_phase(A);validate_phase(B)
	assert(clocks==[24,24,24] and not exact(a,state(A)) and not exact(b,state(B)))
	while g.speed>1.:g.hud.time_requested.emit("slower")
	a=state(A);b=state(B)
	var tick:int=g.sim.elapsed_ticks
	g._open_pause_menu()
	await create_timer(.137).timeout
	for i in 5:g._process(.1)
	assert(g.sim.elapsed_ticks==tick and exact(a,state(A)) and exact(b,state(B)))
	g._close_pause_menu()
	var previous:=arc(B)
	toggle(B)
	assert(not g.sim.structures[B].powered and g.sim.structures[A].powered and arc(B)==null and not previous.is_visible_in_tree() and exact(a,state(A)))
	assert(initial_stock==g.sim.crystals and initial_tiles==g.sim.revealed)
	var snapshot:=ConfigFile.new()
	snapshot.set_value("proof","tick",tick);snapshot.set_value("proof","a",state(A));assert(snapshot.save("user://fence-arc.cfg")==OK)
	g.hud.save_requested.emit();assert(Save.read_slot().state.elapsed_ticks==tick)
	print("FENCE_ARC_CLOCK_OK: two individual animated arcs, 24 ticks each at 5/30fps and speed 2x, fixed endpoints, pause and single-fence power off, unchanged stock/fog")
	quit()
