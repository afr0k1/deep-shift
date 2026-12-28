extends RefCounted
# Service records contain qualifications, never workers/simulation objects.
const ROLES := ["driver","engineer","geologist","pilot","sailor","explosives_expert"]
const LABELS := ["водитель","инженер","геолог","пилот","моряк","специалист по зарядам"]
const MAX_CREW := 1024
const MAX_NAME_CHARS:=11 # Original desktop name buffer, modern Unicode code points.
static func qualification_mask(worker:Dictionary)->int:
	var mask:=0
	for i in ROLES.size():
		if is_same(worker.get(ROLES[i],false),true):mask|=1<<i
	var belt=worker.get("belt_level",0)
	if belt is int and belt in range(1,4):mask|=belt<<BELT_SHIFT
	return mask

static func can_name(worker:Dictionary)->bool:
	return qualification_mask(worker)>0

static func valid_name(value:Variant)->bool:
	if not value is String or value.is_empty() or value.length()>MAX_NAME_CHARS or value!=value.strip_edges():return false
	for i in value.length():
		var c:int=value.unicode_at(i)
		# Single-line names only; disallow control and bidi formatting codes.
		if c<32 or (c>=127 and c<=159) or c in [0x2028,0x2029,0x202a,0x202b,0x202c,0x202d,0x202e,0x2066,0x2067,0x2068,0x2069]:return false
	return true

static func valid_worker_names(names:Variant,workers:Variant)->bool:
	if not names is Dictionary or names.is_empty() or not workers is Array or names.size()>mini(256,workers.size()):return false
	for ix in names:
		if not ix is int or ix<0 or ix>=workers.size() or not workers[ix] is Dictionary or not can_name(workers[ix]) or not valid_name(names[ix]):return false
	return true

const ROLE_MASK:=63
# Upper two bits encode a capacity level (0-3), not independent flags.
const BELT_SHIFT:=6
static func belt_level(mask:int)->int:
	return mask>>BELT_SHIFT
static func merge_qualifications(a:int,b:int)->int:
	return ((a|b)&ROLE_MASK)|(maxi(belt_level(a),belt_level(b))<<BELT_SHIFT)
var owner := ""
var roster := {} # first graduation identity -> earned bitmask; zero = permanent shield casualty
var settled := {} # this sortie already enrolled its cohort; replay cannot mint another cohort
var mission := ""
var archived := false # historical/foreign timeline; never update this career
var assigned := {} # live worker index -> identity (only for real arrivals)
var earned := {} # courses completed by this particular worker during this sortie
var safe := {} # deliberate, pre-depletion evacuation
# Each active identity owns its name and revision; cleared names retain
# an empty revision record so an older checkpoint cannot resurrect them.
var name_records:Dictionary={}
var name_edits:Dictionary={} # live index -> explicit text and revision it edits
const MAX_NAME_REVISION:=1000000000

func name_of(id:String)->String:
	return str(name_records.get(id,{}).get("text",""))

func _name_revision(id:String)->int:
	return int(name_records.get(id,{}).get("revision",0))

func rename_worker(index:int,text:String,worker:Dictionary)->bool:
	if mission=="" or index<0 or index>=256 or not can_name(worker) or (text!="" and not valid_name(text)):return false
	var id:String=assigned.get(index,"")
	if id=="" and text=="":
		name_edits.erase(index) # unassigned temporary name was cleared
		return false
	if id!="" and name_of(id)==text and not name_edits.has(index):return false
	var prior:int=name_edits.get(index,{}).get("base_revision",_name_revision(id))
	if prior>=MAX_NAME_REVISION:return false
	# Edit intent begins on first explicit change, not on viewing the name.
	name_edits[index]={"text":text,"base_revision":prior}
	if owner!="":return false
	owner=Crypto.new().generate_random_bytes(16).hex_encode();return true

func adopt_saved_names(local_names:Dictionary,workers:Array)->bool:
	# Stage-one older saves contain explicit local names but no career intent.
	# Assigned records with a modern revision are historical snapshots only.
	var created:=false
	for ix in local_names:
		if name_edits.has(ix) or ix>=workers.size():continue
		var w:Dictionary=workers[ix]
		if (w.state=="evacuated" or w.get("shield",100)==0) and not safe.has(ix):continue
		var id:String=assigned.get(ix,"")
		if id!="" and name_records.has(id):continue
		if roster.get(id if id!="" else "%s:%d"%[mission,ix],-1)==0:continue
		created=rename_worker(ix,local_names[ix],workers[ix]) or created
	return created


static func main_id(v:Variant)->bool:
	return v is String and v.length()==3 and v.begins_with("m") and v.substr(1).is_valid_int() and v=="m%02d"%v.substr(1).to_int() and v.substr(1).to_int() in range(1,26)

static func _token(v:Variant)->bool:
	return v is String and v.length()==32 and v.is_valid_hex_number(false)

static func _id(v:Variant)->bool:
	if not v is String:return false
	var a:PackedStringArray=v.split(":")
	return a.size()==2 and main_id(a[0]) and a[1].is_valid_int() and a[1]==str(int(a[1])) and int(a[1])>=0 and int(a[1])<256

func load_profile(data:Variant)->void:
	owner="";roster.clear();settled.clear();name_records.clear();begin("")
	if not data is Dictionary or data.size()!=3+int(data.has("name_records")) or not _token(data.get("owner")) or not data.get("roster") is Dictionary or not data.get("settled") is Dictionary:return
	if data.roster.size()>MAX_CREW or data.settled.size()>25:return
	for id in data.roster:
		if not _id(id) or not data.roster[id] is int or data.roster[id] not in range(256):return
		if data.roster[id]>0 and not data.settled.has(id.get_slice(":",0)):return
	for id in data.settled:
		if not main_id(id) or not is_same(data.settled[id],true):return
	var records=data.get("name_records",{})
	if not records is Dictionary or records.size()>data.roster.size() or (data.has("name_records") and records.is_empty()):return
	for id in records:
		var record=records[id]
		if not data.roster.has(id) or data.roster[id]<=0 or not record is Dictionary or record.size()!=2:return
		if not record.get("text") is String or (record.text!="" and not valid_name(record.text)) or not record.get("revision") is int or record.revision<1 or record.revision>MAX_NAME_REVISION:return
	owner=data.owner;roster=data.roster.duplicate();settled=data.settled.duplicate();name_records=records.duplicate(true)

func profile()->Dictionary:
	if owner=="":return {}
	var data:Dictionary={"owner":owner,"roster":roster.duplicate(),"settled":settled.duplicate()}
	if not name_records.is_empty():data["name_records"]=name_records.duplicate(true)
	return data

func begin(id:String)->void:
	mission=id if main_id(id) else "";archived=false;assigned={};earned={};safe={};name_edits={}

func taught(index:int,role:String)->bool:
	if mission=="" or index<0 or index>=256 or not role in ROLES:return false
	earned[index]=int(earned.get(index,0))|(1<<ROLES.find(role))
	if owner!="":return false
	owner=Crypto.new().generate_random_bytes(16).hex_encode();return true

func taught_belt(index:int,level:int)->bool:
	if mission=="" or index<0 or index>=256 or level<1 or level>3:return false
	earned[index]=merge_qualifications(int(earned.get(index,0)),level<<BELT_SHIFT)
	if owner!="":return false
	owner=Crypto.new().generate_random_bytes(16).hex_encode();return true

func next_available(with_belt:bool)->String:
	if mission=="":return ""
	var best:="";var high:=0
	var used:=assigned.values()
	for id in roster:
		if id in used:continue
		var mask:int=roster[id];var score:=0
		for i in ROLES.size():score+=(mask>>i)&1
		if with_belt:score+=belt_level(mask)
		if score>high or (score>0 and score==high and (best=="" or id<best)):
			best=id;high=score
	return best

func dispatch(index:int,w:Dictionary)->String:
	if assigned.has(index):return ""
	var best:=next_available(w.has("belt_level"))
	if best=="":return ""
	assigned[index]=best
	for i in ROLES.size():
		if roster[best]&(1<<i):w[ROLES[i]]=true
	if w.has("belt_level"):w.belt_level=maxi(int(w.belt_level),belt_level(roster[best]))
	return best

func specialties(id:String,with_belt:=true) -> String:
	var titles:=PackedStringArray()
	for i in ROLES.size():
		if int(roster.get(id,0))&(1<<i):titles.append(LABELS[i])
	var belt:=belt_level(int(roster.get(id,0)))
	if with_belt and belt>0:titles.append("пояс %d/5"%(2+belt))
	return ", ".join(titles)

func evacuation(index:int,deliberate:bool)->bool:
	if mission=="":return false
	if deliberate:
		if assigned.has(index) or earned.has(index) or (name_edits.has(index) and name_edits[index].text!=""):safe[index]=true
		return false
	safe.erase(index)
	var named:bool=name_edits.has(index) and name_edits[index].text!=""
	name_edits.erase(index)
	if assigned.has(index):
		var id:String=assigned[index]
		if roster.get(id,0)>0:
			roster[id]=0;name_records.erase(id);return true
	if (earned.has(index) or named) and not settled.has(mission):
		var origin:="%s:%d"%[mission,index]
		earned.erase(index)
		if not roster.has(origin) and roster.size()<MAX_CREW:roster[origin]=0;return true
	earned.erase(index)
	return false

func settle(workers:Array)->bool:
	if mission=="" or (earned.is_empty() and assigned.is_empty() and name_edits.is_empty()):return false
	var changed:=false;var enrol:=not settled.has(mission);var added:=false
	var enrolled:Dictionary={}
	for ix in assigned:
		if ix<workers.size() and workers[ix].get("shield",100)==0 and not safe.has(ix):changed=evacuation(ix,false) or changed
	var candidates:Array=earned.keys()
	# Original recall also keeps a qualified *named* scenario raider. Only
	# his actual current qualifications can enter the roster; ranking
	# and all unnamed service behavior stay exactly as before.
	for ix in name_edits:
		if not assigned.has(ix) and name_edits[ix].text!="" and not ix in candidates:candidates.append(ix)
	for ix in candidates:
		if ix>=workers.size():continue
		var w:Dictionary=workers[ix]
		if (w.state=="evacuated" or w.get("shield",100)==0) and not safe.has(ix):continue
		var id:String=assigned.get(ix,"%s:%d"%[mission,ix])
		if not assigned.has(ix) and (not enrol or roster.has(id) or roster.size()>=MAX_CREW):continue
		if assigned.has(ix) and roster.get(id,0)==0:continue
		var mask:int=merge_qualifications(int(roster.get(id,0)),int(earned.get(ix,0)))
		if not assigned.has(ix) and name_edits.has(ix) and name_edits[ix].text!="":
			mask=merge_qualifications(mask,qualification_mask(w))
		if roster.get(id,0)!=mask:
			roster[id]=mask;changed=true
			if not assigned.has(ix):added=true;enrolled[ix]=id
	if added:settled[mission]=true
	for ix in name_edits:
		if ix>=workers.size():continue
		var w:Dictionary=workers[ix]
		if (w.state=="evacuated" or w.get("shield",100)==0) and not safe.has(ix):continue
		var id:String=assigned.get(ix,enrolled.get(ix,""))
		if id=="" or roster.get(id,0)<=0:continue
		var edit:Dictionary=name_edits[ix]
		var revision:=_name_revision(id)
		# A historical save can still be replayed, but not overwrite a later
		# rename/clear (nor resurrect a shield casualty).
		if edit.base_revision!=revision or revision>=MAX_NAME_REVISION or name_of(id)==edit.text:continue
		name_records[id]={"text":edit.text,"revision":revision+1};changed=true
	return changed

func checkpoint()->Dictionary:
	if archived:return {"archived":true}
	if mission=="" or owner=="" or (earned.is_empty() and assigned.is_empty() and name_edits.is_empty()):return {}
	var data:Dictionary={"owner":owner,"assigned":assigned.duplicate(),"earned":earned.duplicate(),"safe":safe.duplicate()}
	if not name_edits.is_empty():data["name_edits"]=name_edits.duplicate(true)
	return data

static func valid_checkpoint(d:Variant,workers:Variant)->bool:
	if d is Dictionary and d.size()==1 and is_same(d.get("archived"),true):return true
	if not d is Dictionary or d.size()!=4+int(d.has("name_edits")) or not _token(d.get("owner")) or not workers is Array:return false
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
		if not n is int or n<=0 or n>255:return false
		for i in ROLES.size():
			if n&(1<<i) and not is_same(workers[ix].get(ROLES[i],false),true):return false
		if belt_level(n)>0 and (not workers[ix].get("belt_level",0) is int or int(workers[ix].get("belt_level",0))<belt_level(n)):return false
	var edits=d.get("name_edits",{})
	if not edits is Dictionary or edits.size()>mini(256,workers.size()) or (d.has("name_edits") and edits.is_empty()):return false
	for ix in edits:
		if not ix is int or ix<0 or ix>=workers.size() or not workers[ix] is Dictionary or not can_name(workers[ix]):return false
		var edit=edits[ix]
		if not edit is Dictionary or edit.size()!=2 or not edit.get("text") is String or (edit.text!="" and not valid_name(edit.text)) or not edit.get("base_revision") is int or edit.base_revision<0 or edit.base_revision>=MAX_NAME_REVISION:return false
		if not d.assigned.has(ix) and (edit.base_revision!=0 or edit.text==""):return false
	for ix in d.safe:
		if not is_same(d.safe[ix],true) or workers[ix].get("state")!="evacuated" or not (d.assigned.has(ix) or d.earned.has(ix) or (edits.has(ix) and edits[ix].text!="")):return false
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
		for ix in d.get("name_edits",{}):
			var vt:String=d.assigned.get(ix,"%s:%d"%[mission,ix])
			if roster.get(vt,-1)==0 and workers[ix].state!="evacuated" and workers[ix].get("shield",100)>0:conflict=true
	if conflict:
		mission="";archived=true;return
	earned=d.earned.duplicate();safe=d.safe.duplicate();name_edits=d.get("name_edits",{}).duplicate(true)
	for ix in d.assigned:
		var vet:String=d.assigned[ix]
		# A retired ID stays bound for deduplication but can never reenter the pool.
		if roster.has(vet):assigned[ix]=vet
		else:earned.erase(ix);safe.erase(ix);name_edits.erase(ix)
