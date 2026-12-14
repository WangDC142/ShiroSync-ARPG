extends RefCounted
# The intent, commitment, active beats and recovery all run on the battle
# clock. A completed beat is never applied twice, including through hit-stop.
const Mantis=preload("res://afterrain/world/mantis.gd")
const OPENING=["vault","cross","sweep","fan","rush","cross"]
const OVERLOAD=["rebound","scissor","pounce","fan","sweep","vault","cross"]
# Wind-up, active sequence and recovery (s).
const SCORE={
	"cross":[.77,.87,.63],"scissor":[.68,1.02,.57],
	"vault":[.81,1.10,.73],"pounce":[.62,.89,.51],
	"rush":[.67,.41,.71],"rebound":[.77,1.21,.62],
	"fan":[.73,.79,.53],"sweep":[.92,.53,.75]
}
var rig
var spoken:Dictionary={}
var launched:Dictionary={}
var attempts:Dictionary={}
var cycle:=0
var direction:=-1
var cycle_phase:=false
var base_x:=0.
var end_x:=0.
var second_x:=0.
var track_x:=0.
var retreat_origin:=0.
var retreat_end:=0.
var leaps:=0
var pressure:=0.
var retreat_cd:=0.
var last_choice:=""
var plate_sound:=0.
var carapace:=0.
var total_by_source:Dictionary={}
var land_y:=0.
var break_clock:=0.
var invuln_stagger:=0.
var fatal:=false
var spawn_elapsed:=0.
var last_step:=0.
var dealt:=0

func mount(e)->void:
	rig=Mantis.new()
	rig.mount(e.view,e.h.s.art.tex("elytra"))
	e.state="emerge"
	e.transforming=true
	e.timer=.82
	e.start=e.timer
	e.view.position.y=.78
	e.view.shadow.mesh.size.x=3.47
	e.ready=0.
	e.face=-1
	e.h.g.snd("wings",-4.)
	e.h.s.decor.life.stuff.respond("mantis")
	render(e,0.)

func choose(e,dist:float)->String:
	if e.h.g.drill.single():return e.h.g.drill.rehearsal.move_id()
	if e.h.phase!=cycle_phase:
		cycle=0
		cycle_phase=e.h.phase
	var options=OVERLOAD if e.h.phase else OPENING
	var id:String=options[cycle%options.size()]
	if dist>3.04 and id in ["cross","scissor","sweep"]:
		if last_choice=="fan":id="pounce" if e.h.phase else "rush"
		elif id=="scissor":id="pounce"
		else:id="fan" if dist>4.36 else "rush"
	if id==last_choice:
		id=("scissor" if e.h.phase else "cross") if dist<2.81 else ("vault" if id!="vault" else "rush")
	return id

func prepare(e,force:="")->void:
	var gap:float=absf(e.h.hero.position.x-e.pos.x)
	e.style=force if not force.is_empty() else choose(e,gap)
	last_choice=e.style
	e.state="tell"
	e.struck=false
	e.parried=false
	e.ready=.0
	var difficulty:int=e.h.g.archive.prefs.difficulty
	var notes:Array=SCORE[e.style]
	e.timer=notes[0]*[1.26,1.,.897][difficulty]*(.932 if e.h.phase else 1.)
	e.start=e.timer
	e.duration=notes[1]
	e.count+=1
	cycle+=1
	direction=e.face
	base_x=e.pos.x
	spoken.clear()
	attempts[e.style]=attempts.get(e.style,0)+1
	e.h.g.snd({"cross":"rake","scissor":"rake","pounce":"wings","vault":"wings","rush":"ratchet","rebound":"ratchet","fan":"coil","sweep":"drag"}[e.style],.6)
	if e.style in ["rebound","pounce","fan"]:e.h.g.snd("plume",-3.)

func beat(key:String,u:float,at:float)->bool:
	if u<at or spoken.has(key):return false
	spoken[key]=true
	return true

func commit(e)->void:
	e.state="strike"
	e.timer=e.duration
	e.start=e.duration
	launched[e.style]=launched.get(e.style,0)+1
	var hero=e.h.hero
	var h=e.h
	var gap:float=absf(hero.position.x-e.pos.x)
	base_x=e.pos.x
	end_x=base_x
	var limit=e.bounds
	match e.style:
		"vault","pounce":
			# Mark the last position once, then follow a ballistic arc. There
			# is no tracking, floor decal or invisible trailing hitbox.
			track_x=clampf(hero.position.x-e.face*.38,limit.x,limit.y)
			end_x=clampf(track_x+e.face*(.32 if e.style=="pounce" else .02),limit.x,limit.y)
			h.fx("dust",e.pos,e.face,1.23)
			h.g.snd("vault")
			h.g.snd("wings",-3.)
		"rush","rebound":
			end_x=clampf(base_x+direction*clampf(gap+2.36,4.4,8.54),limit.x,limit.y)
			second_x=clampf(base_x-direction*.61,limit.x,limit.y)
			h.g.snd("shunt",1.)
			h.g.snd("cleave")
		"cross","scissor":
			end_x=clampf(base_x+direction*clampf(gap-1.31,.32,1.08),limit.x,limit.y)
			h.g.snd("cleave")
		"fan":h.g.snd("wings",2.)
		"sweep":
			end_x=clampf(base_x+direction*.89,limit.x,limit.y)
			h.g.snd("drag",3.)

# A vertical body capsule against the actual world-space joints. The wings
# and back legs are visual only. Turning during a rebound clears blade history.
func separation(p:Vector3,a:Vector3,b:Vector3)->float:
	var pair=Geometry2D.get_closest_points_between_segments(
		Vector2(p.x,p.y+.245),Vector2(p.x,p.y+1.55),Vector2(a.x,a.y),Vector2(b.x,b.y))
	return pair[0].distance_to(pair[1])

func claw_gap(p:Vector3,hand:int)->float:
	var wrist:Vector3=rig.wrists[hand]
	return minf(separation(p,wrist,rig.tips[hand]),separation(p,wrist,rig.elbows[hand])+.05)

func arc_damage(e,key:String,u:float,from:float,to:float,hand:int,dmg:int,extra:=.0)->void:
	if u<from or u>to or spoken.has(key):return
	var h=e.h
	if claw_gap(h.hero.position,hand)<.43+extra:
		spoken[key]=true
		dealt+=1
		h.damage(dmg,e.face)
	elif h.action=="dash" and h.invulnerable>.0 and not h.perfect:
		for past in h.dash_path:
			if claw_gap(past,hand)<.43+extra:
				spoken[key]=true
				h.evaded(e.face)
				break

func rush_contacts(p:Vector3)->bool:
	if separation(p,rig.thorax,rig.eye)<.468:return true
	for hand in 2:
		if claw_gap(p,hand)<.39:return true
		var history:Array=rig.trails[hand]
		var n=history.size()
		if n>=2 and separation(p,history[n-2][0],rig.tips[hand])<.352:return true
	return false

func low_pass(e,key:String,u:float,a:float,b:float,power:int)->void:
	if u<a or u>b or spoken.has(key):return
	var h=e.h
	if rush_contacts(h.hero.position):
		spoken[key]=true
		dealt+=1
		h.damage(power,e.face)
	elif h.action=="dash" and h.invulnerable>.0 and not h.perfect:
		for past in h.dash_path:
			if rush_contacts(past):
				spoken[key]=true
				h.evaded(e.face)
				break

func offense(e)->void:
	var u:float=e.progress()
	var h=e.h
	var power:int=e.power
	match e.style:
		"cross","scissor":
			arc_damage(e,"first",u,.068,.382,0,power-2,.073)
			arc_damage(e,"second",u,.518,.82,1,power,.12)
			if beat("swipe",u,.445):h.g.snd("cleave",1.)
			if e.style=="scissor":
				if beat("twist",u,.761):h.g.snd("rake",2.)
				arc_damage(e,"twice",u,.777,.998,0,power-3,.08)
		"rush","rebound":
			var looping=e.style=="rebound"
			low_pass(e,"in",u,.057,.347 if looping else .796,power)
			if looping:
				low_pass(e,"out",u,.66,.941,power+1)
				if beat("coil_back",u,.352):h.g.snd("ratchet",1.4)
				if beat("streak_back",u,.538):h.g.snd("cleave")
			if int(u*18.)%3==0 and beat("wake"+str(int(u*18.)),u,.01):
				h.fx("dust",e.pos+Vector3(.47*-e.face,0.,.0),e.face,.61)
		"vault","pounce":
			if beat("fold",u,.523):h.g.snd("cleave",1.7)
			arc_damage(e,"fall",u,.59,.756,0,power)
			if beat("land",u,.785):
				h.g.snd("slam",1.2)
				h.s.impact(e.face,.99)
				h.fx("impact",Vector3(e.pos.x,.12,e.pos.z),e.face,1.16)
				var distance:float=absf(e.pos.x-h.hero.position.x)
				if not spoken.has("fall") and distance<1.96 and h.hero.position.y<1.04:
					h.damage(power+3,1 if h.hero.position.x>e.pos.x else -1)
					dealt+=1
				if e.style=="vault" or h.phase:
					for dir in [-1,1]:h.projectile(Vector3(e.pos.x+dir*.63,.177,e.pos.z),dir,"wave")
		"fan":
			for i in 3:
				if beat("feather"+str(i),u,.057+i*.31):
					h.g.snd("flux",-2.8+i)
					var pos=rig.core+Vector3(e.face*.57,.32-i*.22,.174)
					var edge=pos+Vector3(e.face*.37,.0,.0)
					h.fx("quill",edge,e.face,.78)
					var target=Vector3(h.hero.position.x,[.39,1.37,.62][i],e.pos.z)
					var aim=Vector2(e.face*maxf(2.,absf(target.x-pos.x)),target.y-pos.y).normalized()
					h.quill(edge,aim*(7.+i*.62))
					if h.phase and i==1:h.quill(edge,Vector2(aim.x,aim.y+.31).normalized()*7.48)
		"sweep":
			if beat("floor",u,.175):h.g.snd("cleave",1.)
			if beat("dust",u,.311):
				h.g.snd("slam",-2.)
				h.fx("dust",e.pos+Vector3(e.face*2.,.05,.0),e.face,1.14)
				h.projectile(Vector3(e.pos.x+e.face*1.53,.159,e.pos.z),e.face,"wave")
				if h.phase:h.projectile(Vector3(e.pos.x-e.face*.31,.16,e.pos.z),-e.face,"wave")
			arc_damage(e,"sweep",u,.22,.81,1,power+1,.19)

func strike_path(e)->void:
	var u:float=e.progress()
	var px=base_x
	var y=0.
	match e.style:
		"vault","pounce":
			var flight=clampf(u/.789,0.,1.)
			px=lerpf(base_x,end_x,smoothstep(.0,.96,flight))
			y=(1.98 if e.style=="vault" else 1.53)*4.*flight*(1.-flight)
		"rush":px=lerpf(base_x,end_x,smoothstep(0.,.90,u))
		"rebound":
			px=lerpf(base_x,end_x,smoothstep(.019,.358,u))
			if u>.438:
				e.face=-direction
				px=lerpf(end_x,second_x,smoothstep(.542,.916,u))
		"cross","scissor":
			px=lerpf(base_x,end_x,.61*smoothstep(.0,.23,u)+.39*smoothstep(.43,.701,u))
		"sweep":px=lerpf(base_x,end_x,smoothstep(.01,.49,u))
	e.pos=Vector3(px,y,e.pos.z)

func render(e,dt:float)->void:
	rig.draw_pose(e,dt)
	e.view.update_ground(e.age,0.)
	var wash=Color("ffecc7")
	if e.flash>.0:e.view.light(wash,minf(.72,e.flash*6.21))
	elif e.state=="link":e.view.light(Color("bc8af4"),.19+.054*sin(e.age*6.))
	elif e.stun>.0:e.view.light(Color("93dfed"),.117)
	elif e.h.phase:e.view.light(Color("b290ee"),.088+.022*sin(e.age*6.))
	else:e.view.light(Color.WHITE,0.)
	if not e.dead and e.state!="link":e.view.fade(1.)

func step(e,dt:float)->void:
	if e.dead or e.state=="link":return
	e.age+=dt
	e.timer-=dt
	e.ready-=dt
	e.flash=maxf(.0,e.flash-dt)
	e.exposed=maxf(.0,e.exposed-dt)
	retreat_cd=maxf(.0,retreat_cd-dt)
	plate_sound=maxf(.0,plate_sound-dt)
	carapace=move_toward(carapace,.0,dt*6.7)
	pressure=move_toward(pressure,.0,dt*8.1)
	e.stun=maxf(.0,e.stun-dt)
	invuln_stagger=maxf(.0,invuln_stagger-dt)
	var diff:float=e.h.hero.position.x-e.pos.x
	var dx=absf(diff)
	var face=1 if diff>0. else -1
	var h=e.h
	var before_x:float=e.pos.x
	match e.state:
		"emerge":
			e.pos.y=.78*(1.-smoothstep(.0,.427,e.progress()))
			if e.progress()>.43 and spawn_elapsed<.5:
				spawn_elapsed=1.
				h.fx("dust",e.pos,e.face,1.)
				h.g.snd("slam",-3.6)
				h.s.impact(e.face,.59)
			if e.timer<=0.:
				e.transforming=false
				e.state="approach"
				e.ready=.0
				e.timer=.0
		"evade":
			var u:float=e.progress()
			var travel=smoothstep(.085,.953,u)
			e.pos=Vector3(lerpf(retreat_origin,retreat_end,travel),1.21*4.*travel*(1.-travel),e.pos.z)
			if u>.72:e.face=face
			if e.timer<=0.:
				h.fx("dust",e.pos,e.face,.64)
				h.g.snd("climb",.71)
				e.state="approach"
				e.ready=.085
				e.timer=-.58
		"approach":
			e.face=face
			var ideal=2.17
			if dx>ideal:
				var speed=e.pace*(1.37 if h.phase else 1.)
				e.pos.x=clampf(e.pos.x+dt*face*speed,e.bounds.x,e.bounds.y)
			elif dx<1.15:e.pos.x=clampf(e.pos.x-face*dt*1.51,e.bounds.x,e.bounds.y)
			if e.ready<=0. and (dx<2.92 or e.timer<-.64):
				prepare(e)
			elif rig.walk_dist-last_step>.71:
				last_step=rig.walk_dist
				h.g.snd("climb",-2.)
		"tell":
			var u:float=e.progress()
			var recoil=.335 if e.style not in ["vault","pounce"] else .18
			if e.style in ["rebound","rush"]:recoil=.56
			e.pos.x=clampf(base_x-e.face*recoil*smoothstep(.0,.69,u),e.bounds.x,e.bounds.y)
			if u>.51 and beat("set",u,.51):
				h.g.snd("snap",-1.5)
				if e.style in ["rush","rebound","vault"]:
					h.fx("dust",e.pos+Vector3(-e.face*.64,.0,.0),-e.face,.48)
			if e.timer<=0.:commit(e)
		"strike":strike_path(e)
		"recover":
			if e.pos.y>.0:
				land_y+=dt*23.
				e.pos.y=maxf(.0,e.pos.y-land_y*dt)
			else:land_y=.0
			if e.timer<=0.:
				var pushed=pressure>=83. or e.parried
				e.parried=false
				if pushed and retreat_cd<=0. and dx<3.55 and h.g.archive.prefs.difficulty!=0:
					break_contact(e,face)
				else:
					e.state="approach"
					e.ready=.063 if h.phase else .12
					e.timer=.0
	if e.state in ["approach","recover"]:e.pos.x=clampf(e.pos.x+e.recoil*dt,e.bounds.x,e.bounds.y)
	e.recoil=move_toward(e.recoil,.0,dt*8.)
	e.move_x=(e.pos.x-before_x)/maxf(dt,.0001)
	render(e,dt)
	if e.state=="strike":
		offense(e)
		if e.timer<=0.:
			e.state="recover"
			e.timer=SCORE[e.style][2]*(.93 if h.phase else 1.)
			e.start=e.timer
			e.exposed=e.timer*.64

func begin_break(e)->void:
	fatal=true
	break_clock=0.
	spoken.clear()
	rig.history_clear()
	e.h.g.snd("screech",1.8)
	e.view.visible=true
	e.view.fade(1.)
	e.h.bolts.clear()

func collapse(e,dt:float)->void:
	break_clock+=dt
	e.age+=dt
	var u=clampf(break_clock/1.52,0.,1.)
	e.pos.y=maxf(0.,e.pos.y-dt*5.8)
	e.state="down"
	e.flash=.0
	rig.death=u
	render(e,dt)
	if beat("lurch",u,.16):
		e.h.g.snd("molting",-1.)
		e.h.fx("shatter",rig.core,e.face,1.21)
	if beat("crack",u,.44):
		e.h.s.impact(e.face,1.23)
		e.h.g.snd("fallout")
		e.h.g.snd("quake",-4.3)
		for v in rig.wing_tips:e.h.fx("splinters",v,e.face,1.)
		e.h.fx("impact",e.pos,e.face,1.43)
	if beat("last",u,.69):
		e.h.fx("shatter",rig.eye,e.face,1.14)
		e.h.g.snd("invert",-4.)
	e.view.light(Color("7cfff6"),.416*pow(maxf(0.,sin(u*26.)),4.))
	e.view.fade(1.-smoothstep(.62,.96,u))
	if u>.98:e.view.visible=false


# The shell turns frontal blows while the forearms are braced. A flank hit,
# a pulse counter or the landing after a committed move always bypasses it.
func take_hit(e,amount:int,source:String,dir:int)->int:
	var front:bool=(e.h.hero.position.x-e.pos.x)*e.face>=-.18
	var covered=front and e.exposed<=0. and e.state in ["tell","strike","evade","approach"]
	if e.h.g.archive.prefs.difficulty==0:covered=false
	if covered:
		if source=="blade":
			amount=roundi(amount*(.57 if e.state!="approach" else .8))
		elif source=="pulse":amount=roundi(amount*.74)
		if source in ["blade","pulse"] and plate_sound<=0.:
			plate_sound=.193
			carapace=1.
			e.h.g.snd("armor",-3.9)
			e.h.fx("flake",rig.core+Vector3(-dir*.58,-.04,.17),dir,.61)
	elif source=="blade" and e.exposed<=0. and not front:
		amount=roundi(amount*1.23)
	pressure=minf(232.,pressure+amount)
	total_by_source[source]=total_by_source.get(source,0)+amount
	return maxi(1,amount)

func break_contact(e,side:int)->void:
	# When cornered, fold the legs and vault over the attacker to open space.
	# This is a movement state, with no contact damage or invulnerability.
	retreat_origin=e.pos.x
	retreat_end=clampf(retreat_origin-side*3.87,e.bounds.x,e.bounds.y)
	if absf(retreat_end-retreat_origin)<2.28:
		retreat_end=clampf(e.h.hero.position.x+side*3.51,e.bounds.x,e.bounds.y)
	e.state="evade"
	e.face=side
	e.stun=.0
	e.exposed=.0
	e.recoil=0.
	e.timer=.476 if e.h.phase else .54
	e.start=e.timer
	e.h.g.snd("wings",.31)
	e.h.fx("dust",e.pos,-side,.83)
	leaps+=1
	pressure=0.
	retreat_cd=3.16 if e.h.phase else 3.97