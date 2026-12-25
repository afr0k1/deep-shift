extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
func go():
 root.size=Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
 var args:=OS.get_cmdline_user_args()
 var m09:bool="m09" in args
 var id:="m09" if m09 else "m05"
 for i in range(1,9 if m09 else 5):g.completed.append("m%02d"%i)
 g._show_menu();await process_frame;await launch_row(8 if m09 else 4);g.set_process(false);g._process(0.)
 var source:=Vector2i(8,12) if m09 else Vector2i(6,6)
 var landing:=Vector2i(7,13) if m09 else Vector2i(5,6)
 var ceiling:=Vector2i(6,7)
 assert(g.current_id==id and g.sim.revealed.has(source) and g.sim.revealed.has(landing))
 print("EARLY_START ",id," tools=",g.sim.workers.map(func(w):return [w.cell,w.get("tools",[])])," hazard=",g.sim.collapse_sources[source])
 cell(source,KEY_H)
 var first_brace:=-1.;var first_fall:=-1.;var first_ceiling:=-1.;var first_fetch:=-1.;var acquired:=-1.
 for i in 1200:
  g._process(1./30.)
  var elapsed:float=g.sim.elapsed_ticks/30.
  if first_fetch<0 and g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="hammer"):first_fetch=elapsed
  if acquired<0 and g.sim.workers.any(func(w):return w.get("tools",[]).has("hammer")):acquired=elapsed
  if first_brace<0 and g.sim.reinforced_walls.has(source):first_brace=elapsed
  if first_fall<0 and g.sim.rubble_depth.get(landing,0)>0:first_fall=elapsed
  if not m09 and first_ceiling<0 and g.sim.rubble_depth.get(ceiling,0)>0:first_ceiling=elapsed
 print("EARLY_BRACE_OUTCOME ",id," strict=",g.sim.strict_tools," auto=",g.sim.automatic_field_tools()," first_fetch_ticks30=",first_fetch," acquisition_ticks30=",acquired," brace_ticks30=",first_brace," first_fall_ticks30=",first_fall," ceiling_fall_ticks30=",first_ceiling," sim_active=",g.sim.elapsed_active_seconds()," depth=",g.sim.rubble_depth.get(landing,0)," source=",g.sim.collapse_sources.get(source,{})," ceiling=",g.sim.rubble_depth.get(ceiling,0))
 assert(first_brace>=0,"brace should eventually be fitted")
 if not g.sim.automatic_field_tools():
  assert(first_brace<7.)
  if m09:assert(g.sim.rubble_depth.get(landing,0)==1 and g.sim.collapse_sources[source].bursts==2)
  else:assert(first_ceiling<0 and g.sim.rubble_depth.get(landing,0)==0 and g.sim.rubble_depth.get(ceiling,0)==0)
  print("EARLY_BRACE_LEGACY_ROUTE_OK ",id," exact authored hazard strategy retained")
 else:
  # This is an experimental flag comparison, never a production change.
  assert(first_fetch>=0 and acquired>0 and first_brace>acquired)
  print("EARLY_BRACE_EXPERIMENTAL_RESULT ",id)
 quit()
