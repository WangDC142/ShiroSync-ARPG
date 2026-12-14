extends "res://afterrain/world/joints.gd"
# A street patrol suit is driven by a moving pelvis, a weight-bearing foot
# and two independent arms. The tattered mantle trails the shoulders independently.
var previous_x:=0.
var phase:=.32
var load_step:=0.
var windup:=0.
var launch:=0.
var lowered:=0.
var death:=0.
var drift:=0.
var contact:=Vector3.ZERO

func mount(e)->void:
	name="Patrol"
	attach(e.view,e.h.s.art.tex("strider"),.00532,0.)
	previous_x=e.pos.x
	var far=Color(.71,.73,.84)
	# Independent mantle, belt and textile panels keep their shape as the
	# upper body rotates. Shoulder, knee and wrist axes sit at the drawn hubs.
	panel("coattails",Vector2(1183,81),Vector2(888,355),811,28,1226,421,far)
	panel("jacket",Vector2(629,381),Vector2(620,80),481,2,740,421)
	panel("belt",Vector2(1016,681),Vector2(1016,522),849,456,1177,778)
	panel("head",Vector2(241,308),Vector2(233,98),43,52,387,379)
	for j in 2:
		var n=str(j)
		var ink=Color.WHITE if j==1 else far
		panel("femur"+n,Vector2(210,892),Vector2(228,1187),103,805,332,1238,ink)
		panel("shin"+n,Vector2(608,859),Vector2(573,1186),509,800,674,1233,ink)
		panel("toe"+n,Vector2(956,1063),Vector2(1174,1063),847,923,1218,1216,ink)
		panel("sleeve"+n,Vector2(232,498),Vector2(195,750),105,417,319,790,ink)
		panel("arm"+n,Vector2(551,492),Vector2(640,740),491,425,709,800,ink)

func draw_pose(e,dt:float)->void:
	var t:float=e.age
	var u:float=e.progress()
	side=e.face
	var step:float=(e.pos.x-previous_x)*side
	previous_x=e.pos.x
	var stride:bool=e.state in ["approach","recover"] and e.stun<.03 and step!=0.
	if stride:phase=fposmod(phase+step/1.43,1.)
	var weight=clampf(absf(step)/maxf(.0001,dt*1.57),0.,1.) if stride else .0
	load_step=lerpf(load_step,weight,1.-exp(-dt*17.))
	windup=lerpf(windup,smoothstep(.0,.77,u) if e.state=="tell" else .0,1.-exp(-dt*32.))
	var beat=.0
	if e.state=="strike":
		var lock=.48 if e.style=="rush" else .37
		beat=smoothstep(.0,.227,u)*(1.-smoothstep(lock,.94,u))
	launch=lerpf(launch,beat,1.-exp(-dt*46.))
	var recoil=clampf(e.knocked/.15,0.,1.)*e.face*e.recoil_dir
	lowered=lerpf(lowered,minf(1.,e.stun*5.),1.-exp(-dt*19.))
	var air=clampf(e.lifted*1.8,0.,1.)
	var w=load_step
	var bob=sin(phase*TAU)
	var turn=-.11*windup+.4*launch+.081*w-.29*lowered-.31*recoil
	var compression=16.*windup+23.*launch+18.*lowered+death*102.+11.*air
	var root=Vector3(9.*launch-11.*windup-13.*recoil,-187.+compression+w*cos(phase*TAU*2.)*5.,0.)
	var lean=turn-death*.91
	var spine=root+Vector3(134.*sin(lean),-134.*cos(lean)+1.67*sin(t*2.97),0.)
	var tail_d=clampf(.21*w+.27*launch+.106*windup+.114*sin(t*3.76+e.number)*w,.0,1.)
	drift=lerpf(drift,tail_d,1.-exp(-dt*9.73))
	var seam=spine.lerp(root,.16)+Vector3(-18.,.0,-32.)
	var hem=seam+Vector3(-67.-drift*123.-air*47.,156.-drift*89.+5.*sin(t*4.6),0.)
	joint("coattails",seam,hem,.342)
	joint("jacket",root,spine,.382)
	joint("belt",root+Vector3(-3.,14.,3.),root.lerp(spine,.13)+Vector3(-1.,0.,3.),.267)
	var neck=spine+Vector3(2.,3.,3.)
	joint("head",neck,neck+Vector3(sin(lean*.82)*59.,-cos(lean*.82)*59.,.0),.288)
	for i in 2:
		var n=str(i)
		var k=-1. if i==0 else 1.
		var v=fposmod(phase+.5*i,1.)
		var swing=smoothstep(.565,1.,v)
		var offset=(.257-v+swing)*268.*w
		var height=sin(PI*swing)*28.*w
		var hip=root+Vector3(-k*8.,0.,14.*k)
		var foot=Vector3(offset-k*(32.+windup*25.+launch*57.)*(1.-w)-air*(44.+k*31.),-29.-height-air*(27.+k*21.),k*18.)
		var knee=solve(hip,foot,Vector3(1.,-.23,.13*k),87.,89.)
		if death>.0:knee.y=lerpf(knee.y,-26.,death)
		joint("femur"+n,hip,knee,.264)
		joint("shin"+n,knee,foot,.247)
		var roll=.43*sin(swing*PI)*w
		joint("toe"+n,foot,foot+Vector3(43.*cos(roll),43.*sin(roll),0.),.205)
		var shoulder=spine+Vector3(-6.*k,23.,29.*k)
		var hand=shoulder+Vector3(-cos(v*TAU)*47.*w+23.-16.*k,95.-12.*w-19.*k,2.*k)
		if i==0:
			hand=hand.lerp(shoulder+Vector3(46.,6.,.0),windup)
			var target=Vector3(117.,-8.,0.)
			if e.style=="hook":target=Vector3(104.,-43.+u*58.,-.0)
			elif e.style=="rush":target=Vector3(101.,12.,.0)
			hand=hand.lerp(shoulder+target,launch)
			contact=world_at(hand)
		else:
			hand=hand.lerp(shoulder+Vector3(-39.,56.,0.),windup)
			hand=hand.lerp(shoulder+Vector3(-27.,74.,0.),launch)
		hand=hand.lerp(shoulder+Vector3(61.*k,55.,0.),lowered)
		var elbow=solve(shoulder,hand,Vector3(-.74,.79,.25*k),55.,63.)
		joint("sleeve"+n,shoulder,elbow,.264)
		joint("arm"+n,elbow,hand,.259)
	finish()
	e.view.update_ground(t,e.base_height)
	e.view.light(Color("fff4e6"),minf(.67,e.flash*6.72))
