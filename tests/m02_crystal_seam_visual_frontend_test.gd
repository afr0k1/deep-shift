extends "res://tests/selected_driller_hold_frontend_test.gd"
const TARGET:=Vector2i(12,7)
const FACE:=Vector2i(11,7)
const Sim=preload("res://game/mine_sim.gd")
var yields:Array=[]
var pickups:Array=[]
func shape(left:int)->ArrayMesh:
	var world=g.world
	assert(world.terrain.has(TARGET) and world.kinds[TARGET]=="crystal" and world._terrain_crystal_snapshot.get(TARGET)==left)
	var tile:MeshInstance3D=world.terrain[TARGET]
	assert(tile.get_meta("staged_crystal_units")==left and tile.mesh.get_surface_count()==3)
	return tile.mesh
func hover_wall():
	var p:=aim(TARGET);assert(p.is_finite())
	var motion:=InputEventMouseMotion.new();motion.position=p;root.push_input(motion,true);g._process(0.)
func hover_reserve(left:int):
	assert(g.world._field_tip.is_visible_in_tree() and g.world._field_tip.text.contains("осталось %d из 4"%left),g.world._field_tip.text)
func actual_yield_effect(left:int):
	var s=g.sim
	assert(yields.back()==[s.elapsed_ticks,FACE,left])
	var fx:Array=g.world._collapse_bursts.filter(func(b):return is_instance_valid(b.node) and b.node.get_meta("staged_crystal_yield",false))
	assert(fx.size()==1 and fx[0].cell==FACE)
	var bits:Array=fx[0].node.get_meta("motion").bits
	assert(bits.size()==10 and bits.filter(func(bit):return str(bit.node.name).begins_with("CrystalShard")).size()==4)
	var cues:Array=g._excavation_slot_events.filter(func(e):return not e.is_empty() and e.tick==s.elapsed_ticks)
	assert(cues.filter(func(e):return e.cell==FACE and e.cue=="dig").size()==1)
	assert(pickups.is_empty() and s.crystals==0 and s.delivered_crystals==0)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);var a:=OS.get_cmdline_user_args()
	if "fog_fixture" in a:
		# Renderer-unit visibility fixture only, not a played campaign state.
		# The real M02 optional vein is already reachable and surveyed at start.
		var hidden:=Sim.new();hidden.load_mission(Campaign.mission("m02"));hidden.fog_enabled=true;hidden.revealed.clear()
		assert(hidden.cells[TARGET]=="crystal" and hidden.staged_seam_remaining(TARGET)==4)
		g.world.render(hidden,0.);assert(g.world.kinds[TARGET]=="fog" and not g.world.terrain.has(TARGET) and not g.world._terrain_crystal_snapshot.has(TARGET))
		var revision:int=g.world.terrain_revision()
		hidden.staged_seams[TARGET]=2
		g.world.render(hidden,0.)
		assert(g.world.terrain_revision()==revision and g.world.kinds[TARGET]=="fog" and not g.world.terrain.has(TARGET) and g.world._terrain_crystal_snapshot.is_empty())
		print("M02_CRYSTAL_SEAM_FOG_FIXTURE_OK hidden reserve does not sample a mesh, allocate count or invalidate terrain");quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g._process(0.)
	var s=g.sim
	assert(g.current_id=="m02" and s.resource_priority.staged_crystal_cell==TARGET and s.revealed.has(TARGET) and not s.auto_collect)
	assert(g.world._collapse_bursts.filter(func(b):return is_instance_valid(b.node) and b.node.get_meta("staged_crystal_yield",false)).is_empty())
	var left:int=4 if "first" in a else 3
	assert(s.staged_seam_remaining(TARGET)==left and s.crystals==0 and s.delivered_crystals==0 and s.piles.get(FACE,{}).get("crystal",0)==4-left)
	assert(g._sound_bank.get_stream("dig")!=null)
	s.staged_seam_yielded.connect(func(p,foot,remaining):if p==TARGET:yields.append([s.elapsed_ticks,foot,remaining]))
	s.resource_handled.connect(func(c,p):if c=="pickup_crystal" or c=="deposit_crystal":pickups.append([c,p]))
	hover_wall();hover_reserve(left)
	var initial:ArrayMesh=shape(left)
	var host:Array=initial.surface_get_arrays(1)
	var initial_count:int=initial.surface_get_array_len(2)
	var pick:float=g.world.terrain[TARGET].get_meta("pick_height")
	if "first" in a:
		clock_until("real first crystal yield and visible reserve change",func():return s.staged_seam_remaining(TARGET)==3,65.)
		var next:=shape(3);assert(next.surface_get_arrays(1)==host and next.surface_get_array_len(2)<initial_count and g.world.terrain[TARGET].get_meta("pick_height")==pick)
		# No aim or mouse motion here: the stationary hover reads the real new count.
		hover_reserve(3);actual_yield_effect(3)
		key(KEY_F5);assert(Save.read_slot().state.staged_seams[TARGET]==3)
		print("M02_CRYSTAL_SEAM_VISUAL_FIRST_OK full vertices=",initial_count," remaining3=",next.surface_get_array_len(2)," tick=",s.elapsed_ticks," stationary hover; physical shard effect/dig cue once");quit();return
	assert("rest" in a and left==3)
	var before:Array=[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.revealed.duplicate(true),s.workers.duplicate(true)]
	hover_wall();hover_reserve(3)
	assert(before==[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.revealed,s.workers])
	var counts:Array[int]=[initial_count]
	for k:int in [2,1,0]:
		clock_until("real physical reserve "+str(k),func():return s.staged_seam_remaining(TARGET)==k,90.)
		actual_yield_effect(k)
		if k>0:
			var next:=shape(k);assert(next.surface_get_arrays(1)==host and next.surface_get_array_len(2)<counts.back() and g.world.terrain[TARGET].get_meta("pick_height")==pick)
			counts.append(next.surface_get_array_len(2));hover_reserve(k)
		else:
			assert(s.cells[TARGET]=="rubble" and g.world.kinds[TARGET]=="rubble" and not g.world._terrain_crystal_snapshot.has(TARGET) and not g.world.terrain[TARGET].has_meta("staged_crystal_units"))
			assert(not g.world._field_tip.is_visible_in_tree() or not g.world._field_tip.text.contains("Жила энергокристаллов"))
	assert(s.piles[FACE].crystal==4 and pickups.is_empty() and yields.size()==3)
	print("M02_CRYSTAL_SEAM_VISUAL_COLD_OK no effect replay, host unchanged from remaining3 through1, nested visual counts=",counts," then real rubble; exactly 3 subsequent physical shard events and dig impacts, loose4 no stock");quit()
