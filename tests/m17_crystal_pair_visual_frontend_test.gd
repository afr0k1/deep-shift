extends "res://tests/m02_crystal_seam_visual_frontend_test.gd"
const NORTH:=Vector2i(7,4)
const SOUTH:=Vector2i(7,12)
const NF:=Vector2i(7,5)
const SF:=Vector2i(6,12)

func tile_at(p:Vector2i,left:int)->MeshInstance3D:
	var w=g.world
	assert(w.kinds[p]=="crystal" and w._terrain_crystal_snapshot.get(p)==left and w.terrain.has(p))
	var tile:MeshInstance3D=w.terrain[p]
	assert(tile.position==Vector3(p.x,0,p.y) and tile.get_meta("staged_crystal_units")==left)
	return tile

func hover_at(p:Vector2i,left:int):
	var at:=aim(p);assert(at.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=at;root.push_input(motion,true);g._process(0.)
	hover_reserve(left)

func effects()->Array:
	return g.world._collapse_bursts.filter(func(b):return is_instance_valid(b.node) and b.node.get_meta("staged_crystal_yield",false))

func cold_guard():
	assert(effects().is_empty() and g._excavation_slot_events.all(func(e):return e.is_empty()))

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "hidden" in a:
		# Explicit renderer-only fixture: actual M17 surveyed both cells at
		# launch. This tests that another known vein cannot expose a hidden one.
		var hidden:=Sim.new();hidden.load_mission(Campaign.mission("m17"));hidden.fog_enabled=true
		hidden.revealed[NORTH]=true;hidden.revealed.erase(SOUTH);g.world.render(hidden,0.)
		assert(g.world.kinds[SOUTH]=="fog" and not g.world.terrain.has(SOUTH) and not g.world._terrain_crystal_snapshot.has(SOUTH))
		var revision:int=g.world.terrain_revision();var north:=tile_at(NORTH,4)
		hidden.staged_seams[SOUTH]=2;g.world.render(hidden,0.)
		assert(g.world.terrain_revision()==revision and g.world.terrain[NORTH]==north and not g.world.terrain.has(SOUTH) and not g.world._terrain_crystal_snapshot.has(SOUTH))
		hidden.staged_seams[NORTH]=3;g.world.render(hidden,0.)
		assert(g.world.terrain_revision()==revision+1 and tile_at(NORTH,3)!=north and not g.world.terrain.has(SOUTH))
		print("M17_CRYSTAL_PAIR_HIDDEN_RENDER_FIXTURE_OK hidden reserve does not invalidate visible neighbor");quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m17" and s.resource_priority.get("staged_crystal_pair",[])==[NORTH,SOUTH] and not s.auto_collect)
	cold_guard()
	if "simultaneous" in a:
		var n:=tile_at(NORTH,4);var q:=tile_at(SOUTH,4)
		var nt:=n.mesh.surface_get_arrays(1);var qt:=q.mesh.surface_get_arrays(1)
		hover_at(NORTH,4);hover_at(SOUTH,4)
		g.world.focus_cell(Vector2i(7,8),17.,-.7);g.world.render(s,0.)
		for f in [NF,SF]:assert(g._world_audio_weight(Vector3(f.x,.25,f.y))>.001,"Both actual faces audible in overview")
		var rev:int=g.world.terrain_revision()
		s.staged_seam_yielded.connect(func(p,f,l):yields.append([s.elapsed_ticks,p,f,l]))
		clock_until("two real simultaneous physical cuts",func():return s.staged_seam_remaining(NORTH)==3 and s.staged_seam_remaining(SOUTH)==3,30.)
		assert(yields==[[s.elapsed_ticks,NORTH,NF,3],[s.elapsed_ticks,SOUTH,SF,3]])
		assert(g.world.terrain_revision()==rev+2 and tile_at(NORTH,3)!=n and tile_at(SOUTH,3)!=q)
		assert(tile_at(NORTH,3).mesh.surface_get_arrays(1)==nt and tile_at(SOUTH,3).mesh.surface_get_arrays(1)==qt)
		var fx:=effects();assert(fx.size()==2 and fx.map(func(b):return b.cell)==[NF,SF])
		for b in fx:
			var bits:Array=b.node.get_meta("motion").bits
			assert(bits.filter(func(bit):return str(bit.node.name).begins_with("CrystalShard")).size()==4)
		# Headless has no stream playback. Inspect the actual dispatch records
		# and the physical spatial voice nodes, not a purported PCM capture.
		var found:Array=[]
		for i in g._excavation_slot_events.size():
			var e:Dictionary=g._excavation_slot_events[i]
			if e.is_empty() or e.tick!=s.elapsed_ticks:continue
			assert(e.cue=="dig" and e.cell in [NF,SF])
			var voice:AudioStreamPlayer2D=g._excavation_voices[i]
			assert(voice.position==e.position and is_equal_approx(voice.volume_db,e.gain))
			assert(absf(e.gain-e.base_gain+3.0103)<.001)
			found.append(e)
		assert(found.size()==2 and found[0].position.distance_to(found[1].position)>10.)
		assert(g._excavation_voices.size()==4 and g._sound_bank.get_stream("dig")!=null)
		var pre:=0.;var after:=0.
		for e in found:
			pre+=pow(db_to_linear(e.base_gain),2.);after+=pow(db_to_linear(e.gain),2.)
		assert(absf(after/pre-.5)<.001)
		print("M17_CRYSTAL_PAIR_SIMULTANEOUS_VISUAL_OK tick=",s.elapsed_ticks," two independent geometry revisions/positions & 2 bursts, audio dispatch voices 2/4, -3.0103dB each, power ratio ",after/pre," screen separation ",found[0].position.distance_to(found[1].position));quit();return
	assert("asymmetric" in a)
	var n:=tile_at(NORTH,3);var q:=tile_at(SOUTH,2);var nq_id:=n.get_instance_id();var qt:=q.mesh.surface_get_arrays(1)
	hover_at(NORTH,3);hover_at(SOUTH,2)
	var rev:int=g.world.terrain_revision()
	clock_until("south alone physically reaches its last reserve",func():return s.staged_seam_remaining(SOUTH)==1,45.)
	assert(s.staged_seam_remaining(NORTH)==3 and g.world.terrain_revision()==rev+1 and tile_at(NORTH,3).get_instance_id()==nq_id and tile_at(SOUTH,1)!=q)
	assert(tile_at(SOUTH,1).mesh.surface_get_arrays(1)==qt)
	hover_reserve(1)
	var fx:=effects();assert(fx.size()==1 and fx[0].cell==SF)
	hover_at(NORTH,3);hover_at(SOUTH,1)
	assert(s.crystals==2 and s.delivered_crystals==0)
	key(KEY_F5);assert(Save.read_slot().state.staged_seams[NORTH]==3 and Save.read_slot().state.staged_seams[SOUTH]==1)
	print("M17_CRYSTAL_PAIR_ASYMMETRIC_VISUAL_OK cold3/2, only south revision then stationary hover1 while north same instance3, physical source, no replay");quit()
