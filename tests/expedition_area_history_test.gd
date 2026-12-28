extends SceneTree
const Game=preload("res://game/main.tscn")
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const START:=Vector2i(0,0)
const GATE:=Vector2i(2,0)
const INNER:=Vector2i(3,0)
const WATER:=Vector2i(5,0)
const LANDING:=Vector2i(6,0)

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false)
	var sim=game.sim
	game.current_id="m01"
	sim.load_mission({"rows":["BW#..~..S","SS#..~..S","SSSSSSSSS"],"goal":99})
	sim.fog_enabled=true;sim.revealed.clear();sim.start_expedition_area_history()
	game._last_fog_state=-1
	game._update_fog()
	assert(sim.expedition_areas_discovered()==0 and sim.expedition_area_history.seen=={START:false})
	assert(sim.expedition_area_history.membership[INNER]==INNER and sim.expedition_area_history.membership[LANDING]==LANDING)
	assert(not sim.expedition_area_history.membership.has(GATE))
	# A genuine completed work order opens an original inner component.
	sim.toggle_job(GATE);sim.advance(10.);game._update_fog()
	assert(sim.expedition_walls_opened()==1 and sim.expedition_areas_discovered()==1)
	assert(sim.expedition_area_history.seen=={START:false,INNER:true})
	# A #160 save may contain wall history without region history. Keep
	# the walls, do not reconstruct the missing earlier region events.
	var checkpoint:=Save.capture("area-fixture",sim)
	assert(Save.restore(Sim.new(),checkpoint))
	var legacy:=checkpoint.duplicate(true);legacy.state.erase("expedition_area_history")
	var restored:=Sim.new()
	assert(Save.restore(restored,legacy) and restored.expedition_walls_opened()==1 and restored.expedition_areas_discovered()==-1)
	# Reject inconsistent components, impossible coordinates, never-surveyed
	# earned areas, incorrect scalar type and region history on no-fog maps.
	var bad:=checkpoint.duplicate(true);bad.state.expedition_area_history.membership[INNER]=START
	assert(not Save.restore(restored,bad))
	bad=checkpoint.duplicate(true)
	var altered:Dictionary={}
	for point in bad.state.expedition_area_history.membership:altered[point]="floor"
	altered[GATE]="floor"
	bad.state.expedition_area_history.membership=Sim.expedition_area_membership(altered,sim.width,sim.height)
	bad.state.expedition_area_history.seen={START:false}
	# Even a topologically coherent forgery cannot make a recorded dug wall original floor.
	assert(not Save.restore(restored,bad))
	bad=checkpoint.duplicate(true);bad.state.expedition_area_history.membership[Vector2i(99,99)]=INNER
	assert(not Save.restore(restored,bad))
	bad=checkpoint.duplicate(true);bad.state.expedition_area_history.seen[LANDING]=true
	assert(not Save.restore(restored,bad))
	bad=checkpoint.duplicate(true);bad.state.expedition_area_history.seen[INNER]=1
	assert(not Save.restore(restored,bad))
	bad=checkpoint.duplicate(true);bad.state.expedition_area_history.primed=false
	assert(not Save.restore(restored,bad))
	bad=checkpoint.duplicate(true);bad.state.fog_enabled=false
	assert(not Save.restore(restored,bad))
	assert(restored.expedition_walls_opened()==1 and restored.expedition_areas_discovered()==-1)
	# Controlled fog fixture: present a boat's actual water frontier;
	# its adjacent shore cell is visible, but the dry region is not yet
	# surveyed by a ground flood. Then present its dry disembarkation.
	var worker:Dictionary=sim.workers[0]
	worker.vehicle="rapid_rider";worker.cell=WATER;worker.pos=Vector2(WATER)
	game._update_fog()
	assert(sim.revealed.has(LANDING) and sim.expedition_areas_discovered()==1)
	worker.vehicle="";worker.cell=LANDING;worker.pos=Vector2(LANDING)
	game._update_fog()
	assert(sim.expedition_areas_discovered()==2 and sim.expedition_area_history.seen[LANDING])
	worker.cell=INNER;worker.pos=Vector2(INNER);game._update_fog()
	worker.cell=LANDING;worker.pos=Vector2(LANDING);game._update_fog()
	assert(sim.expedition_areas_discovered()==2)
	# No-fog has no meaningful discovery count. Separate initial workers
	# in already accessible components are both excluded from the count.
	sim.load_mission({"rows":["BW#W."],"goal":99});sim.fog_enabled=false;sim.start_expedition_area_history()
	assert(sim.expedition_areas_discovered()==-2 and sim.expedition_area_history.is_empty())
	sim.fog_enabled=true;sim.revealed.clear();sim.start_expedition_area_history()
	game._last_fog_state=-1;game._update_fog()
	assert(sim.expedition_areas_discovered()==0 and sim.expedition_area_history.seen.size()==2)
	assert(sim.expedition_area_history.seen.values().all(func(earned):return not earned))
	print("EXPEDITION_AREA_FIXTURE_OK true drill first new region, initial dry regions excluded, controlled boat/water adjacency no award before landing, repeat visits unchanged, no-fog N/A, independent #160 wall history, malformed regions rejected")
	quit()
