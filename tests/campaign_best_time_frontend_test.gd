extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
func go():
 root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
 var args:=OS.get_cmdline_user_args()
 var prior:int=g.best_mission_ticks.get("m05",-1)
 if "map" in args or "legacy" in args:
  assert("m05" in g.completed)
  if "legacy" in args:assert(g.best_mission_ticks.is_empty())
  await check_map(prior)
  assert((prior>0)==("map" in args));print("M05_COLD_MAP ",prior);quit();return
 input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
 var s=g.sim;assert(g.current_id=="m05" and not s.finished and s.delivered_crystals==4)
 var remaining:int=s.elapsed_ticks
 print("M05_COLD_UNTOUCHED ",[remaining,s.delivered_crystals,g.paused,s.workers[0].state])
 if "slow" in args:
  for i in 300:g._process(1./30.)
 for wave in 35:
  if s.finished or s.failed:break
  var choices:Array=[]
  for c in s.revealed:
   if s.cells[c] in ["crystal","wall"] and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
  choices.sort_custom(func(i,j):return (s.cells[i]=="crystal") if s.cells[i]!=s.cells[j] else i.distance_squared_to(s.base)<j.distance_squared_to(s.base))
  for c in choices.slice(0,3):
   g.world.focus_cell(c,8.,-.7);g.world.render(s,0.);cell(c,KEY_1)
  for i in 120:g._process(1./30.)
 assert(s.finished,str([s.delivered_crystals,s.goal,s.revealed.size(),s.failed]))

 var ticks:int=s.elapsed_ticks;var expected:int=mini(prior,ticks) if prior>0 else ticks
 assert(ticks>0 and g.best_mission_ticks.m05==expected and g.completed.has("m05"))
 var cfg:=ConfigFile.new();assert(cfg.load(g.SAVE_PATH)==OK and cfg.get_value("campaign","best_mission_ticks").m05==expected)
 input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
 await check_map(expected);print("M05_REAL_BEST ",[prior,ticks,expected]);quit()
func check_map(best:int):
 if g.menu._page!="map":
  if g.menu._page=="home":
   for n in g.menu._content.get_children():
    if n is Button and n.text=="Кампания":input_click(n.get_global_rect().get_center());await process_frame;break
  var map_button:Button
  for n in g.menu._content.get_children():
   if n is Button and n.text.contains("Карта"):map_button=n
  assert(map_button!=null);input_click(map_button.get_global_rect().get_center());await process_frame
 assert(g.menu._page=="map")
 var b:Button=g.menu._rows[4];b.grab_focus();await process_frame;input_click(b.get_global_rect().get_center());await process_frame
 var h:Label=g.menu._brief.get_child(0).get_child(0)
 assert(h.text.contains("ПРОЙДЕНО") and h.text.contains("Лучшее время")== (best>0) and b.tooltip_text.contains("Лучшее время")== (best>0))
 if best>0:
  assert(h.text.contains(g.menu._best_time("m05")) and b.tooltip_text.contains(g.menu._best_time("m05")))
  for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
   root.size=size;await process_frame
   assert(root.get_visible_rect().encloses(h.get_global_rect()) and h.get_theme_font("font").get_string_size(h.text,HORIZONTAL_ALIGNMENT_LEFT,-1,h.get_theme_font_size("font_size")).x<=h.size.x)
