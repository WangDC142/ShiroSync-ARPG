extends Node

const LEVELS := {
	"tick":-23,"confirm":-18,"back":-19,"found":-14,"seal":-13,"train":-18,"tram":-22,
	"climb":-16,"blade":-10.5,"blade2":-10,"blade3":-9,"strike":-3.7,
	"strike_heavy":-1.8,"break":-6.0,"pistol":-6.4,"perfect":-5,"call":-14,"scan":-15,
	"tune_a":-13,"tune_b":-13,"tune_c":-13,"tune_d":-13,"lift":-14,"hit":-3.8,
	"slam":-3.2,"crash":-5,"wings":-10,"cleave":-7.5,"spark":-10,"dash":-10,
	"servo":-13.5,"rake":-12.5,"coil":-11,"growl":-11,"snap":-11,"chirrup":-12.5,
	"molting":-4.8,"screech":-10,"fallout":-3.2,"jump":-14.5,"drag":-15,"armor":-5.8,
	"riposte":-3.2,"lock":-12,"catch":-15,"lockbig":-10,"burst":-5.3,"surge":-6,
	"jam":-9,"cannon":-7,"luna":-7,"supply":-12,"beam":-7,"flux":-11,"quake":-11,
	"steam":-22,"drip":-24,"vent":-23,"wash":-22,"bubble":-24,"generator":-22,
	"hiss":-19,"weld":-20,"kettle":-23,"cat":-17,"keycap":-18,"roll":-20,"chime":-16
}
const TRANSIENT={"riposte":4.8,"strike":2.2,"strike_heavy":4.3,"hit":3.1,"slam":3.7,
	"crash":3.2,"molting":5.,"fallout":5.,"burst":4.8,"perfect":4.5,"armor":2.6}
var takes:Dictionary={}
var last_take:Dictionary={}
var dip:=0.
var footsteps:=0
var sounded:Dictionary={}
var inspect_audio:=false
var music: Array[AudioStreamPlayer]=[]
var active: AudioStreamPlayer
var ambience: AudioStreamPlayer
var tuning_noise: AudioStreamPlayer
var sound_pool: Array[AudioStreamPlayer]=[]
var library := {}
var current := ""
var environment_id := ""
var cursor := 0
var vol := 0.7
var effects := 0.8
var duck := false
var last_cue := {}

func _ready() -> void:
	var media=preload("res://afterrain/core/resources.gd")
	for key in media.SOUNDS:
		var stream=load(media.SOUNDS[key])
		if stream is AudioStreamOggVorbis: stream.loop=true
		library[key]=stream
	for i in 2: music.append(player())
	ambience=player()
	tuning_noise=player()
	for i in 32: sound_pool.append(player())
	var bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"Midnight")
	var limiter=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-1.5
	AudioServer.add_bus_effect(bus,limiter)
	for p in get_children(): p.bus=&"Midnight"

func player() -> AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	p.volume_db=-65
	add_child(p)
	return p

func setup(options: Dictionary) -> void:
	vol=options.music*.1
	effects=options.sfx*.1
	if ambience: ambience.volume_db=-22+attenuate(effects)

func attenuate(x: float) -> float:
	return linear_to_db(maxf(x,.0001))

func theme(id: String, env: String) -> void:
	if current!=id:
		current=id
		active=music[1] if active==music[0] else music[0]
		active.stream=library[id]
		active.volume_db=-42
		active.play()
	if environment_id!=env:
		environment_id=env
		ambience.stop()
		if not env.is_empty():
			ambience.stream=library[env]
			ambience.volume_db=-22+attenuate(effects)
			ambience.play()

func tuning(enabled:bool)->void:
	if enabled:
		tuning_noise.stream=library["airwaves"]
		tuning_noise.volume_db=-42.
		tuning_noise.play()
	else: tuning_noise.stop()

func signal_mix(power:float)->void:
	tuning_noise.volume_db=-24.-37.*power+attenuate(effects)

func silence(id: String) -> void:
	if not library.has(id): return
	for player_node in sound_pool:
		if player_node.playing and player_node.stream==library[id]: player_node.stop()

func choose(id:String)->String:
	if not takes.has(id):
		var available=1
		while library.has(id+"_"+str(available+1)): available+=1
		takes[id]=available
	var n:int=takes[id]
	if n==1: return id
	var i:int=(last_take.get(id,-1)+randi_range(1,n-1))%n
	last_take[id]=i
	return id if i==0 else id+"_"+str(i+1)

func cue(id: String, adjustment := 0.0) -> void:
	if effects<.001: return
	if not library.has(id):
		if OS.is_debug_build(): push_error("Unknown cue "+id)
		return
	var now=Engine.get_physics_frames()
	if now-last_cue.get(id,-1000)<2: return
	last_cue[id]=now
	dip=maxf(dip,TRANSIENT.get(id,0.))
	var take=choose(id)
	emit_clip(take,LEVELS.get(id,-12.)+adjustment,randf_range(.971,1.029) if takes[id]>1 else 1.)

func contact(surface:String,run:bool,foot:int,landing:=false,load_db:=0.)->void:
	if effects<.001:return
	var prefix="touch_" if landing else ("run_" if run else "walk_")
	var group=prefix+surface+"_"
	var key=group+str(foot%2) if not landing else group
	var pick:int=(last_take.get(key,-1)+randi_range(1,2))%3
	last_take[key]=pick
	var sample=group+str(pick+1 if landing else pick*2+1+(foot%2))
	var level=-6.8 if landing else (-12.4 if run else -15.2)
	if surface=="puddle":level+=1.35
	footsteps+=1
	emit_clip(sample,level+clampf(load_db,-7.,2.),randf_range(.974,1.028))

func emit_clip(id:String,level:float,pitch:float)->void:
	if inspect_audio: sounded[id]=sounded.get(id,0)+1
	var p=sound_pool[cursor]
	cursor=(cursor+1)%sound_pool.size()
	p.stop()
	p.stream=library[id]
	p.volume_db=level+attenuate(effects)
	p.pitch_scale=pitch
	p.play()

func _process(dt: float) -> void:
	dip=move_toward(dip,0.,dt*18.)
	for p in music:
		if not p.playing: continue
		var db=(-15.5 if duck else -9.7)+attenuate(vol)-dip if p==active else -82.0
		p.volume_db=move_toward(p.volume_db,db,dt*((176. if p.volume_db>db else 46.) if p==active else 40.))
		if p!=active and p.volume_db< -57: p.stop()

func stop_all()->void:
	for node in get_children():
		if node is AudioStreamPlayer:
			node.stop()
			node.stream=null
	set_process(false)

func _exit_tree()->void:
	stop_all()
	var i=AudioServer.get_bus_index("Midnight")
	if i>0: AudioServer.remove_bus(i)
