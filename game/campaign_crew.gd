extends RefCounted
# Service records contain qualifications, never workers/simulation objects.
const ROLES := ["driver","engineer","geologist","pilot","sailor","explosives_expert"]
const LABELS := ["водитель","инженер","геолог","пилот","моряк","специалист по зарядам"]
const MAX_CREW := 1024
var owner := ""
var roster := {} # first graduation identity -> earned bitmask; zero = permanent shield casualty
var settled := {} # this sortie already enrolled its cohort; replay cannot mint another cohort
var mission := ""
var archived := false # historical/foreign timeline; never update this career
var assigned := {} # live worker index -> identity (only for real arrivals)
var earned := {} # courses completed by this particular worker during this sortie
var safe := {} # deliberate, pre-depletion evacuation

static func main_id(v:Variant)->bool:
	return v is String and v.length()==3 and v.begins_with("m") and v.substr(1).is_valid_int() and v=="m%02d"%v.substr(1).to_int() and v.substr(1).to_int() in range(1,26)

static func _token(v:Variant)->bool:
	return v is String and v.length()==32 and v.is_valid_hex_number(false)

static func _id(v:Variant)->bool:
	if not v is String:return false
	var a:PackedStringArray=v.split(":")
	return a.size()==2 and main_id(a[0]) and a[1].is_valid_int() and a[1]==str(int(a[1])) and int(a[1])>=0 and int(a[1])<256

func load_profile(data:Variant)->void:
	owner="";roster.clear();settled.clear();begin("")
	if not data is Dictionary or data.size()!=3 or not _token(data.get("owner")) or not data.get("roster") is Dictionary or not data.get("settled") is Dictionary:return
	if data.roster.size()>MAX_CREW or data.settled.size()>25:return
	for id in data.roster:
		if not _id(id) or not data.roster[id] is int or data.roster[id] not in range(64):return
		if data.roster[id]>0 and not data.settled.has(id.get_slice(":",0)):return
	for id in data.settled:
		if not main_id(id) or not is_same(data.settled[id],true):return
	owner=data.owner;roster=data.roster.duplicate();settled=data.settled.duplicate()

func profile()->Dictionary:
	return {"owner":owner,"roster":roster.duplicate(),"settled":settled.duplicate()} if owner!="" else {}

func begin(id:String)->void:
	mission=id if main_id(id) else "";archived=false;assigned={};earned={};safe={}

func taught(index:int,role:String)->bool:
	if mission=="" or index<0 or index>=256 or not role in ROLES:return false
	earned[index]=int(earned.get(index,0))|(1<<ROLES.find(role))
	if owner!="":return false
	owner=Crypto.new().generate_random_bytes(16).hex_encode();return true

func dispatch(index:int,w:Dictionary)->String:
	if mission=="" or assigned.has(index):return ""
	var best:="";var high:=0
	var used:=assigned.values()
	for id in roster:
		if id in used:continue
		var mask:int=roster[id];var score:=0
		for i in ROLES.size():score+=(mask>>i)&1
		if score>high or (score>0 and score==high and (best=="" or id<best)):
			best=id;high=score
	if best=="":return ""
	assigned[index]=best
	for i in ROLES.size():
		if roster[best]&(1<<i):w[ROLES[i]]=true
	return best

func specialties(id:String) -> String:
	var titles:=PackedStringArray()
	for i in ROLES.size():
		if int(roster.get(id,0))&(1<<i):titles.append(LABELS[i])
	return ", ".join(titles)

func evacuation(index:int,deliberate:bool)->bool:
	if mission=="":return false
	if deliberate:
		if assigned.has(index) or earned.has(index):safe[index]=true
		return false
	safe.erase(index)
	if assigned.has(index):
		var id:String=assigned[index]
		if roster.get(id,0)>0:roster[id]=0;return true
	if earned.has(index) and not settled.has(mission):
		var origin:="%s:%d"%[mission,index]
		earned.erase(index)
		if not roster.has(origin) and roster.size()<MAX_CREW:roster[origin]=0;return true
	earned.erase(index)
	return false

func settle(workers:Array)->bool:
	if mission=="" or earned.is_empty() and assigned.is_empty():return false
	var changed:=false;var enrol:=not settled.has(mission);var added:=false
	for ix in assigned:
		if ix<workers.size() and workers[ix].get("shield",100)==0 and not safe.has(ix):changed=evacuation(ix,false) or changed
	for ix in earned:
		if ix>=workers.size():continue
		var w:Dictionary=workers[ix]
		if (w.state=="evacuated" or w.get("shield",100)==0) and not safe.has(ix):continue
		var id:String=assigned.get(ix,"%s:%d"%[mission,ix])
		if not assigned.has(ix) and (not enrol or roster.has(id) or roster.size()>=MAX_CREW):continue
		if assigned.has(ix) and roster.get(id,0)==0:continue
		var mask:int=int(roster.get(id,0))|int(earned[ix])
		if roster.get(id,0)!=mask:
			roster[id]=mask;changed=true
			if not assigned.has(ix):added=true
	if added:settled[mission]=true
	return changed

func checkpoint()->Dictionary:
	if archived:return {"archived":true}
	if mission=="" or owner=="" or (earned.is_empty() and assigned.is_empty()):return {}
	return {"owner":owner,"assigned":assigned.duplicate(),"earned":earned.duplicate(),"safe":safe.duplicate()}

static func valid_checkpoint(d:Variant,workers:Variant)->bool:
	if d is Dictionary and d.size()==1 and is_same(d.get("archived"),true):return true
	if not d is Dictionary or d.size()!=4 or not _token(d.get("owner")) or not workers is Array:return false
	for k in ["assigned","earned","safe"]:
		if not d.get(k) is Dictionary or d[k].size()>mini(256,workers.size()):return false
		for ix in d[k]:
			if not ix is int or ix<0 or ix>=workers.size() or not workers[ix] is Dictionary:return false
	var used:={}
	for ix in d.assigned:
		var id=d.assigned[ix]
		if not _id(id) or used.has(id):return false
		used[id]=true
	for ix in d.earned:
		var n=d.earned[ix]
		if not n is int or n<=0 or n>63:return false
		for i in ROLES.size():
			if n&(1<<i) and not is_same(workers[ix].get(ROLES[i],false),true):return false
	for ix in d.safe:
		if not is_same(d.safe[ix],true) or workers[ix].get("state")!="evacuated" or not (d.assigned.has(ix) or d.earned.has(ix)):return false
	return true

func resume(id:String,d:Dictionary,workers:Array)->void:
	begin(id)
	if mission=="" or d.is_empty():return
	var conflict:bool=d.has("archived") or owner=="" or owner!=d.get("owner","")
	if not conflict:
		for ix in d.assigned:
			var vt:String=d.assigned[ix]
			if not roster.has(vt) or (roster[vt]==0 and workers[ix].state!="evacuated" and workers[ix].get("shield",100)>0):conflict=true
		for ix in d.earned:
			var vt:String=d.assigned.get(ix,"%s:%d"%[mission,ix])
			if roster.get(vt,-1)==0 and workers[ix].state!="evacuated" and workers[ix].get("shield",100)>0:conflict=true
	if conflict:
		mission="";archived=true;return
	earned=d.earned.duplicate();safe=d.safe.duplicate()
	for ix in d.assigned:
		var vet:String=d.assigned[ix]
		# A retired ID stays bound for deduplication but can never reenter the pool.
		if roster.has(vet):assigned[ix]=vet
		else:earned.erase(ix);safe.erase(ix)
