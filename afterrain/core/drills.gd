extends RefCounted

# The simulator owns a transient duty sheet. It must never save the campaign.
const Archive=preload("res://afterrain/core/archive.gd")
const TITLES=["脉冲反制","精准闪避","天台连战","螳螂对练"]
const Rehearsal=preload("res://afterrain/core/rehearsal.gd")
var rehearsal=Rehearsal.new()
const ENGLISH=["COUNTER","PERFECT DODGE","SURVIVAL","MANTIS"]
const GOALS=["成功反制三次","精准闪避三次","连续突破三波封锁"]
const ROUNDS=[
	[["merc",11.44],["merc",15.63]],
	[["rat",8.7],["merc",12.85],["rat",16.1],["rat",19.28]],
	[["guard",10.6],["merc",15.44],["guard",18.4]]]
var on:=false
var kind:=0
var member:=0
var wave:=0
var clear_time:=0.
var result_score:=0
var personal_best:=0
var record:=false
var progress:=0
var seconds:=0.
var intro:=0.
var cooldown:=0.
var session_difficulty:=1
var ranked:=true
var key:=""
var origin:={}
var top:={}
var lock:=false

func table(g)->String:
	return g.archive.directory+"/training.ini"

func load_table(g)->void:
	top.clear()
	var f=ConfigFile.new()
	if f.load(table(g))!=OK: return
	for difficulty in 3:
		for index in TITLES.size():
			var name="d%d_m%d"%[difficulty,index]
			var score=f.get_value("best",name,0)
			if score is int and score>=0 and score<=99999999: top[name]=score

func best(difficulty:int,index:int)->int:
	return top.get("d%d_m%d"%[difficulty,index],0)

func open(g)->void:
	if on: leave(g)
	load_table(g)
	g.change("drills",kind)
	g.audio.theme("line","rain")
	g.city.hide()

func leave(g)->void:
	if not on: return
	on=false
	g.v=origin
	g.city.hide()
	g.reset_ui()

func single()->bool:
	return on and kind==3 and rehearsal.single()

func return_to_menu(g)->void:
	if kind==3:rehearsal.open(g,self)
	else:open(g)

func sheet()->Dictionary:
	var data=Archive.fresh()
	data.room="core" if kind==3 else "roof"
	data.pos=Vector2(6.55,3.3)
	data.stock=[2,1,1]
	data.flags={"call":true,"kit":true,"brief":true}
	data.fight="mantis" if kind==3 else "drill"
	data.support=member
	return data

func start(g)->void:
	if not on: origin=g.v
	on=true
	wave=0
	progress=0
	seconds=0.
	cooldown=0.
	record=false
	result_score=0
	lock=false
	session_difficulty=g.archive.prefs.difficulty
	ranked=not single()
	key="d%d_m%d"%[session_difficulty,kind]
	personal_best=best(session_difficulty,kind)
	g.reset_ui()
	g.v=sheet()
	g.change("play")
	g.city.show()
	g.city.load_room(g)
	if single():
		var b=g.city.battle
		var enemy=b.foes[0]
		enemy.maximum=roundi(enemy.maximum*.5)
		enemy.life=enemy.maximum
		b.phase=rehearsal.overload()
	g.music()
	intro=1.60
	g.snd("seal")

func offer(g,cmd:String)->void:
	if cmd=="back":
		g.title()
		return
	if cmd in ["up","down","support","pulse"] or cmd.begins_with("ally_"):
		member=cmd.trim_prefix("ally_").to_int() if cmd.begins_with("ally_") else posmod(member+(1 if cmd in ["down","pulse"] else -1),3)
		g.snd("tick")
		return
	if cmd in ["left","right"] or cmd.begins_with("trial_"):
		kind=cmd.trim_prefix("trial_").to_int() if cmd.begins_with("trial_") else posmod(kind+(1 if cmd=="right" else -1),TITLES.size())
		g.cursor=kind
		g.snd("tick")
	elif cmd=="ok":
		if kind==3:rehearsal.open(g,self)
		else:start(g)

func fill(b)->void:
	var boundary=Vector2(2.74,19.27)
	if kind<2:
		b.spawn("guard",10.54,boundary)
		b.foes[0].shield=0
	else:
		for opponent in ROUNDS[wave]: b.spawn(opponent[0],opponent[1],boundary)

func goal()->String:
	if kind==3:return "缄默螳螂"
	if kind<2: return GOALS[kind]+"　%d / 3"%progress
	return "天台连战　%02d / 03"%(wave+1)

func advance(g)->void:
	if lock: return
	if kind==2 and wave<ROUNDS.size()-1:
		wave+=1
		lock=true
		g.v.cool=maxf(g.v.cool-3.,0.)
		g.v.hp=mini(g.v.hp+8,100)
		g.snd("found")
		g.note("本轮通过　·　生命 +8　 支援回充 3 秒",1.25)
		cooldown=1.3
	else: conclude(g)

func tick(g,dt:float)->void:
	if g.mode=="patterns":
		rehearsal.preview(g,dt)
		return
	if g.mode!="play": return
	intro=maxf(0.,intro-dt)
	if cooldown>0.:
		cooldown-=dt
		if cooldown<=0.:
			g.city.hero.position=Vector3(5.22,.0,3.3)
			g.city.hero.fade(1.)
			g.city.hero.light(Color.WHITE,0.)
			g.city.begin()
			g.city.update_camera(0.,true)
			intro=1.55
			lock=false
		return
	seconds+=dt
	var old=progress
	progress=g.v.parries if kind==0 else g.v.dodges if kind==1 else g.v.kills
	if old!=progress and kind<2:
		g.note("成功　%d / 3"%progress,1.05)
		if progress>=3: conclude(g)

func conclude(g)->void:
	if lock: return
	lock=true
	clear_time=seconds
	result_score=maxi(1,roundi(60000./(seconds+4.0))+g.v.best*8) if kind<2 else maxi(1,roundi(12000.-seconds*50.+g.v.hp*22.+g.v.parries*180.+g.v.dodges*200.+g.v.best*45.))
	if ranked and result_score>personal_best and g.archive.prefs.difficulty==session_difficulty:
		record=true
		personal_best=result_score
		top[key]=result_score
		var f=ConfigFile.new()
		for id in top: f.set_value("best",id,top[id])
		if f.save(table(g))!=OK: g.note("未能写入训练成绩",3.)
	g.change("drill_score")
	g.snd("seal")
