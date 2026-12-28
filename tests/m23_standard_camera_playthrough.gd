extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
var resumed:=false
var max_slugs:=0
var lost_power:=false
func signature()->Array:
 return [g.sim.crystals,g.sim.delivered_crystals,g.sim.elapsed_ticks,g.sim.stock_slug.duplicate(true),g.sim.slug_drains.duplicate(true),g.sim.workers.duplicate(true),g.sim.piles.duplicate(true),g.sim.oxygen_remaining]
func go():
 root.size=Vector2i(1280,720)
 g=Game.instantiate();root.add_child(g);await process_frame
 assert(Campaign.entry("m23",g.completed).unlocked);await launch_row(22)
 assert(g.current_id=="m23" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
 assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
 var powered:bool="--powered" in OS.get_cmdline_user_args()
 if powered:
  cell(Vector2i(2,8),KEY_3)
  clock_until("live power station",func():return g.sim.structures.get(Vector2i(2,8),{}).get("powered",false),40.)
  cell(Vector2i(1,8),KEY_5)
  assert(g.sim.structures.get(Vector2i(1,8),{}).get("powered",false))
 for c in ([Vector2i(10,15),Vector2i(21,17)] if powered else [Vector2i(10,6),Vector2i(21,12)]):
  point(c);clock_until("gate "+str(c),func():return g.sim.cells[c] in ["floor","rubble"],50.)
 for wave in 140:
  if g.sim.finished or g.sim.failed:break
  var choices:Array=[]
  for c in g.sim.revealed:
   if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
  choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
  for c in choices.slice(0,maxi(0,8-g.sim.queued.size())):point(c)
  for step in 150:
   if g.sim.finished or g.sim.failed:break
   g._process(1./30.);frame+=1
   max_slugs=maxi(max_slugs,g.sim.monsters.filter(func(m):return m.kind=="slug" and m.state!="gone").size())
   lost_power=lost_power or not g.sim.slug_drains.is_empty()
   if not resumed and g.sim.crystals>=21:
    var snapshot:=signature()
    key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
    input_click(g.pause_menu._save.get_global_rect().get_center())
    print("SAVE actual ",g.pause_menu._status.text," file=",FileAccess.file_exists(Save.SLOT))
    assert(Save.read_slot().get("state",{}).get("crystals",-1)==snapshot[0])
    for b in g.pause_menu._buttons:
     if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
    await process_frame
    assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
    assert(g.world.visible and g.current_id=="m23" and signature()==snapshot)
    resumed=true
 assert(resumed and g.sim.finished and not g.sim.failed and g.sim.crystals==45 and max_slugs>0)
 if powered:assert(lost_power)
 var frozen=signature()
 for i in 200:g._process(1./30.)
 assert(frozen==signature())
 print("M23_SCREEN_OK powered=",powered," seconds=",frame/30.," slugs=",max_slugs," outage=",lost_power," stored=",g.sim.crystals," delivered=",g.sim.delivered_crystals," repelled=",g.sim.monsters_repelled)
 quit()
func point(c:Vector2i):
 for i in 95:
  var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
  if Rect2(330,120,570,360).has_point(p):break
  if p.x<330:key(KEY_LEFT)
  elif p.x>900:key(KEY_RIGHT)
  elif p.y<120:key(KEY_UP)
  else:key(KEY_DOWN)
  g.world.render(g.sim,0.)
 for rotation in 12:
  if screen_cell(c).is_finite():break
  key(KEY_Q);g.world.render(g.sim,0.)
 if screen_cell(c).is_finite():cell(c,KEY_1)
 else: print("OCCLUDED this pass ",c)
