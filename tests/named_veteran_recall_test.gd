extends SceneTree
const Crew=preload("res://game/campaign_crew.gd")
func worker()->Dictionary:return {"state":"idle","driver":true,"belt_level":0,"shield":100}
func _initialize():
	var initial=Crew.new();initial.begin("m03")
	var w:=worker()
	assert(initial.taught(0,"driver"))
	assert(not initial.rename_worker(0,"Альфа",w) and initial.name_records.is_empty())
	var live:=initial.checkpoint()
	assert(Crew.valid_checkpoint(live,[w]) and live.name_edits[0].base_revision==0)
	assert(initial.settle([w]) and initial.roster=={"m03:0":1} and initial.name_of("m03:0")=="Альфа")
	assert(initial.name_records["m03:0"].revision==1 and not initial.settle([w]))
	# Two divergent saved expeditions editing same previously named identity.
	var a=Crew.new();a.load_profile(initial.profile());a.begin("m04")
	var aw:=worker();assert(a.dispatch(0,aw)=="m03:0")
	a.rename_worker(0,"Бета",aw)
	var stale:=a.checkpoint()
	assert(stale.name_edits[0].base_revision==1 and Crew.valid_checkpoint(stale,[aw]))
	var b=Crew.new();b.load_profile(initial.profile());b.begin("m05")
	var bw:=worker();assert(b.dispatch(0,bw)=="m03:0")
	b.rename_worker(0,"Гамма",bw);assert(b.settle([bw]))
	assert(b.name_records["m03:0"]=={"text":"Гамма","revision":2})
	var latest=Crew.new();latest.load_profile(b.profile());latest.resume("m04",stale,[aw])
	assert(not latest.archived and not latest.settle([aw]) and latest.name_of("m03:0")=="Гамма")
	# Explicit clearing keeps a revision tombstone and cannot be undone by stale edits.
	latest.begin("m06");var cw:=worker();assert(latest.dispatch(0,cw)=="m03:0")
	latest.rename_worker(0,"",cw);assert(latest.settle([cw]))
	assert(latest.name_records["m03:0"]=={"text":"","revision":3})
	latest.resume("m04",stale,[aw]);assert(not latest.settle([aw]) and latest.name_of("m03:0")=="" and latest.name_records["m03:0"].revision==3)
	# Casualty retirement is still authoritative, even from an older alive save.
	latest.begin("m07");var dw:=worker();assert(latest.dispatch(0,dw)=="m03:0");latest.rename_worker(0,"Ветеран",dw)
	var before_loss:=latest.checkpoint()
	assert(latest.evacuation(0,false) and latest.roster["m03:0"]==0 and not latest.name_records.has("m03:0"))
	latest.resume("m07",before_loss,[dw]);assert(latest.archived and not latest.settle([dw]))
	assert(latest.name_of("m03:0")=="" and latest.dispatch(1,worker())=="")
	# Named scenario-qualified recruit is valid (actual skill mask, no name
	# priority), and deliberate evacuation retains that real qualification.
	var fresh=Crew.new();fresh.begin("m12");var scenario:=worker()
	assert(fresh.rename_worker(0,"Легенда",scenario))
	assert(not fresh.evacuation(0,true));scenario.state="evacuated";scenario.shield=0
	assert(Crew.valid_checkpoint(fresh.checkpoint(),[scenario]))
	assert(fresh.settle([scenario]) and fresh.roster["m12:0"]==1 and fresh.name_of("m12:0")=="Легенда")
	var unmarked:=worker();fresh.begin("m13");fresh.rename_worker(0,"Временно",unmarked);fresh.rename_worker(0,"",unmarked)
	assert(fresh.name_edits.is_empty() and not fresh.settle([unmarked]) and fresh.roster.size()==1)
	fresh.begin("t04");assert(not fresh.rename_worker(0,"Практика",worker()) and fresh.checkpoint().is_empty())
	# Named vs unnamed equally qualified retain original lexicographic order.
	var priority=Crew.new();priority.begin("m01")
	var one:=worker();var two:=worker();priority.taught(0,"driver");priority.taught(1,"driver")
	priority.rename_worker(1,"Второй",two);assert(priority.settle([one,two]))
	var next=Crew.new();next.load_profile(priority.profile());next.begin("m02")
	assert(next.dispatch(3,worker())=="m01:0" and next.dispatch(4,worker())=="m01:1" and next.dispatch(5,worker())=="")
	# Older profile and local naming snapshots remain accepted, but malformed
	# optional records cannot import names, fabricate identity or revision.
	var legacy:=initial.profile();legacy.erase("name_records")
	var upgraded=Crew.new();upgraded.load_profile(legacy);assert(upgraded.roster==initial.roster and upgraded.name_records.is_empty())
	for mode in ["non-roster","bad-revision","bad-name","unknown-key"]:
		var corrupt:=initial.profile()
		match mode:
			"non-roster":corrupt.name_records["m03:9"]={"text":"Икс","revision":1}
			"bad-revision":corrupt.name_records["m03:0"].revision=0
			"bad-name":corrupt.name_records["m03:0"].text="длиннее11знаков"
			"unknown-key":corrupt.name_records["m03:0"].other=1
		var invalid=Crew.new();invalid.load_profile(corrupt);assert(invalid.roster.is_empty() and invalid.name_records.is_empty(),mode)
	for mode in ["wrong-index","negative","too-long","extra"]:
		var corrupt:=stale.duplicate(true)
		match mode:
			"wrong-index":corrupt.name_edits[999]=corrupt.name_edits[0]
			"negative":corrupt.name_edits[0].base_revision=-1
			"too-long":corrupt.name_edits[0].text="123456789012"
			"extra":corrupt.name_edits[0].extra=0
		assert(not Crew.valid_checkpoint(corrupt,[aw]),mode)
	print("NAMED_VETERAN_RECALL_OK revision-conflict/clear/casualty/voluntary, unchanged tie order/roles, only actual qualification, legacy migration and malformed bounds")
	quit()
