extends "support/screen_player.gd"
const Depot:=Vector2i(2,3)
const Station:=Vector2i(1,3)
const Support:=Vector2i(1,2)
func go():
 root.size=Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m04",g.completed).unlocked);await launch_row(3)
 assert(g.current_id=="m04" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
 assert(g.world._frozen_geology)
 var boot_counts:Dictionary={}
 g.world.miner_footfall.connect(func(_cell,medium): boot_counts[medium]=int(boot_counts.get(medium,0))+1)

 assert(g.hud._objective.tooltip_text.contains("воздух") or g.hud._objective.text.contains("воздух"))
 captures=DisplayServer.get_name()!="headless"
 var recruit:bool="--solo" not in OS.get_cmdline_user_args()
 if recruit:
  cell(Depot,KEY_1);await process_frame
  var recruit_button=g.hud._reinforcement_button
  assert(recruit_button.is_visible_in_tree() and not recruit_button.disabled)
  input_click(recruit_button.get_global_rect().get_center())
  clock_until("crew arrival",func():return g.sim.workers.size()==3,10.)
 assert(is_equal_approx(g.sim.oxygen_rate(),-1.5 if recruit else -1.))
 clock_until("low air",func():return g.sim.oxygen_remaining<=15.,160.)
 assert(g.hud._oxygen.text.contains("Мало воздуха") or g.hud._oxygen.text.contains("Воздух"))
 var frozen:=float(g.sim.oxygen_remaining);key(KEY_ESCAPE);assert(g.pause_menu.visible)
 for i in 200:g._process(1./30.)
 assert(is_equal_approx(frozen,g.sim.oxygen_remaining));key(KEY_ESCAPE)
 clock_until("oxygen exhausted",func():return g.sim.failed,35.)
 assert(g.sim.oxygen_remaining==0. and not g.sim.finished and g.hud._victory.visible)
 print("M04_LOSS crew=",g.sim.workers.size()," sim=",g.sim.elapsed_active_seconds()," reason=",g.hud._result.text)
 assert(g.hud._report_heading.text=="Воздух закончился" and g.hud._result.text.contains("генератор"))
 await check_ledger("0%",g.sim.workers.size())
 await shot("air-failure")
 await process_frame;input_click(g.hud._report_replay.get_global_rect().get_center());await process_frame
 assert(g.current_id=="m04" and not g.sim.failed and g.sim.oxygen_remaining>84.)
 cell(Station,KEY_3)
 clock_until("generator powered",func():return g.sim.structures.get(Station,{}).get("powered",false),50.)
 assert(g.sim.oxygen_rate()<0 and not g.sim.finished);cell(Support,KEY_5)
 clock_until("first support shipment",func():return g.sim.construction_sites.get(Support,{}).get("delivered",0)>=1,40.)
 assert(not g.sim.finished and g.sim.oxygen_rate()<0.)
 await shot("air-construction")
 clock_until("air support operational",func():return g.sim.finished,70.)
 assert(g.sim.structures[Support].powered and not g.sim.failed and g.sim.delivered_crystals==0 and g.hud._victory.visible)
 print("M04_WIN air=",g.sim.oxygen_remaining," sim=",g.sim.elapsed_active_seconds()," result=",g.hud._result.text)
 assert(g.hud._result.text.contains("жизнеобеспечения запитана"))
 await check_ledger("%d%%"%roundi(g.sim.oxygen_remaining/g.sim.oxygen_capacity*100.),g.sim.active_worker_count())
 await shot("air-win")
 print("ICE_EXPEDITION_FOOTFALL ",g.current_id," ",boot_counts)
 assert(boot_counts.get("frost",0)>0 and g.world._frozen_geology)
 quit()

func check_ledger(air:String,crew:int):
 var h=g.hud;var s=g.sim;var state:=[s.elapsed_ticks,s.crystals,s.ore,s.delivered_crystals,s.oxygen_remaining,s.workers.duplicate(true)]
 assert(not h._ledger.visible and h._ledger_button.is_visible_in_tree());input_click(h._ledger_button.get_global_rect().get_center());await process_frame
 assert(h._ledger.is_visible_in_tree() and h._ledger.text.contains("Остаток воздуха: "+air) and h._ledger.text.contains("В строю: %d"%crew))
 assert(s.expedition_walls_opened()==0 and h._ledger.text.contains("Стен вскрыто работами: 0"))
 for dim in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
  root.size=dim;await process_frame
  for density in ["compact","auto","large"]:
   h.set_ui_scale(density);await process_frame
   var pane:Rect2=h._victory.get_global_rect();var used:Array=[]
   assert(root.get_visible_rect().encloses(pane))
   for c in [h._ledger_button,h._report_badge,h._report_heading,h._result,h._ledger,h._report_runtime,h._report_survey,h._report_replay,h._report_menu]:
    var box:Rect2=c.get_global_rect();assert(pane.encloses(box) and used.all(func(r):return not r.intersects(box)),str([dim,density,c.text,box]));used.append(box)
   for line in h._ledger.text.split("\n"):
    assert(h._ledger.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,h._ledger.get_theme_font_size("font_size")).x<h._ledger.size.x)
 print("M04_LEDGER_REAL ",h._ledger.text)
 root.size=Vector2i(1280,720);h.set_ui_scale("auto");await process_frame
 input_click(h._ledger_button.get_global_rect().get_center());await process_frame;assert(not h._ledger.visible)
 assert(state==[s.elapsed_ticks,s.crystals,s.ore,s.delivered_crystals,s.oxygen_remaining,s.workers])
