extends "res://tests/campaign_field_belt_frontend_test.gd"
const POST:=Vector2i(5,7)
const SEAM:=Vector2i(6,7)
const NEXT:=Vector2i(5,5)
func go():
 await setup()
 var args:=OS.get_cmdline_user_args()
 if "prior" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.current_id=="m25" and g.sim.pusher_available() and not g.sim.resource_priority.has("field_guard_duty") and g.sim.workers[0].tools.has("pusher"))
  input_click(g.hud._defense_button.get_global_rect().get_center());await process_frame
  assert(g.sim.defense_alert_active and not g.sim._guard_on_duty(g.sim.workers[0]))
  key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("field_guard_duty"))
  print("M25_GUARD_PRIOR_SLOT_OK prior Pusher capability, no retroactive guard flag")
  quit();return
 if "cargo-read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.sim.defense_alert_active and g.sim.workers[0].state=="hauling" and g.sim.workers[0].cargo=="crystal" and g.sim.workers[0].tools.has("freezer"))
  var stock:int=g.sim.crystals
  clock_until("already carried crystal genuinely delivered",func():return g.sim.crystals==stock+1 and g.sim.workers[0].state=="idle",20.)
  assert(g.sim.workers[0].cargo.is_empty() and g.sim.defense_alert_active and g.sim._guard_on_duty(g.sim.workers[0]))
  g.world.focus_cell(g.sim.workers[0].cell,7.,-.7);g.world.render(g.sim,0.)
  # The worker may be inside the depot hull; inspect by the existing miner event.
  g.world.miner_pressed.emit(0);g._process(0.);await process_frame
  assert(g.hud._miner_label.text.contains("На посту"))
  print("M25_GUARD_CARGO_COLD_OK no lost ore or crystal, delivered exactly one then reserved on duty")
  quit();return
 if "read" in args:
  input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
  assert(g.sim.defense_alert_active and g.sim.workers[0].tools.has("freezer") and g.sim.workers[0].cell==POST and g.sim.workers[0].state=="idle")
  assert(g.sim.workers.any(func(w):return w.target==SEAM and w.state in ["moving","digging"]))
  assert(g.sim.workers[0].target!=SEAM)
  g.world.focus_cell(POST,7.,-.7);g.world.render(g.sim,0.)
  assert(select_worker(0));g._process(0.);assert(g.hud._miner_label.text.contains("На посту"))
  var alert:Button=g.hud._defense_button;input_click(alert.get_global_rect().get_center());await process_frame
  assert(not g.sim.defense_alert_active)
  var choices:Array=[]
  for c:Vector2i in g.sim.revealed:
   if c==SEAM or g.sim.cells.get(c)!="crystal":continue
   var path=g.sim._route(g.sim.workers[0].cell,c,true)
   if path==null:continue
   var best:int=path.size()
   if g.sim.workers.slice(1).all(func(w):
    if w.state!="idle":return true
    var r=g.sim._route(w.cell,c,true)
    return r==null or r.size()>best):choices.append([best,c])
  assert(not choices.is_empty())
  choices.sort_custom(func(a,b):return a[0]<b[0]);var next:Vector2i=choices[0][1]
  print("GUARD_RELEASE_CHOICES ",choices)
  g.world.focus_cell(next,7.,-.7);g.world.render(g.sim,0.);cell(next,KEY_1)
  clock_until("released guard resumes work",func():return g.sim.workers[0].target==next and g.sim.workers[0].state in ["moving","digging"],5.)
  print("GUARD_RELEASE worker0=",g.sim.workers[0].state," target=",g.sim.workers[0].target," all=",g.sim.workers.map(func(w):return [w.state,w.target]))
  assert(g.sim.workers[0].target==next and g.sim.workers[0].state in ["moving","digging"])
  print("M25_GUARD_DUTY_REAL_OK off restores regular active duty, cold alarm reservation")
  quit();return
 for i in range(1,25):g.completed.append("m%02d"%i)
 g._show_menu();await process_frame;await launch_row(24);g.set_process(false);g._process(0.)
 assert(g.current_id=="m25" and g.sim.defense_alert_enabled)
 g.hud.priority_requested.emit("toggle_auto_collect")
 assert(select_worker(0))
 input_click(g.hud._miner_buttons["freezer"][0].get_global_rect().get_center());await process_frame
 clock_until("actual defender kit",func():return g.sim.workers[0].tools.has("freezer"),18.)
 assert(select_worker(0));g.world.ground_command.emit(POST)
 clock_until("physical guard position",func():return g.sim.workers[0].cell==POST and g.sim.workers[0].state=="idle",25.)
 print("GUARD_READY ",g.sim.workers.map(func(w):return [w.cell,w.state])," seam=",g.sim.cells.get(SEAM)," next=",g.sim.cells.get(NEXT))
 assert(g.sim.revealed.has(SEAM) and g.sim.revealed.has(NEXT))
 if "cargo-write" in args:
  assert(select_worker(0))
  var pile:=Vector2i(5,6);assert(g.sim.piles.has(pile))
  g.world.focus_cell(pile,7.,-.7);g.world.render(g.sim,0.)
  var pos:=screen_cell(pile);assert(pos.is_finite())
  for down in [true,false]:
   var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_RIGHT;event.position=pos;event.pressed=down;event.shift_pressed=down;root.push_input(event,true)
  assert(g.sim.workers[0].state=="collecting" and g.sim.workers[0].get("personal_pickup",false))
  clock_until("guard is carrying actual crystal",func():return g.sim.workers[0].state=="hauling" and g.sim.workers[0].cargo=="crystal",15.)
  var cargo_path:Array=g.sim.workers[0].path.duplicate();var stock:int=g.sim.crystals
  input_click(g.hud._defense_button.get_global_rect().get_center());await process_frame
  assert(g.sim.defense_alert_active and g.sim.workers[0].state=="hauling" and g.sim.workers[0].cargo=="crystal" and g.sim.workers[0].path==cargo_path and g.sim.crystals==stock)
  key(KEY_F5);assert(Save.read_slot().state.workers[0].cargo=="crystal")
  print("M25_GUARD_CARGO_SAVED actual committed crystal hauling not cancelled by alarm")
  quit();return
 var alert:Button=g.hud._defense_button;input_click(alert.get_global_rect().get_center());await process_frame
 assert(g.sim.defense_alert_active)
 if "auto-haul" in args:
  var pile:=Vector2i(5,6);assert(g.sim.piles.has(pile))
  g.world.focus_cell(pile,7.,-.7);g.world.render(g.sim,0.);cell(pile,KEY_G)
  clock_until("unarmed worker claims crystal",func():return g.sim.workers.slice(1).any(func(w):return w.state=="collecting" and w.pile_cell==pile),5.)
  assert(g.sim.workers[0].state=="idle" and g.sim.workers[0].cell==POST)
  var stock:int=g.sim.crystals
  clock_until("unarmed worker delivers actual crystal",func():return g.sim.crystals==stock+1,25.)
  assert(g.sim.workers[0].state=="idle" and g.sim._guard_on_duty(g.sim.workers[0]))
  print("M25_GUARD_AUTO_HAUL_OK on-duty defender stays at post, another worker collects and delivers")
  quit();return
 g.world.focus_cell(SEAM,7.,-.7);g.world.render(g.sim,0.);cell(SEAM,KEY_1)
 g._process(1./30.)
 print("GUARD_DISPATCH defense worker0=",g.sim.workers[0].state," target=",g.sim.workers[0].target," all=",g.sim.workers.map(func(w):return [w.state,w.target]))
 if "baseline" in args:
  assert(g.sim.workers[0].target==SEAM);quit();return
 assert(g.sim.workers[0].state=="idle" and g.sim.workers[0].cell==POST and g.sim.workers[0].target!=SEAM)
 assert(g.sim.workers.any(func(w):return w.target==SEAM))
 key(KEY_F5);assert(not Save.read_slot().is_empty())
 print("M25_GUARD_DUTY_SAVED genuine alert reserves equipped worker, unarmed worker assigned crystal seam")
 quit()
