extends "res://afterrain/world/ritsu.gd"
# Action keys are authored at 60 Hz relative to the first contact.
# Each exposure has a centre of gravity, two planted anchors, two grips
# (relative to their shoulder) and independent edge inclinations.
# [frame, Vector4(dx,height,pitch,yaw), Vector2(lead,rear),
#         Vector3(far x,y,angle), Vector3(near x,y,angle)]
const CUT=[
	[0.,Vector4(0.,174.,.12,-.19),Vector2(50.,-46.),Vector3(52.,70.,.57),Vector3(-34.,84.,2.75)],
	[1.9,Vector4(-13.,160.,-.074,.81),Vector2(57.,-49.),Vector3(24.,-68.,-1.95),Vector3(2.,78.,2.24)],
	[3.45,Vector4(2.,153.,.188,-.02),Vector2(77.,-52.),Vector3(66.,-61.,-1.01),Vector3(-58.,51.,2.7)],
	[5.,Vector4(23.,151.,.451,-.94),Vector2(95.,-55.),Vector3(99.,4.,.045),Vector3(-88.,26.,3.05)],
	[7.,Vector4(26.,143.,.505,-.72),Vector2(96.,-53.),Vector3(84.,52.,.81),Vector3(-91.,16.,3.16)],
	[10.7,Vector4(22.,149.,.415,-.56),Vector2(93.,-48.),Vector3(55.,67.,1.22),Vector3(-77.,39.,2.79)],
	[13.,Vector4(9.,163.,.26,-.25),Vector2(72.,-45.),Vector3(58.,65.,.89),Vector3(-58.,63.,2.68)],
	[16.,Vector4(0.,174.,.12,-.19),Vector2(50.,-46.),Vector3(52.,70.,.57),Vector3(-34.,84.,2.75)]]
const BACKCUT=[
	[0.,Vector4(20.,149.,.40,-.65),Vector2(92.,-48.),Vector3(57.,66.,1.17),Vector3(-74.,42.,2.79)],
	[2.5,Vector4(-4.,131.,.565,-.92),Vector2(88.,-62.),Vector3(6.,51.,2.5),Vector3(14.,81.,1.91)],
	[4.4,Vector4(11.,139.,.52,.12),Vector2(87.,-64.),Vector3(-48.,35.,2.91),Vector3(76.,54.,.99)],
	[6.,Vector4(25.,150.,.363,.98),Vector2(94.,-58.),Vector3(-85.,41.,2.99),Vector3(99.,21.,-.036)],
	[8.,Vector4(24.,166.,.073,.97),Vector2(89.,-43.),Vector3(-78.,57.,2.71),Vector3(66.,-64.,-1.09)],
	[10.6,Vector4(20.,176.,-.147,.74),Vector2(75.,-28.),Vector3(-43.,71.,2.61),Vector3(14.,-91.,-1.91)],
	[13.,Vector4(14.,172.,-.13,.53),Vector2(73.,-31.),Vector3(-8.,76.,2.31),Vector3(22.,-83.,-2.18)],
	[16.,Vector4(6.,169.,.04,.14),Vector2(58.,-45.),Vector3(51.,61.,.75),Vector3(42.,12.,-2.77)],
	[18.5,Vector4(0.,174.,.12,-.19),Vector2(50.,-46.),Vector3(52.,70.,.57),Vector3(-34.,84.,-3.53)]]
const SCISSOR=[
	[0.,Vector4(14.,173.,-.113,.61),Vector2(73.,-32.),Vector3(-19.,75.,2.49),Vector3(23.,-86.,-2.12)],
	[2.7,Vector4(-21.,143.,-.116,.96),Vector2(66.,-66.),Vector3(-36.,66.,2.54),Vector3(-36.,-78.,-2.85)],
	[5.,Vector4(-13.,132.,.047,.78),Vector2(93.,-76.),Vector3(16.,78.,1.65),Vector3(31.,-77.,-1.81)],
	[6.5,Vector4(9.,126.,.38,.05),Vector2(114.,-75.),Vector3(66.,60.,1.03),Vector3(66.,-53.,-1.03)],
	[8.,Vector4(36.,128.,.584,-.75),Vector2(120.,-74.),Vector3(99.,35.,-.385),Vector3(98.,-14.,.43)],
	[10.,Vector4(43.,120.,.67,-.92),Vector2(121.,-74.),Vector3(72.,-55.,-1.),Vector3(66.,56.,1.21)],
	[12.8,Vector4(41.,122.,.735,-.8),Vector2(120.,-71.),Vector3(14.,-77.,-2.02),Vector3(19.,75.,2.11)],
	[16.8,Vector4(30.,129.,.623,-.46),Vector2(111.,-63.),Vector3(12.,-41.,-2.53),Vector3(-39.,72.,2.77)],
	[20.,Vector4(14.,151.,.395,.16),Vector2(84.,-59.),Vector3(56.,15.,-1.26),Vector3(-61.,48.,2.99)],
	[24.,Vector4(4.,169.,.184,.06),Vector2(59.,-49.),Vector3(64.,49.,.32),Vector3(-46.,71.,2.79)],
	[26.5,Vector4(0.,174.,.12,-.19),Vector2(50.,-46.),Vector3(52.,70.,.57),Vector3(-34.,84.,2.75)]]
const LIFT=[
	[0.,Vector4(0.,142.,.44,-.3),Vector2(65.,-36.),Vector3(48.,69.,.95),Vector3(-53.,59.,2.39)],
	[1.4,Vector4(3.,129.,.49,-.71),Vector2(71.,-53.),Vector3(78.,38.,.71),Vector3(14.,83.,1.41)],
	[3.,Vector4(19.,149.,.369,.84),Vector2(61.,-43.),Vector3(91.,4.,-.24),Vector3(99.,17.,.11)],
	[5.1,Vector4(29.,173.,-.06,.93),Vector2(57.,-71.),Vector3(54.,-68.,-1.18),Vector3(77.,-42.,-.87)],
	[8.7,Vector4(14.,172.,-.31,.75),Vector2(34.,-68.),Vector3(-28.,-82.,-2.1),Vector3(25.,-89.,-1.64)],
	[12.8,Vector4(0.,171.,-.11,.34),Vector2(56.,-62.),Vector3(-74.,11.,-2.64),Vector3(76.,-28.,-.52)],
	[16.6,Vector4(0.,166.,.19,.07),Vector2(53.,-41.),Vector3(-74.,29.,-3.25),Vector3(72.,-8.,.13)]]
const CUTS=[CUT,BACKCUT,SCISSOR]
const REEL=Vector4(0.,174.,.12,-.19)
const GUARD_FAR=Vector3(52.,70.,.57)
const GUARD_NEAR=Vector3(-34.,84.,2.75)
const STANCE=Vector2(50.,-46.)
var trails:=[[],[]]
var grips:=[Vector3.ZERO,Vector3.ZERO]
var tips:=[Vector3.ZERO,Vector3.ZERO]
var previous:=""
var previous_combo:=-1
var facing:=0
var stroke:=-1
var visible_arc:=false
var muzzle:=Vector3.ZERO
var body_pose=REEL
var stance=STANCE
var guard=[GUARD_FAR,GUARD_NEAR]
var reach_start=[GUARD_FAR,GUARD_NEAR]
var root_start=REEL
var foot_start=STANCE
var airtime:=.0
var jump_turn:=.0
var weight:=.0
var last_frame:=-1.

func mount(s)->void:
	attach(s.hero,s.art.tex("runner"),UNIT,0.)
	name="Duelist"
	bind_side(true,true)

func release_pose()->void:
	for path in trails:path.clear()
	previous=""
	facing=0
	visible_arc=false
	airtime=.0
	hair_set=false

func sample_pose(keys:Array,f:float)->Array:
	var i=0
	while i<keys.size()-2 and keys[i+1][0]<f:i+=1
	var prior=keys[maxi(0,i-1)]
	var a=keys[i]
	var b=keys[i+1]
	var after=keys[mini(keys.size()-1,i+2)]
	var mix=clampf((f-a[0])/(b[0]-a[0]),.0,1.)
	var read=[]
	for k in range(1,5):
		read.append(a[k].cubic_interpolate(b[k],prior[k],after[k],mix))
	return read

func interpolate_grip(a:Vector3,b:Vector3,u:float)->Vector3:
	var p=a.lerp(b,u)
	p.z=lerp_angle(a.z,b.z,u)
	return p


func attack_pose(b,dt:float)->void:
	var face:int=b.data.face
	var act:String="air" if b.action=="idle" and not b.grounded else b.action
	var t:float=b.clock
	var r=clampf(b.elapsed/maxf(b.span,.001),0.,1.)
	var a:float=b.elapsed
	var code:int=b.combo if act=="blade" else (1 if act=="rise" else 2)
	var f=a*60.
	var turn=face!=facing or previous==""
	var changing=turn or previous!=act or (act=="blade" and code!=previous_combo) or a<last_frame-.002
	if changing:
		if turn or act in ["blade","rise","dive","dash","hurt","pulse"]:
			for path in trails:path.clear()
		reach_start=guard.duplicate()
		root_start=body_pose
		foot_start=stance
		if turn:hair_set=false
	last_frame=a
	side=face
	facing=face
	stroke=code
	var core=REEL+Vector4(2.6*cos(t*2.17),1.92*sin(t*3.27),.026*cos(t*2.17),.054*sin(t*2.61))
	var anchors=STANCE
	var far=GUARD_FAR+Vector3(2.84*sin(t*2.79),1.3*cos(t*2.79),.041*cos(t*2.38))
	var near=GUARD_NEAR+Vector3(2.1*cos(t*2.44),1.5*sin(t*2.14),.048*sin(t*2.38))
	var heel=clampf(b.landing_load,0.,1.)
	var drive=clampf(-b.vertical/12.5,-1.,1.)
	var fill=1.-drive*drive
	var active=2
	var kinetic=.0
	var dash=.0
	var air=not b.grounded
	var breath=sin(t*3.27)*1.1
	var open=not b.data.fight.is_empty()
	visible_arc=false
	match act:
		"blade","rise":
			var rising=act=="rise"
			var key=sample_pose(LIFT if rising else CUTS[code],f)
			core=key[0]
			anchors=key[1]
			far=key[2]
			near=key[3]
			var moment=3. if rising else b.IMPACT[code]*60.
			var beat=f-moment
			kinetic=smoothstep(-3.6,.28,beat)*(1.-smoothstep(1.44,9.,beat))
			active=2 if rising else code
			visible_arc=beat>=(-2. if rising else -3. if code<2 else -3.8) and beat<=(6.1 if rising else 4.75 if code<2 else 5.5)
			if air and not rising:
				core.y=lerpf(core.y,168.,.53)
				core.z+=.066+.105*drive
				far.y+=14.*kinetic
				near.y+=10.*kinetic
			open=true
		"dash":
			dash=sin(PI*r)*.32+.68
			core=Vector4(25.,135.-22.*dash,.80+.24*dash,-.84)
			anchors=Vector2(85.-37.*r,-105.+17.*r)
			far=Vector3(37.+32.*r,67.-23.*r,2.89)
			near=Vector3(-89.,-18.+28.*r,-3.17-.06*sin(r*PI))
			kinetic=dash
		"air":
			var float_up=clampf(1.-(t-b.takeoff_time)*6.,0.,1.)
			core=Vector4(3.+3.*drive,170.+6.*drive,.143+.24*fill+.198*drive,.1-.47*drive)
			far=Vector3(52.+21.*fill,-42.+47.*drive,-.33+.69*drive)
			near=Vector3(-72.-8.*drive,36.-31.*drive,2.86+.54*drive)
			core.z-=.07*float_up
			if not open:
				far=Vector3(54.+7.*drive,-17.+61.*drive,.51)
				near=Vector3(-69.+19.*drive,30.-33.*drive,2.98)
		"land","dive":
			var planted=act=="land"
			var stab=1. if planted else smoothstep(.0,.067,a)
			core=Vector4(15.,115. if planted else 151.,.624+.158*stab,.72)
			anchors=Vector2(79.,-91.) if planted else Vector2(33.,-53.)
			far=Vector3(-92.,-6.,3.32)
			near=Vector3(61.,47.,.64+stab*.71)
			active=1
			visible_arc=not planted
			kinetic=1.-(r if planted else .0)
			open=true
		"hurt":
			var stun=1.-smoothstep(.14,.97,r)
			core=Vector4(-18.*stun,164.-12.*stun,.12-.604*stun,.81*stun)
			anchors=Vector2(64.,-59.)
			far=Vector3(71.,-31.+86.*r,-.87+1.3*r)
			near=Vector3(-37.,48.+41.*r,2.55)
		"pulse":
			var kick=sin(PI*clampf(a/.122,.0,1.))
			core=Vector4(-3.-8.*kick,169.,.126-.211*kick,.92)
			anchors=Vector2(57.,-64.)
			far=Vector3(-34.,82.,2.76)
			near=Vector3(99.-13.*kick,-2.-12.*kick,-.29*kick)
			open=true
		_:
			core+=Vector4(4.,-28.,.226,.23)*heel
			anchors+=Vector2(13.,-11.)*heel
	if act in ["blade","rise"]:
		var u=smoothstep(.0,1.86 if act=="blade" else 1.38,f)
		if not turn:
			core=root_start.lerp(core,u)
			anchors=foot_start.lerp(anchors,u)
			far=interpolate_grip(reach_start[0],far,u)
			near=interpolate_grip(reach_start[1],near,u)
	var response=1.-exp(-dt*(47. if act=="dash" else 30.))
	if turn or act in ["blade","rise","pulse"] or b.time_stop>0.:response=1.
	if act=="land" and changing:response=.91
	body_pose=body_pose.lerp(core,response)
	stance=stance.lerp(anchors,response)
	guard[0]=interpolate_grip(guard[0],far,response)
	guard[1]=interpolate_grip(guard[1],near,response)
	airtime=move_toward(airtime,1. if air else .0,dt*(17. if air else 24.))
	if turn and air:airtime=.42
	jump_turn=lerpf(jump_turn,drive,1.-exp(-dt*15.))
	weight=lerpf(weight,kinetic,1.-exp(-dt*24.))
	var lean=body_pose.z
	var yaw=clampf(body_pose.w,-1.,1.)
	var hips=Vector3(body_pose.x,-body_pose.y,0.)
	var neck=hips+Vector3(99.*sin(lean),-99.*cos(lean)+breath,.0)
	var low=act in ["dive","land","dash"]
	var pitch=lean*(.58 if low else .36)+.053*kinetic-.059*jump_turn
	var hair_angle=.35+.07*sin(t*3.55)+lean*.67+.42*weight+airtime*(.48+jump_turn*.64)+.249*dash
	spine(hips,neck,pitch,lean,yaw,clampf(hair_angle,.12,1.99),.2*sin(t*4.4)+.15*weight,dt)
	var ground:float=b.floor_at(actor.position.x,actor.position.y+.06)
	for j in 2:
		stride_leg(j,hips,act,weight,dash,heel)
		grasp(j,neck,act,yaw,active,open,ground,t)
	previous=act
	previous_combo=code
	finish()
	actor.update_ground(t,ground)

func stride_leg(j:int,hips:Vector3,act:String,force:float,dash:float,heel:float)->void:
	var k=1. if j else -1.
	var anchor=stance[j]
	var hip=hips+Vector3(-k*8.,.0,k*10.)
	var roll=.0
	if j==1 and act=="blade":roll=force*(.35 if stroke==1 else .20)
	if j==1 and act=="dash":roll=dash*.59
	var floor_h=31.*cos(roll)+34.*sin(roll)
	var foot=Vector3(anchor,-floor_h,k*14.)
	if airtime>.0:
		var v=jump_turn
		var rear=Vector3(-99.-22.*dash,66.-v*27.,k*19.)
		var lead=Vector3(45.+14.*v,69.+30.*v,k*14.)
		if act=="rise":
			lead=Vector3(37.,37.,k*13.)
			rear=Vector3(-79.,109.,k*15.)
		if act=="dive":
			lead=Vector3(-19.,114.,k*14.)
			rear=Vector3(-107.,42.,k*15.)
		var suspended=rear if j==1 else lead
		var unfold=smoothstep(.19,.92,v) if act not in ["dive","dash"] else .0
		suspended=suspended.lerp(Vector3(-k*41.,139.-k*12.,k*15.),unfold*.92)
		foot=foot.lerp(hips+suspended,airtime)
		roll=lerpf(roll,lerpf(.77 if j else .341,.09,unfold),airtime)
	elif heel>0.:foot.x-=k*heel*3.5
	var knee_pole=Vector3(1.,-.17,.067*k)
	var knee=solve(hip,foot,knee_pole,THIGH,CALF)
	shoes(str(j),hip,knee,foot,roll)

func grasp(j:int,neck:Vector3,act:String,yaw:float,active:int,open:bool,ground:float,t:float)->void:
	var id=str(j)
	var k=1. if j else -1.
	var shoulder=neck+Vector3(1.-yaw*20.,18.,-21.)
	if j:shoulder=socket+Vector3(.0,.0,23.)
	var goal:Vector3=guard[j]
	var offset=Vector3(goal.x,goal.y,k*4.).limit_length(101.)
	var grasp_at=shoulder+offset
	var direction=Vector3(cos(goal.z),sin(goal.z),-.015*k).normalized()
	var length=151. if j==0 else 157.
	var clearance=clampf(actor.position.y-ground,.0,1.5)/UNIT
	var palm_open=act=="pulse" and j==1
	var show=open and not palm_open
	if show:
		# Pull the wrist through before the edge would meet the floor.
		grasp_at.y-=maxf(.0,grasp_at.y+direction.y*length+9.-clearance)
		grasp_at=shoulder+(grasp_at-shoulder).limit_length(102.)
	var elbow=solve(shoulder,grasp_at,Vector3(-.53,.89,k*.43),ARM,56.)
	var along=elbow.direction_to(grasp_at)
	var wrist=grasp_at-along*9.4
	var tip=grasp_at+direction*length
	joint("upper"+id,shoulder,elbow)
	joint("fore"+id,elbow,wrist)
	if show:
		joint("blade"+id,grasp_at,tip)
		var lift=Vector3.BACK*1.6
		joint("fist"+id,wrist+lift,grasp_at+along*3.8+lift)
		joint("palm"+id,wrist,wrist,.0)
	else:
		joint("blade"+id,grasp_at,grasp_at,.0)
		joint("fist"+id,wrist,wrist,.0)
		joint("palm"+id,wrist,wrist+along*24.)
	if palm_open:muzzle=world_at(wrist+along*25.+Vector3(0.,-1.,1.))
	grips[j]=world_at(grasp_at)
	tips[j]=world_at(tip)
	var trail:Array=trails[j]
	if show and visible_arc and (active==2 or active==j):
		if trail.is_empty() or trail.back()[0].distance_to(tips[j])>.016:trail.append([tips[j],grips[j],t])
	while not trail.is_empty() and (t-trail.front()[2]>.132 or trail.size()>9):trail.pop_front()
