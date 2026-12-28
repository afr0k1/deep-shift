extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
var host:=Vector2i(1,3)
func open_t03():
	var b:Button
	for node in g.menu._content.get_children():
		if node is Button and node.text=="Обучение":b=node
	assert(b!=null);input_click(b.get_global_rect().get_center());await process_frame
	input_click(g.menu._rows[2].get_global_rect().get_center());await process_frame
	var launch:Button=g.menu._rows[2].get_node(g.menu._rows[2].focus_neighbor_right);assert(not launch.disabled)
	input_click(launch.get_global_rect().get_center());await process_frame
func tip_at(c:Vector2i)->String:
	var at:=Vector2.INF
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(c,8.,angle);g.world.render(g.sim,0.);at=screen_cell(c)
		if at.is_finite() and root.get_visible_rect().has_point(at) and not g.world._is_crew_pointer_blocked(at):break
	assert(at.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=at;root.push_input(motion,true);g._process(0.)
	return g.world._field_tip.text if g.world._field_tip.is_visible_in_tree() else ""
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "hidden" in a:
		# Renderer-only no-leak fixture, not evidence of an actual unopened
		# M18 starting vein. The authored M18 vein is seen from the start.
		var shadow:=preload("res://game/mine_sim.gd").new();shadow.load_mission(Campaign.mission("m18"));shadow.fog_enabled=true;shadow.revealed.erase(host)
		g.world.render(shadow,0.);assert(g.world.kinds[host]=="fog" and not g.world.terrain.has(host) and not g.world._terrain_ore_snapshot.has(host))
		var revision:int=g.world.terrain_revision();shadow.staged_seams[host]=2;g.world.render(shadow,0.)
		assert(g.world.terrain_revision()==revision and not g.world.terrain.has(host) and not g.world._terrain_ore_snapshot.has(host))
		print("ORE_HIDDEN_FIXTURE_NO_MESH_NO_TRACKER_UNCHANGED_REVISION");quit();return
	if "fresh" in a:
		if "t03" in a:await open_t03()
		else:await launch_row(17,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id in ["t03","m18"]);host=Vector2i(7,3) if g.current_id=="t03" else Vector2i(1,3)
	if "old" in a:
		assert(s.staged_seam_remaining(host)==4 and s.staged_seam_material(host)=="ore")
		await no_auto();var initial:MeshInstance3D=g.world.terrain[host];var vertices:int=initial.mesh.surface_get_array_len(2)
		assert(not initial.has_meta("staged_ore_units") and not tip_at(host).contains("осталось"))
		await click_map(host);clock_until("two real ore yields on the previous build",func():return s.staged_seam_remaining(host)==2,80.)
		await click_map(host);assert(s.cells[host]=="ore" and not s.queued.has(host) and g.world.terrain[host]==initial and g.world.terrain[host].mesh.surface_get_array_len(2)==vertices)
		key(KEY_F5);assert(Save.read_slot().state.staged_seams[host]==2)
		print("HISTORICAL_ORE_LOOKS_FULL_WITH_TWO_LEFT ",g.current_id," minerals=",vertices," ore bank=",s.ore," t=",s.elapsed_ticks);quit();return
	var old_bytes:=FileAccess.get_file_as_bytes(Save.SLOT) if FileAccess.file_exists(Save.SLOT) else PackedByteArray()
	var zero:int=s.ore;var left:int=s.staged_seam_remaining(host);var live:MeshInstance3D=g.world.terrain[host]
	var counts:Array=[]
	if "fresh" in a:
		await no_auto();assert(left==4)
	else:assert(left==2 and not s.auto_collect and s.workers.all(func(w):return w.target!=host))
	assert(g.world._terrain_ore_snapshot.get(host)==left and not g.world._terrain_crystal_snapshot.has(host) and live.get_meta("staged_ore_units")==left)
	assert(tip_at(host).contains("Рудная жила · осталось %d из 4"%left),g.world._field_tip.text)
	if not "fresh" in a:assert(FileAccess.get_file_as_bytes(Save.SLOT)==old_bytes and s.ore==zero)
	if "inspect" in a:
		assert(left==2)
		var ordinary:Vector2i=s.NONE
		for c in s.revealed:
			if s.cells.get(c)=="ore" and not s.staged_seams.has(c):ordinary=c;break
		assert(ordinary!=s.NONE and not tip_at(ordinary).contains("осталось") and not g.world.terrain[ordinary].has_meta("staged_ore_units"))
		var state:=[s.workers.duplicate(true),s.piles.duplicate(true),s.staged_seams.duplicate(),s.elapsed_ticks]
		var count:=0
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame;g._process(0.)
				assert(tip_at(host).contains("Рудная жила · осталось 2 из 4") and root.get_visible_rect().grow(.7).encloses(g.world._field_tip.get_global_rect()),str([size,density,g.world._field_tip.text]))
				count+=1
		assert(count==18 and state==[s.workers,s.piles,s.staged_seams,s.elapsed_ticks] and FileAccess.get_file_as_bytes(Save.SLOT)==old_bytes and g.world.terrain[host]==live)
		print("ORE_FIELD_COLD_BYTES_AND_18_LAYOUTS ordinary=",ordinary," half mesh vertices=",live.mesh.surface_get_array_len(2));quit();return
	if "fresh" in a and g.current_id=="m18":assert(live.mesh.surface_get_array_len(2)==4926)
	var before_height:float=live.get_meta("pick_height");var opaque:Array=live.mesh.surface_get_arrays(1)
	counts.append(live.mesh.surface_get_array_len(2));var previous:ArrayMesh=live.mesh
	await click_map(host)
	var born:Array=[];var yielded:=func(cell,foot,remaining):if cell==host:born.append([foot,remaining])
	s.staged_seam_yielded.connect(yielded)
	for next in range(left-1,-1,-1):
		clock_until("actual ore batch leaves "+str(next),func():return s.staged_seam_remaining(host)==next,55.)
		assert(s.ore==zero and born.back()[1]==next and s.piles[born.back()[0]].ore==4-next)
		var tile:MeshInstance3D=g.world.terrain[host]
		if next==0:
			assert(g.world.kinds[host]=="rubble" and not g.world._terrain_ore_snapshot.has(host) and not tile.has_meta("staged_ore_units") and not tip_at(host).contains("осталось"));break
		assert(g.world.kinds[host]=="ore" and g.world._terrain_ore_snapshot[host]==next and tile.get_meta("staged_ore_units")==next and tile.mesh!=previous and tile.get_meta("pick_height")==before_height and tile.mesh.surface_get_arrays(1)==opaque)
		# Deliberately do not move the cursor: the reserve is updated on yield,
		# independently of the ordinary hover timer.
		assert(g.world._field_tip.is_visible_in_tree() and g.world._field_tip.text.contains("Рудная жила · осталось %d из 4"%next),g.world._field_tip.text)
		var v:int=tile.mesh.surface_get_array_len(2);assert(v<counts.back());counts.append(v);previous=tile.mesh
		if next==2 and "fresh" in a:
			await click_map(host);assert(not s.queued.has(host));key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.staged_seams[host]==2 and slot.state.ore==zero)
			s.staged_seam_yielded.disconnect(yielded);print("ORE_VISIBLE_FIELD_HALF_F5 ",g.current_id," reserve=",counts," ore=",zero," t=",s.elapsed_ticks);quit();return
	s.staged_seam_yielded.disconnect(yielded)
	var foot:Vector2i=born.back()[0];assert(s.piles[foot].ore==4 and not s.auto_collect)
	key(KEY_G);await click_map(foot)
	clock_until("four physically collected loose ore paid into the depot",func():return s.ore==zero+4,100.)
	assert(not s.piles.has(foot) and s.staged_seam_remaining(host)==0 and not s.auto_collect)
	print("ORE_VISIBLE_FIELD_EXHAUSTED_AND_DELIVERED ",g.current_id," remaining geometry=",counts," bank=",zero," -> ",s.ore," t=",s.elapsed_ticks);quit()
