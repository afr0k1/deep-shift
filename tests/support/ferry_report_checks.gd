extends RefCounted
static func verify(tree:SceneTree,g):
 var ferried:int=g.sim.water_rescued
 assert(g.sim.finished and not g.sim.failed and g.sim.stored_crystal_goal and g.sim.crystals>=g.sim.goal)
 var h:String=g.hud._report_heading.text
 var result:String=g.hud._result.text
 var base:bool="old-report" in OS.get_cmdline_user_args()
 var heading:=("Катер доставил шахтёра" if ferried==1 else "Катером спасено: %d"%ferried) if ferried>0 and not base else "Задача выполнена"
 var detail:="На складе: %d/%d кр.    /    Доставлено: %d кр."%[g.sim.crystals,g.sim.goal,g.sim.delivered_crystals] if ferried>0 and not base else "На складе: %d кр.    /    Доставлено: %d кр." % [g.sim.crystals,g.sim.delivered_crystals]
 assert(h==heading and result==detail,result)
 await preload("res://tests/support/recovery_report_checks.gd").verify(tree,g,heading,detail)
 print("FERRY_REPORT_OK ",g.current_id," boat=",ferried," old=",base," ",result)
