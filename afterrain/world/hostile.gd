extends RefCounted

# Attacks lock their direction at the tell. No homing after the commitment.
const DATA = {
	"mimic":[162, .57,1.84,1.62,1.78,.78,.32,12],
	"merc":[122,.38,1.86,1.49,1.9,.69,.23,10],
	"rat":[62,.55,.74,1.39,2.92,.53,.31,8],
	"guard":[282,.68,2.32,2.09,1.42,.84,.31,17],
	"mantis":[1380,1.13,2.81,2.85,2.73,.78,.38,19],
	"node":[84,.58,1.52,.01,0.,.1,.1,0]
}
const Predator=preload("res://afterrain/world/predator.gd")
var boss
const Patrol=preload("res://afterrain/world/patrol.gd")
const Foundry=preload("res://afterrain/world/foundry.gd")
var machinery
var down_time:=.0
var drive:=0.
var step_meter:=0.
var foot_id:=0
var last_foot:=0.
var contact_pos:=0.
var start_x:=0.
var facing_lock:=-1
var load_sound:=false
var recovery:=0.
var jammed:=0.
var follow:=false
var touch_count:=0
var hand_path:Array=[]
var brake:=-1.
var recoil_dir:=1
var knocked:=0.
var grounded_mark:=false
var h
var view
var kind := ""
var life := 0
var maximum := 0
var shield := 0
var radius := 0.0
var size := 0.0
var reach := 0.0
var pace := 0.0
var tell := 0.0
var duration := 0.0
var power := 0
var face := -1
var state := "approach"
var timer := 0.0
var count := 0
var age := 0.0
var exposed := 0.0
var flash := 0.0
var stun := 0.0
var ready := 0.0
var style := ""
var struck := false
var reward := false
var move_x := 0.0
var recoil := 0.0
var number := 0
var bounds := Vector2.ZERO
var base_height := 0.0
var lifted:=0.
var fly:=0.
var start := 0.0
var parried := false
var transforming := false
var dead := false
var pos: Vector3:
	get: return view.position
	set(value): view.position=value

func _init(arena,body,id: String,x: float,limits: Vector2,n: int) -> void:
	h=arena
	view=body
	kind=id
	var d:Array=DATA[id]
	maximum=roundi(d[0]*[.70,1.,1.28][h.g.archive.prefs.difficulty])
	life=maximum
	radius=d[1]
	size=d[2]
	reach=d[3]
	pace=d[4]
	tell=d[5]
	duration=d[6]
	power=d[7]
	number=n
	bounds=limits
	ready=.48+n*.39
	base_height=h.floor_at(x,INF)
	pos=Vector3(x,base_height,h.s.LANE-.026*n)
	if kind=="guard": shield=104
	if kind=="node":
		maximum-=h.g.District.memories(h.data.flags)*7
		life=maximum
		state="anchor"
		view.hide()
	if kind=="mimic":
		transforming=true
		state="reveal"
		timer=.96
	if kind=="mantis":
		boss=Predator.new()
		boss.mount(self)
	elif kind!="node":
		machinery=Patrol.new() if kind=="merc" else Foundry.new()
		machinery.mount(self)
		if kind=="mimic":pos.z=1.48
		visual()
	else:visual()

func progress()->float:
	return clampf(1.-timer/maxf(.001,start),0.,1.)

func recovery_ratio()->float:
	return progress() if state=="recover" else .0

func prepare() -> void:
	if kind=="mantis":
		boss.prepare(self)
		return
	state="tell"
	struck=false
	parried=false
	follow=false
	load_sound=false
	grounded_mark=false
	brake=-1.
	facing_lock=face
	start_x=pos.x
	var distance=absf(h.hero.position.x-pos.x)
	match kind:
		"merc":
			style="rush" if distance>2.4 or (count+number)%3==1 else ("bite" if (count+number)%3==0 else "hook")
		"rat":style="pounce" if (count+number)%3==1 else "rush"
		"mimic":style=["spill","rush","stamp"][count%3]
		"guard":style="shock" if distance>4.82 else ["rush","shock","sweep"][count%3]
	if h.g.drill.on and h.g.drill.kind<2: style="rush" if h.g.drill.kind==0 else "sweep"
	var factor:float={"sweep":1.16,"shock":1.05,"pounce":1.11,"stamp":1.21,"hook":.92}.get(style,1.)
	factor*=[1.24,1.,.89][h.g.archive.prefs.difficulty]
	timer=tell*factor
	start=timer
	count+=1
	var sound:String={"mimic":"ratchet","guard":"servo","merc":"rake","rat":"chirrup"}.get(kind,"snap")
	if style=="shock":sound="coil"
	if style=="sweep":sound="drag"
	h.g.snd(sound,-2. if kind=="rat" else .0)

func can_counter()->bool:
	if state!="tell" or style not in ["bite","hook","rush","spill","fan","cross"]:return false
	var window:float={"mantis":.276,"guard":.326,"rat":.231,"merc":.256,"mimic":.332}.get(kind,.26)
	window*=[1.3,1.,.9][h.g.archive.prefs.difficulty]
	if h.g.drill.on and h.g.drill.kind==0:window+=.058
	return timer<=window and timer>.0

func launch(impulse:float)->void:
	if dead or kind not in ["merc","rat"]: return
	fly=impulse
	interrupt(.54)
	h.fx("dust",pos,face,.71)

func interrupt(t: float) -> void:
	if dead: return
	state="recover"
	stun=t
	timer=t+.13
	start=timer
	recoil=0

func receive(amount: int, source: String, direction: int) -> void:
	if dead or transforming: return
	var v=h.data
	var broken=false
	var critically=false
	if kind=="node":
		if source=="pulse": amount=14
		if source=="blade": amount+=4
	elif source=="pulse" and can_counter():
		critically=true
		parried=true
		shield=0
		interrupt((.63 if kind=="mantis" else 1.18)+(.43 if h.g.flag("notice") else 0.0))
		exposed=stun+.21
		amount+=13
		v.parries+=1
		if h.g.flag("feedback") and v.hp<100:
			v.hp=mini(100,v.hp+8)
			h.popup("回流  +8",h.hero.position+Vector3.UP*2.,Color("85fff0"),.83)
		h.fill(24.)
		h.time_stop=maxf(h.time_stop,.087)
		h.s.rumble=.88
		h.fx("shatter",pos+Vector3.UP*size*.52,face,1.)
		h.g.snd("riposte")
		h.popup("反制",pos+Vector3.UP*(size+.34),Color("75ffed"),1.04)
		if not reward:
			reward=true
			h.g.gain(3)
	elif shield>0:
		shield=maxi(0,shield-(amount if source!="haruka" and source!="duet" else 200))
		if shield>0:
			amount=maxi(1,roundi(amount*.27))
			h.fx("guard",pos+Vector3.UP*1.01,face,.8)
			h.g.snd("armor")
		else:
			broken=true
			exposed=1.85
			interrupt(1.4)
			h.g.snd("break")
			h.fx("shatter",pos+Vector3.UP,face,1.)
			h.popup("破甲",pos+Vector3.UP*(size+.26),Color("ffd475"),.86)
	elif source=="blade" and exposed>0:
		amount=roundi(amount*(1.22 if kind=="mantis" else 1.56))
		critically=true
	if source in ["ema","haruka","luna","duet"] and shield<=0 and kind!="node":
		var duration_hit:float={"ema":2.12,"haruka":.91,"luna":.77,"duet":1.46}[source]
		if kind!="mantis":
			interrupt(duration_hit)
			exposed=maxf(exposed,stun)
		elif state=="approach" and boss.invuln_stagger<=0.:
			interrupt(.72*duration_hit)
			exposed=maxf(exposed,stun)
			boss.invuln_stagger=3.4
	if source=="blade" and state=="approach" and kind in ["merc","rat"] and jammed<=0.:
		interrupt(.105)
		jammed=.77
	if source=="blade" and kind!="node":
		recoil=direction*(1.85 if kind in ["merc","rat"] else .39)
	elif source=="pulse": recoil=direction*.29
	flash=.09
	knocked=.151
	recoil_dir=direction
	var previous=life
	if h.g.drill.on and h.g.drill.kind<2: amount=0
	if kind=="mantis":amount=boss.take_hit(self,amount,source,direction)
	life=maxi(0,life-amount)
	if kind=="mantis" and not h.phase and not h.g.drill.single() and life<=maximum*.5:
		life=ceili(maximum*.50)
		h.phase_change(self)
	h.register_hit()
	var ink=Color("fff0af") if critically or broken else Color("fffcf0")
	if life<previous: h.popup(str(previous-life),pos+Vector3(.15*direction,size*.75,.1),ink,.59 if not critically else .89)
	if life<=0:
		dead=true
		view.visible=kind!="node"
		h.defeated(self)

func launch_attack()->void:
	state="strike"
	var length:float={"sweep":.46,"shock":.425,"rush":.39 if kind=="guard" else .337,"pounce":.513,"stamp":.701,"spill":.39,"hook":.448}.get(style,duration)
	timer=length
	start=length
	face=facing_lock
	contact_pos=h.hero.position.x
	start_x=pos.x
	drive=clampf(contact_pos-start_x,-3.8,3.8)
	if style in ["rush","pounce","stamp"]:
		h.fx("dust",pos,-face,.71)
	h.g.snd({"sweep":"cleave","rush":"dash","bite":"rake","hook":"cleave","shock":"shunt","pounce":"growl","stamp":"vault","spill":"shunt"}.get(style,"snap"),-.5)

func motion_strike(dt:float)->float:
	var u=progress()
	var height=.0
	match style:
		"shock":
			if u>=.245 and not struck:
				struck=true
				h.projectile(pos+Vector3(.79*face,.129,.04),face,"wave")
				h.fx("impact",pos+Vector3(face*.79,.13,.04),face,.67)
				h.s.impact(face,.51)
				h.g.snd("slam",-3.3)
		"spill":
			if u>=.124 and not struck:
				struck=true
				var rim:Vector3=machinery.muzzle
				h.projectile(rim,face,"ring")
				h.fx("muzzle",rim,face,.68)
				h.g.snd("surge",-2.)
			if h.g.archive.prefs.difficulty>0 and u>.61 and not follow:
				follow=true
				h.projectile(pos+Vector3(face*.72,.248,.04),face,"wave")
				h.g.snd("shunt")
		"rush":
			var v=sin(PI*clampf(u/.891,0.,1.))
			move_x=face*(13.2 if kind=="guard" else 10.81 if kind=="rat" else 9.32)*v
			if kind=="rat":height=sin(u*PI)*.43
		"stamp","pounce":
			var t=clampf(u/.78,0.,1.)
			height=4.*t*(1.-t)*(.94 if style=="pounce" else 1.47)
			var next=clampf(start_x+drive*smoothstep(0.,.92,t),bounds.x,bounds.y)
			move_x=(next-pos.x)/maxf(dt,.00001)
			if u>=.78 and not grounded_mark:
				grounded_mark=true
				h.fx("dust",Vector3(pos.x,base_height,pos.z),face,.76)
				if style=="stamp":
					h.s.impact(face,.74)
					h.g.snd("crash",-3.)
					h.fx("impact",pos+Vector3.UP*.07,face,.73)
				else:h.g.snd("snap",-4.)
		"sweep","bite","hook":
			# The drive is committed at takeoff. A sidestep leaves the
			# attacker facing the wrong way until the end of recovery.
			var reach_step=1.37 if style=="sweep" else 1.13 if style=="hook" else 1.04
			var mark=smoothstep(.012,.436 if style=="sweep" else .56,u)
			var next=start_x+face*minf(maxf(.0,face*drive-.48),reach_step)*mark
			move_x=(clampf(next,bounds.x,bounds.y)-pos.x)/maxf(dt,.0001)
	if brake>=.0:
		brake+=dt
		move_x=-face*(1.91 if kind=="guard" else 2.07)*sin(PI*clampf(brake/.16,0.,1.))
	if timer<=0.:
		state="recover"
		recovery=.58 if style in ["sweep","stamp","pounce"] else (.334 if kind=="rat" else .46)
		timer=recovery
		start=recovery
		ready=.0
		exposed=maxf(exposed,recovery*.65)
	return height

func resolve_contact()->void:
	# Test the leading jaw, snout, glove or shield after posing this frame.
	# A charge that connects brakes at the victim. Phasing through it leaves
	# the original momentum intact for a punish from the other side.
	var u=progress()
	var tip:Vector3=machinery.contact
	var base=pos+Vector3(face*.075,clampf(tip.y-pos.y,.23,size*.78),0.)
	var extend=.0
	var depth=.0
	var active=false
	match style:
		"rush":
			active=u>=.096 and u<.834
			extend=.13 if kind=="guard" and shield>0 else .045
			depth=.245 if kind=="guard" else .181
		"sweep":
			active=u>=.14 and u<.618
			extend=.25 if shield>0 else .074
			depth=.35 if shield>0 else .22
		"bite","hook":
			active=u>=.135 and u<.68
			extend=.043
			depth=.169
		"pounce":
			active=u>=.24 and u<.836
			depth=.22
		"stamp":
			active=u>=.769 and u<.901
			depth=.84
		_:return
	tip.x+=face*extend
	if active and style in ["hook","bite","sweep"]:
		if hand_path.is_empty() or tip.distance_to(hand_path.back()[0])>.029:
			hand_path.append([tip,base.lerp(tip,.54),h.clock])
	if struck or not active:return
	var p:Vector3=h.hero.position
	var slipped:bool=h.action=="dash" and h.invulnerable>.0
	if not in_reach(p,tip,depth):
		# A dash can clear the entire contact plane between takeoff and
		# extension. Test the last 7 physics poses for the evade bonus only.
		if slipped and not h.perfect and u<.42 and style!="stamp":
			for past in h.dash_path:
				if in_reach(past,tip,depth):
					h.evaded(face)
					struck=true
					break
		return
	var defended:bool=h.data.ward and h.invulnerable<=.0
	h.damage(power,face)
	struck=true
	touch_count+=1
	if slipped:return
	if style in ["rush","bite","hook","sweep"]:
		brake=0.
		if style=="rush":h.fx("dust",pos,-face,.58)
	if defended:
		h.s.impact(face,.39)
		h.time_stop=maxf(h.time_stop,.044)
		h.fx("flake",tip,face,.71)
		knocked=.142
		recoil_dir=face

func in_reach(p:Vector3,tip:Vector3,depth:float)->bool:
	var distance=(p.x-pos.x)*face
	if style=="stamp":return absf(distance)<=1.41 and p.y-base_height<=1.12 and p.y>=base_height-1.35
	if distance<-.18 or distance>(tip.x-pos.x)*face+depth+.316:return false
	return tip.y+depth>=p.y+.053 and tip.y-depth<=p.y+1.71

func tick(dt:float)->void:
	if dead or state=="link":return
	if kind=="mantis":
		boss.step(self,dt)
		return
	age+=dt
	flash=maxf(0.,flash-dt)
	if kind=="node":return
	timer-=dt
	ready-=dt
	stun=maxf(0,stun-dt)
	exposed=maxf(0,exposed-dt)
	jammed=maxf(0.,jammed-dt)
	knocked=maxf(0.,knocked-dt)
	move_x=0.
	if lifted>.0 or fly>0.:
		fly-=dt*22.4
		lifted=maxf(0.,lifted+fly*dt)
		if lifted<=0.:
			fly=0.
			h.fx("dust",pos,face,.58)
			h.g.snd("snap",-5.)
		else:timer=maxf(timer,.1)
	var diff:float=h.hero.position.x-pos.x
	var dx=absf(diff)
	var side=1 if diff>0 else -1
	var hop=0.
	var u=progress()
	match state:
		"reveal":
			var v=clampf(1.-timer/.96,0.,1.)
			var k=smoothstep(.19,.92,v)
			pos.z=lerpf(1.48,h.s.LANE,k)
			hop=sin(PI*k)*.34
			if v>.27 and not load_sound:
				load_sound=true
				h.g.snd("ratchet",1.7)
				h.fx("flake",pos+Vector3.UP*.86,face,.71)
			if timer<=0:
				state="approach"
				transforming=false
				h.g.snd("crash",-2.)
				h.s.impact(-1,.56)
				h.fx("shatter",pos+Vector3.UP,1,.9)
		"approach":
			if dx>.14:face=side
			if dx<11.24:
				var range_start=reach+.34
				var near=dx<range_start
				var accepts_distance=kind in ["mimic","guard"] or (kind=="merc" and (count+number)%3==1 and dx<3.6)
				var poke=accepts_distance and timer<-.92 and dx<7.4 and not (h.g.drill.on and h.g.drill.kind==1)
				if ready<=0. and (near or poke) and h.can_commit(self):prepare()
				elif dx>range_start*.81:
					move_x=side*pace*(1.+.116*cos(age*4.1+number))
				elif dx<radius+.35 or (dx<1.71 and kind=="merc" and not h.can_commit(self)):
					move_x=-side*pace*.59
			for other in h.foes:
				if self==other or other.dead or other.transforming:continue
				var gap:float=pos.x-other.pos.x
				if absf(gap)<(radius+other.radius)*.95:move_x+=signf(gap)*pace*.78
		"tell":
			var back:float=.36 if kind=="guard" else .13 if kind=="rat" else .241
			var q=smoothstep(.0,.572,u)
			var shift=facing_lock*back*(.13*smoothstep(.69,.99,u)-q)
			move_x=(clampf(start_x+shift,bounds.x,bounds.y)-pos.x)/maxf(dt,.0001)
			if u>.57 and not load_sound:
				load_sound=true
				h.g.snd("snap" if kind in ["guard","merc"] else "growl",-2. if kind!="rat" else -5.)
				if style in ["rush","sweep"]:h.fx("dust",pos+Vector3(-face*.34,.04,0),-face,.33)
			if timer<=0.:launch_attack()
		"strike":hop=motion_strike(dt)
		"recover":
			if timer<=0.:
				state="approach"
				ready=.16 if kind!="rat" else .245
				parried=false
				start=.01
			elif stun<=.0 and u>.42:
				move_x=-face*minf(pace,1.47)*sin((u-.42)/.58*PI)
	var x=clampf(pos.x+(move_x+recoil)*dt,bounds.x,bounds.y)
	if state=="approach" and absf(move_x)>.01:
		step_meter+=absf(x-pos.x)
		if step_meter-last_foot>(.41 if kind=="rat" else .74):
			last_foot=step_meter
			foot_id=1-foot_id
			if dx<7.:
				if kind=="merc":h.g.audio.contact("deck",false,foot_id,false,-3.2)
				elif kind=="rat":h.g.snd("snap",-9.)
				elif kind=="guard":h.g.snd("climb",.14)
				else:h.g.snd("drag",-6.)
	recoil=move_toward(recoil,0,dt*10)
	base_height=h.floor_at(x,INF)
	pos=Vector3(x,base_height+hop+lifted,pos.z)
	visual(dt)
	if state=="strike":resolve_contact()
	while not hand_path.is_empty() and h.clock-hand_path[0][2]>.116:hand_path.pop_front()

func visual(dt:=.01667)->void:
	if kind=="node":return
	if kind=="mantis":
		boss.render(self,dt)
		return
	machinery.draw_pose(self,dt)

func fallout(dt:float)->void:
	down_time+=dt
	age+=dt
	var u=clampf(down_time/.455,0.,1.)
	var sink=smoothstep(.06,.79,u)
	pos.y=move_toward(pos.y,base_height,dt*5.71)
	machinery.death=sink
	machinery.draw_pose(self,dt)
	view.light(Color("cdfff9"),.61*(1.-smoothstep(.01,.34,u)))
	view.fade(1.-smoothstep(.36,.97,u))
	if view.shadow:view.shadow.scale*=1.-.19*sink
	if u>=1.:view.hide()