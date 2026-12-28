extends SceneTree
## Read-only verification after campaign_playthrough in the same isolated XDG profile.
const Campaign=preload("res://missions/campaign.gd")
const Slots=preload("res://game/campaign_slots.gd")
const Result=preload("res://game/campaign_result.gd")
func _initialize():
	if not verify():
		quit(1)
		return
	print("LAST_RESULT_EARNED_CAMPAIGN_OK 25/25, no-fog M03, M25 warehouse/deliveries distinct")
	quit()

func verify()->bool:
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds164r-campaign"))
	var p:=Slots.profile(1)
	assert(p.accessible and p.completed.size()==33 and p.results.size()==25 and p.best.size()==25)
	for id in Campaign.PLAYABLE:
		if id.begins_with("m"):
			assert(Result.valid(p.results[id]) and p.results[id].ticks>=p.best[id])
		else:assert(not p.results.has(id))
	assert(p.results.m03.areas==-2 and Result.format_record(p.results.m03).contains("без тумана"))
	assert(p.results.m25.crystals==50 and p.results.m25.delivered==48 and p.results.m25.oxygen_kind=="none")
	print("EARNED_M03 ",p.results.m03," EARNED_M25 ",p.results.m25)
	return true
