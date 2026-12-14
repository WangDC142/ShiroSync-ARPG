extends SceneTree
# Deterministic single-attack fixture, separate from the input-only story route.
# The fixture chooses starting positions and styles, never a damage result.
const BOSS={"cross":2.3,"vault":4.7,"rush":4.5,"fan":4.2,"sweep":2.15,"rebound":4.3,"scissor":2.34,"pounce":3.9}
const NORMAL={
	"guard":{"rush":2.31,"shock":3.07,"sweep":2.34},
	"merc":{"rush":1.96,"bite":1.61,"hook":1.82},
	"mimic":{"rush":2.06,"spill":2.42,"stamp":2.66},
	"rat":{"rush":1.36,"pounce":1.56}}
var g
var checks:=0
var errors:=0
var attempts:=0
var opts:PackedStringArray
func _initialize()->void:
	opts=OS.get_cmdline_user_args()
	if not opts.has("--last-call-test") or not OS.is_debug_build():
		quit(2)
		return
	call_deferred("start")

func expect(cond:bool,message:String)->void:
	checks+=1
	if not cond:
		push_error("FAILED "+message)
		errors+=1

func start()->void:
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	g.skip_save=true
	g.archive.latest={}
	g.begin_night()
	g.advance(true)
	g.mark("kit")
	g.archive.prefs.difficulty=1
	g.archive.prefs.tips=false
	g.audio.inspect_audio=true
	for kind in NORMAL:
		for style in NORMAL[kind]:
			await try_move(kind,style,"take")
			if style in ["sweep","bite","hook","rush"]:await try_move(kind,style,"back")
			if style=="rush":
				await try_move(kind,style,"guard")
				await try_move(kind,style,"phase")
				await try_move(kind,style,"parry")
	for style in BOSS:
		await try_move("mantis",style,"take")
		if style in ["cross","fan","rush"]:await try_move("mantis",style,"parry")
		if style in ["rush","sweep","cross","scissor"]:await try_move("mantis",style,"back")
		if style in ["pounce","vault"]:
			await try_move("mantis",style,"escape")
			await try_move("mantis",style,"short_jump")
	finishing_pulse()
	for cue in ["perfect","riposte","hit","armor","cleave","wings","slam","vault"]:
		var heard=g.audio.sounded.has(cue)
		for take in range(2,1+int(g.audio.takes.get(cue,1))):
			if g.audio.sounded.has(cue+"_"+str(take)):heard=true
		expect(heard,"missing sound "+cue)
	print("CONTACT ","PASS" if not errors else "FAIL"," | ",attempts," cases · ",checks," assertions · ",errors," errors")
	if errors>0:
		quit(1)
	else:g.close_game()

func finishing_pulse()->void:
	attempts+=1
	g.change("play")
	g.v.room="core"
	g.v.fight="mantis"
	g.v.pos=Vector2(8.3,3.3)
	g.v.hp=100
	g.v.ward=false
	g.city.load_room(g)
	var arena=g.city.battle
	var boss=arena.foes[0]
	arena.phase=true
	boss.transforming=false
	boss.state="recover"
	boss.life=1
	var kills:int=g.v.kills
	arena.projectile(arena.hero.position+Vector3(.14,.17,.0),-1,"wave")
	arena.projectile(boss.pos+Vector3(-.35,.9,.0),1,"pulse")
	expect(arena.bolts.size()==2,"two shots in flight")
	arena.projectiles(1./60.)
	expect(boss.dead and arena.fallen_boss==boss and arena.end_timer>0.,"pulse triggers collapse")
	expect(arena.bolts.is_empty(),"collapse removes every remaining shot")
	expect(g.v.hp==100,"no post-defeat wave contact")
	arena.projectiles(1./60.)
	expect(g.v.kills==kills+1,"last hit resolves once")

func try_move(kind:String,style:String,response:String)->void:
	attempts+=1
	var boss=kind=="mantis"
	var gap:float=BOSS[style] if boss else NORMAL[kind][style]
	var label=kind+"/"+style+" "+response
	var danger=11.53
	if response=="phase":gap=1.16
	if response=="parry":gap=1.92
	g.change("play")
	g.v.room="core" if boss else "market"
	g.v.fight="mantis" if boss else "ambush"
	g.v.pos=Vector2(danger-gap,3.3)
	g.v.hp=100
	g.v.parries=0
	g.v.dodges=0
	g.v.ward=response=="guard"
	g.city.load_room(g)
	var b=g.city.battle
	if not boss:
		for f in b.foes:f.view.free()
		b.foes.clear()
		b.spawn(kind,danger,Vector2(2.51,16.23))
	var e=b.foes[0]
	e.pos=Vector3(danger,0.,3.3)
	e.face=-1
	e.transforming=false
	e.state="approach"
	e.ready=1.9
	e.timer=.0
	e.visual()
	if boss:
		if style in ["rebound","scissor","pounce"]:
			b.phase=true
			b.circuit.boss=e
			b.circuit.charge=1000.
		e.boss.prepare(e,style)
	else:
		e.prepare()
		e.style=style
	var ready=false
	var committed=false
	var escaped=false
	var clearing=response in ["escape","short_jump"]
	var jumped:=false
	var apex:=0.
	var before=100
	var lowest=100
	var min_gap=99.
	var hits=0
	var after=0
	for k in 240:
		if e.state=="tell":
			if not ready and response=="phase" and e.timer<.093:
				b.command("dash")
				ready=true
			if not ready and response=="parry" and e.can_counter():
				b.command("pulse")
				ready=true
			if response=="back":b.hero.position.x=danger+3.7
			before=mini(g.v.hp,before)
		if e.state=="strike":
			committed=true
			if clearing and not escaped and e.progress()>.29:
				b.data.face=-1
				b.command("dash")
				escaped=true
			# Early takeoff requires a held jump. A later tap clears the
			# same wave once it is visible, with exactly the same damage rules.
			if response=="escape" and not jumped and e.progress()>.69 and b.grounded:
				Input.action_press("night_jump")
				b.command("jump")
				jumped=true
		if response=="short_jump" and not jumped and b.grounded:
			for wave in b.bolts:
				if wave.kind=="wave" and wave.dir<0 and wave.p.x-b.hero.position.x<2.50:
					b.command("jump")
					jumped=true
					break
		if clearing:apex=maxf(apex,b.hero.position.y)
		if e.state=="recover":
			after+=1
			if after>9 and b.bolts.is_empty():break
		if e.state=="approach":break
		if g.v.hp<lowest:
			lowest=g.v.hp
			hits+=1
		if committed and style=="rush" and e.state=="strike":
			min_gap=minf(min_gap,(e.pos.x-b.hero.position.x))
		await process_frame
	if clearing:
		Input.action_release("night_jump")
		expect(escaped and jumped,label+" performed both inputs")
		expect(apex>1.95 if response=="escape" else apex>1. and apex<1.48,label+" expected jump height")
	expect(before==100,label+" no wind-up damage")
	if response=="parry":
		expect(ready and not committed and e.parried and g.v.parries==1 and lowest==100,label+" pulse interrupted")
	else:expect(committed,label+" live attack")
	match response:
		"take":
			expect(lowest<100,label+" contact")
			if not boss and style=="rush":expect(min_gap>.13 and hits==1,label+" stopped at target")
		"guard":expect(lowest==100 and not g.v.ward and min_gap>.13,label+" absorbed")
		"phase":expect(g.v.dodges==1 and lowest==100 and min_gap<-.19,label+" passed through")
		"back","escape","short_jump":expect(lowest==100,label+" left hazard")
	print(label," hp ",lowest," hit count ",hits," evade ",g.v.dodges," counter ",g.v.parries," gap ",snappedf(min_gap,.01))
