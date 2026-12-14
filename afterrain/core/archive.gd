extends RefCounted

# Two independently checksummed snapshots. A failed write never invalidates
# the last confirmed night shift. Object deserialisation stays disabled.
const District=preload("res://afterrain/core/district.gd")
const FORMAT := 3
const ARENAS={"mimic":"platform","ambush":"market","swarm":"shaft","warden":"shaft","mantis":"core"}
const ROOMS := ["home","street","office","laundry","platform","market","shaft","core","return"]
const BATTLES := ["","mimic","ambush","swarm","warden","mantis"]
var directory := "user://last_call"
var generation := 0
var damaged:=false
var latest := {}
var prefs := {"music":7,"sfx":8,"motion":true,"speed":1,"difficulty":1,"full":false,"tips":true}

static func fresh() -> Dictionary:
	return {
		"room":"home","pos":Vector2(6.9,3.15),"face":1,"fight":"","flags":{},
		"hp":100,"credits":38,"stock":[0,0,0],"slots":[0,1],"ward":false,
		"support":0,"sync":0.0,"cool":0.0,"tuned":false,"parts":0,
		"kills":0,"parries":0,"dodges":0,"best":0,"income":0,"time":0.0,
		"ending":"","run":1,"clears":0,"result":{},"log":[]
	}

func open(path := "user://last_call") -> void:
	directory=path
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	read_slots()
	var config=ConfigFile.new()
	if config.load(directory+"/prefs.ini")==OK:
		for k in prefs:
			var val=config.get_value("options",k,prefs[k])
			if typeof(val)==typeof(prefs[k]): prefs[k]=val
	for k in ["music","sfx"]: prefs[k]=clampi(prefs[k],0,10)
	for k in ["difficulty","speed"]: prefs[k]=clampi(prefs[k],0,2)

func save_options() -> bool:
	var config=ConfigFile.new()
	for k in prefs: config.set_value("options",k,prefs[k])
	return config.save(directory+"/prefs.ini")==OK

func digest(blob: PackedByteArray) -> PackedByteArray:
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(blob)
	return ctx.finish()

func valid(s: Dictionary) -> bool:
	var schema=fresh()
	for k in schema:
		if not s.has(k) or typeof(s[k])!=typeof(schema[k]): return false
	if not s.room in ROOMS or not s.fight in BATTLES: return false
	if s.support<0 or s.support>2 or not s.pos.is_finite(): return false
	if s.pos.x<0. or s.pos.x>District.PLACES[s.room][2] or s.pos.y<.0 or s.pos.y>5.0: return false
	if not s.fight.is_empty() and ARENAS.get(s.fight)!=s.room: return false
	if not is_finite(s.time) or not is_finite(s.cool) or not is_finite(s.sync): return false
	if s.time<0. or s.cool<0. or s.sync<0. or s.sync>100.: return false
	if s.ending not in ["","dawn","home"] or s.log.size()>22: return false
	for flag in s.flags:
		if not flag is String or s.flags[flag]!=true: return false
	for record in s.log:
		if not record is Array or record.size()!=2 or not record[0] is String or not record[1] is String: return false
	for k in ["credits","kills","parts","parries","dodges","best","income","clears"]:
		if s[k]<0: return false
	if s.flags.has("closed"):
		if s.ending=="" or s.room!="return" or not s.flags.has("chip"): return false
		for key in ["base","salvage","extra","pay","parts"]:
			if typeof(s.result.get(key))!=TYPE_INT: return false
	if s.stock.size()!=3 or s.slots.size()!=2 or s.slots[0]==s.slots[1]: return false
	for q in s.slots:
		if q not in [0,1,2]: return false
	for i in 3:
		var v=s.stock[i]
		if typeof(v)!=TYPE_INT or v<0 or v>District.ITEMS[i][5]: return false
	return s.hp>0 and s.hp<=100 and s.run>=1 and abs(s.face)==1

func unpack_slot(i: int) -> Dictionary:
	var file=directory+"/shift_%d.dat"%i
	if not FileAccess.file_exists(file): return {}
	var f=FileAccess.open(file,FileAccess.READ)
	if f==null or f.get_length()<46 or f.get_length()>2097152: return {}
	var signature=f.get_buffer(32)
	var body=f.get_buffer(f.get_length()-32)
	f.close()
	if digest(body)!=signature: return {}
	var envelope=bytes_to_var(body)
	if not envelope is Dictionary or envelope.get("v")!=FORMAT: return {}
	if typeof(envelope.get("gen"))!=TYPE_INT or not envelope.get("d") is Dictionary: return {}
	if envelope.gen<=0 or envelope.gen%2!=i or not valid(envelope.d): return {}
	return envelope

func read_slots() -> Dictionary:
	latest={}
	generation=0
	damaged=false
	for i in 2:
		var record=unpack_slot(i)
		if record.is_empty() and FileAccess.file_exists(directory+"/shift_%d.dat"%i): damaged=true
		if record.get("gen",0)>generation:
			generation=record.gen
			latest=record.d
	return latest.duplicate(true)

func write(state: Dictionary) -> bool:
	if not valid(state): return false
	var next=generation+1
	var i=next%2
	var body=var_to_bytes({"gen":next,"v":FORMAT,"d":state})
	var f=FileAccess.open(directory+"/shift_%d.dat"%i,FileAccess.WRITE)
	if f==null: return false
	f.store_buffer(digest(body))
	f.store_buffer(body)
	f.flush()
	f.close()
	if unpack_slot(i).get("gen",-1)!=next: return false
	generation=next
	damaged=false
	latest=state.duplicate(true)
	return true
