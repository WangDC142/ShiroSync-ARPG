extends "res://afterrain/world/joints.gd"
# Three small machines. All measurements below are centimetres in bind space.
const FAR=Color(.61,.67,.78)
var stride:=0.
var velocity:=0.
var previous_x:=0.
var hinge:=1.
var winding:=0.
var strike:=0.
var bend_down:=0.
var recoil:=0.
var suspended:=0.
var death:=0.
var muzzle:=Vector3.ZERO
var contact:=Vector3.ZERO
var last_dir:=1

func mount(e)->void:
	attach(e.view,e.h.s.art.tex({"guard":"watchdog","rat":"splice","mimic":"ticketbox"}[e.kind]),.01,0.)
	previous_x=e.pos.x
	name="Servos"
	match e.kind:
		"guard":bind_warden()
		"mimic":bind_vendor()
		"rat":bind_rat()

func bind_warden()->void:
	for i in 2:
		var n=str(i)
		var c=FAR if i==0 else Color.WHITE
		panel("boot"+n,Vector2(933,1027),Vector2(1164,1027),847,903,1216,1117,c)
		panel("leg"+n,Vector2(653,847),Vector2(599,1152),508,784,728,1203,c)
		panel("thigh"+n,Vector2(223,869),Vector2(164,1138),116,793,344,1189,c)
		panel("arm"+n,Vector2(254,516),Vector2(157,719),78,412,346,768,c)
		panel("hand"+n,Vector2(633,461),Vector2(652,709),512,414,733,770,c)
	panel("trunk",Vector2(645,330),Vector2(644,69),442,11,832,399)
	panel("waist",Vector2(1032,644),Vector2(1033,519),857,477,1228,723)
	panel("helmet",Vector2(200,266),Vector2(205,109),65,49,374,315)
	panel("buckler",Vector2(1001,211),Vector2(1001,37),955,1,1161,410)

func bind_vendor()->void:
	panel("idle",Vector2(251,541),Vector2(251,37),102,13,402,558)
	panel("mouth",Vector2(737,541),Vector2(737,37),588,13,889,558)
	panel("jaw",Vector2(1237,248),Vector2(1437,248),988,189,1488,401)
	panel("lower",Vector2(242,830),Vector2(423,830),22,677,466,884)
	for j in 4:
		var c=FAR if j<2 else Color.WHITE
		panel("joint"+str(j),Vector2(568,762),Vector2(929,762),505,694,991,828,c)
		panel("talon"+str(j),Vector2(1112,655),Vector2(1438,992),1048,588,1466,1006,c)

func bind_rat()->void:
	var c=Color(.84,.88,.96)
	panel("snout",Vector2(373,292),Vector2(143,332),38,79,484,425)
	panel("ribs",Vector2(581,269),Vector2(934,295),512,81,1053,426)
	for j in 4:
		var tint=FAR if j<2 else Color.WHITE
		panel("hip"+str(j),Vector2(1229,205),Vector2(1372,390),1095,71,1430,458,tint)
		panel("leg"+str(j),Vector2(289,581),Vector2(231,912),169,526,345,967,tint)
		panel("paw"+str(j),Vector2(891,745),Vector2(565,788),523,671,947,856,tint)
	for i in 9:panel("tail"+str(i),Vector2(1034,748),Vector2(1477,748),1007,706,1506,791,c)

func draw_pose(e,dt:float)->void:
	side=e.face if e.kind=="guard" else -e.face
	var speed:float=(e.pos.x-previous_x)*e.face
	previous_x=e.pos.x
	var u:float=e.progress()
	var wind=smoothstep(.0,.81,u) if e.state=="tell" else 0.
	var push=sin(PI*clampf(u*1.16,0.,1.)) if e.state=="strike" else .0
	var mobile:bool=e.state in ["approach","recover"] and e.stun<=.0
	var progress_rate=1.-exp(-dt*22.)
	velocity=lerpf(velocity,minf(1.,absf(speed)/(.016+dt*.76)) if mobile else .0,progress_rate)
	if mobile:stride=fposmod(stride+speed/({"guard":1.48,"mimic":1.31,"rat":1.01}[e.kind]),1.)
	winding=lerpf(winding,wind,progress_rate)
	strike=lerpf(strike,push,1.-exp(-dt*56.))
	bend_down=lerpf(bend_down,minf(1.,e.stun*6.0),progress_rate)
	suspended=lerpf(suspended,clampf(e.lifted*1.86,0.,1.),progress_rate)
	recoil=clampf(e.knocked/.15,0.,1.)*e.recoil_dir*e.face
	match e.kind:
		"guard":warden(e,dt)
		"rat":scavenger(e)
		"mimic":vendor(e)
	finish()
	e.view.update_ground(e.age,e.base_height)
	e.view.light(Color("fff2e6"),minf(.64,e.flash*6.59))

func warden(e,dt:float)->void:
	var t:float=e.age
	var u:float=e.progress()
	var n=smoothstep(.013,.29,u)*(1.-smoothstep(.53,1.,u)) if e.state=="strike" else .0
	var low:bool=e.style=="sweep"
	var slam:bool=e.style=="shock"
	var forward=16.*n+13.*strike-10.*winding+9.*bend_down-9.*recoil
	var crouch=(.53+.47*cos(TAU*stride*2.))*velocity*5.+12.*winding+13.*strike+21.*bend_down+67.*death
	if slam:crouch+=-16.*winding+23.*n
	if low:crouch+=18.*winding+13.*n
	var pelvis=Vector3(-forward*.16,-106.+crouch,0.)
	var shoulder=pelvis+Vector3(8.+forward,-72.+absf(forward)*.42+20.*bend_down+25.*death+1.64*sin(t*3.),0.)
	var head=shoulder+Vector3(6.+9.*strike,-8.+bend_down*6.,1.)
	var tilt=.04+.18*winding+.33*strike+.59*bend_down+.91*death-.37*recoil
	joint("trunk",pelvis+Vector3(0.,-12.,.0),shoulder,.255)
	joint("waist",pelvis+Vector3(0.,1.,2.),pelvis+Vector3(1.,-26.,2.),.214)
	joint("helmet",head,head+Vector3(36.*sin(tilt),-36.*cos(tilt),0.),.211)
	for i in 2:
		var k=-1. if i==0 else 1.
		var id=str(i)
		var v=fposmod(stride+i*.5,1.)
		var swing=smoothstep(.54,1.,v)
		var step=(.27-v+swing)*148.*velocity
		var air=sin(swing*PI)*23.*velocity
		var hip=pelvis+Vector3(-k*11.,.0,k*7.)
		var ankle=Vector3(-k*(26.+winding*9.+n*12.)*(1.-.73*velocity)+step,-13.-air,k*12.)
		var knee=solve(hip,ankle,Vector3.RIGHT+k*.07*Vector3.BACK,54.,56.)
		if death>0.:knee.y=lerpf(knee.y,-14.,death)
		joint("thigh"+id,hip,knee,.208)
		joint("leg"+id,knee,ankle,.202)
		joint("boot"+id,ankle,ankle+Vector3(36.,air*.29,0.),.153)
		var clavicle=shoulder+Vector3(-9.*k,-1.,k*14.)
		var goal=Vector3(24.-k*17.+k*cos(v*TAU)*11.*velocity,-108.+crouch*.71,k*23.)
		if i==0:
			goal=Vector3(48.,-139.+2.5*sin(t*2.4),-19.)
			var rear=Vector3(30.,-142.,-19.)
			var thrust=Vector3(103.,-123.,-19.)
			if low:
				rear.y=-171.
				thrust=Vector3(114.,-51.,-19.)
			if slam:
				rear=Vector3(19.,-233.,-19.)
				thrust=Vector3(87.,-51.,-19.)
			goal=goal.lerp(rear,winding).lerp(thrust,n)
			goal.y+=27.*bend_down+51.*death
			contact=world_at(goal)
			var tilt_guard=lerpf(.03,.41,winding)+n*(-.73 if low else -.39 if slam else .21)+.4*bend_down
			hinge=move_toward(hinge,1. if e.shield>0 and not e.dead else 0.,dt*7.18)
			joint("buckler",goal,goal+Vector3(54.*sin(tilt_guard),-54.*cos(tilt_guard),0.)*hinge,.269*hinge)
		else:
			goal.x-=winding*39.+n*32.+12.*death
			goal.y+=crouch*.2
		var elbow=solve(clavicle,goal,Vector3(-.95,.55,k*.23),47.,49.)
		joint("arm"+id,clavicle,elbow,.238)
		joint("hand"+id,elbow,goal,.221)


func vendor(e)->void:
	var t:float=e.age
	var show=clampf(1.-e.timer/.96,.0,1.) if e.state=="reveal" else 1.
	var rise=smoothstep(.17,.8,show)
	var pop=smoothstep(.22,.37,show)
	var teeth=pop*(1.-death*.84)
	var body=Vector3(6.*recoil+8.*winding-14.*strike,-41.*rise+13.*bend_down+15.*winding+27.*death,0.)
	body.y+=rise*(cos(stride*TAU*2.)*3.*velocity+sin(t*4.1)*2.1)-sin(PI*rise)*17.
	var slide=sin(t*23.)*(1.-rise)*pop
	var tilt=.054*velocity*sin(stride*TAU)+.158*winding-.21*strike+.15*recoil+.58*death+.087*slide
	if e.style=="stamp":tilt+=.22*strike
	if e.style=="spill":tilt+=.35*strike
	var up=Vector3(sin(tilt),-cos(tilt),0.)
	var right=Vector3(cos(tilt),sin(tilt),0.)
	var height=184.
	var lid=body+height*up
	var revealed=smoothstep(.0,.38,pop)
	joint("mouth",body,body.lerp(lid,revealed),.38*revealed)
	# The original drinks rack recedes as a whole behind the moving jaws.
	var cover=body+Vector3.BACK*3.+up*.5
	var cover_width=.38*(1.-smoothstep(.52,1.,pop))
	joint("idle",cover,cover+up*height*(1.-smoothstep(.52,1.,pop)),cover_width)
	var maw=body+up*83.-right*12.+Vector3.BACK*6.
	var open=.50+.12*sin(t*5.3)+.49*winding-.66*strike+.23*bend_down
	if e.style=="spill":open+=.74*strike
	var gap=teeth*(13.+21.*clampf(open,0.,1.))
	var front=maw-right*(1.+19.*strike)
	var top=front+up*gap
	var lower=front-up*gap-right*strike*7.
	joint("jaw",top,top+(right+up*strike*.066)*40.*teeth,.202*teeth)
	joint("lower",lower,lower+(right+up*strike*.13)*39.*teeth,.207*teeth)
	muzzle=world_at(front-right*35.)
	contact=world_at(lower-right*35.)
	for j in 4:
		var k=-1. if j<2 else 1.
		var fore=-1. if j%2==0 else 1.
		var v=fposmod(stride+(.5 if j in [0,3] else .0),1.)
		var bend=smoothstep(.56,1.,v)
		var lean=(v-.28-bend)*131.*velocity
		var hop=sin(PI*bend)*21.*velocity
		var p=body+right*(34.*fore)+up*19.+Vector3.BACK*k*9.
		var goal=Vector3(fore*(82.+k*18.+12.*strike+winding*11.)+lean,-hop-4.*death,k*12.)
		if e.state=="strike" and e.style=="stamp":goal=goal.lerp(p+Vector3(fore*37.,22.,0.),strike)
		var knee=solve(p,goal,Vector3(fore,-.49,k*.13),44.,63.)
		knee.y=lerpf(knee.y,-13.,death)
		p=p.lerp(knee,1.-rise)
		var point=knee.lerp(goal,rise)
		joint("joint"+str(j),p,knee,.217*rise)
		joint("talon"+str(j),knee,point,.152*rise)

func scavenger(e)->void:
	var t:float=e.age
	var v=stride*TAU
	var rush:float=strike+suspended*.48
	var pitch=.08*sin(t*3.28)+.29*winding-.37*rush+.11*velocity*sin(v)+.69*death
	var y=-38.+8.*winding+6.*bend_down+6.*recoil+4.3*velocity*cos(v)+19.*death
	var shoulder=Vector3(-24.+10.*winding-12.*rush,y,0.)
	var hip=Vector3(28.+7.*rush,-39.-sin(v)*6.*velocity+18.*death,.0)
	var skull=shoulder+Vector3(-7.+3.*winding,-2.,2.)
	var nose=skull+Vector3(-31.*cos(pitch),9.+31.*sin(pitch),.0)
	joint("ribs",shoulder,hip,.13)
	joint("snout",skull,nose,.112)
	contact=world_at(nose)
	for i in 4:
		var k=-1. if i<2 else 1.
		var front=i%2==0
		var v0=fposmod(stride+(.5 if i in [0,3] else .0)+(.12 if front else .0),1.)
		var swing=smoothstep(.46,1.,v0)
		var dx=(v0-.23-swing)*101.*velocity
		var step=sin(PI*swing)*16.*velocity
		var attach_pt=(shoulder if front else hip)+Vector3(2.,0.,k*5.)
		var foot=Vector3((-25. if front else 33.)+dx+k*5.,-4.-step,k*7.)
		var fly=attach_pt+Vector3(-24. if front else 32.,13.,0.)
		foot=foot.lerp(fly,clampf(rush,0.,1.))
		var knee=solve(attach_pt,foot,Vector3(1. if front else -1.,.12,k*.19),23.5,24.)
		joint("hip"+str(i),attach_pt,knee,.068 if front else .089)
		joint("leg"+str(i),knee,foot,.08)
		joint("paw"+str(i),foot,foot+Vector3(-16.,3.+step*.38,0.),.062)
	var p=hip+Vector3(6.,1.,-2.5)
	for j in 9:
		var angle=.35+.59*sin(t*5.7-j*.79)+.26*cos(.98*j+t*2.7)-.53*rush+.23*death
		var tip=p+Vector3(7.1*cos(angle),7.1*sin(angle),.23*sin(t+j))
		tip.y=minf(-1.31,tip.y)
		joint("tail"+str(j),p,tip,.085-j*.004)
		p=tip
