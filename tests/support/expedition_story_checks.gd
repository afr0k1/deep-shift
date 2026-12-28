extends RefCounted
const Layout:=preload("res://tests/support/recovery_report_checks.gd")

static func show(tree:SceneTree,g,kind:String):
	g._update_fog();g._process(0.);await tree.process_frame
	assert(g.hud._victory.is_visible_in_tree())
	print("STORY_ACTUAL ",kind," heading=",g.hud._report_heading.text," detail=",g.hud._result.text," cell=",g.sim.workers[0].cell," vehicle=",g.sim.workers[0].vehicle," air=",g.sim.oxygen_remaining," found=",g.sim.rescued," goal=",g.sim.goal)
	var heading:String;var detail:String
	if "report-before" in OS.get_cmdline_user_args():
		heading="Миссия провалена" if g.sim.failed else "Задача выполнена"
		detail="Запас воздуха исчерпан." if g.sim.failed else "Доставлено: %d кр.    /    Остаток руды: %d"%[g.sim.delivered_crystals,g.sim.ore]
	elif kind=="m08_loss":
		heading="Воздух закончился";detail="Найдено шахтёров: 2 из 3."
	elif kind=="m20_loss":
		heading="Воздух закончился";detail="Разведчик не добрался до штаба."
	else:
		heading="Разведчик у штаба"
		var left:=ceili(float(g.sim.oxygen_remaining))
		detail={"foot":"Добрался пешком.","digger":"Прибыл на Small Digger.","truck":"Прибыл на самосвале."}[kind]+" Воздух: %02d:%02d."%[floori(left/60.),left%60]
		if "report-before" not in OS.get_cmdline_user_args():assert(g.hud._operations.text.contains("Разведчик у штаба") and not g.hud._operations.text.contains("Штаб восстановлен"))
	await Layout.verify(tree,g,heading,detail)
	print("EXPEDITION_STORY_CHECKED ",kind)
