extends "res://afterrain/world/joints.gd"
# Clockwork mantis. World forward is left in bind space.
# Four load-bearing legs solve against the walkway. Front claws are two
# independent chains, each with its own wrist, contact point and trail.
const M=.01
const DARK=Color(.51,.64,.72)
const GOLD=Color(.88,.93,.84)
const PALE=Color(.72,.87,.89,.89)
var walk:=.0
var last_x:=0.
var speed:=0.
var recoil:=0.
var open:=0.
var folded:=0.
var stride_angle:=0.
var planted:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var elbows:=[Vector3.ZERO,Vector3.ZERO]
var wrists:=[Vector3.ZERO,Vector3.ZERO]
var tips:=[Vector3.ZERO,Vector3.ZERO]
var trails:=[[],[]]
var wing_tips:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var eye:=Vector3.ZERO
var core:=Vector3.ZERO
var thorax:=Vector3.ZERO
var first:=true
var prior_face:=0
var stance:=0.
var forward_lean:=0.
var incline:=0.
var lift:=0.
var blade_angles:=[1.0,1.1]
var hand_goals:=[Vector2.ZERO,Vector2.ZERO]
var active:=false
var death:=0.
var sign_index:=1.
var broken:=false
var walk_dist:=0.
var tremor:=0.
var wing_drive:=0.
var spring:=0.
var trail_time:=0.

func mount(a,atlas:Texture2D)->void:
	name="Elytra"
	attach(a,atlas,M,0.)
	# All segments share a single atlas so no draw sorting is required.
	piece("head",Vector2(333,369),Vector2(143,378),[104,335,131,218,223,94,348,57,458,64,566,85,559,189,422,262,407,387,326,471,235,516,161,516,98,436])
	piece("neck",Vector2(522,360),Vector2(861,369),[463,295,705,294,900,315,927,400,734,442,546,417,467,409])
	piece("shell",Vector2(978,328),Vector2(1486,339),[932,295,991,216,1350,226,1522,317,1510,381,1308,477,1073,476,947,410])
	for j in 4:
		var shade=DARK if j in [0,1] else Color.WHITE
		limb("upper"+str(j),shade)
		limb("lower"+str(j),shade)
		limb("tarsus"+str(j),shade)
		wing("wing"+str(j),Color(.52,.75,.84,.8) if j<2 else PALE)
	for j in 2:
		var shade=DARK if j==0 else Color.WHITE
		limb("humerus"+str(j),shade)
		limb("radius"+str(j),shade)
		piece("sickle"+str(j),Vector2(1386,611),Vector2(1083,916),[1032,838,1085,647,1210,565,1400,529,1457,585,1432,676,1323,725,1269,723,1130,836,1103,956,1057,949],Color(.70,.91,.91) if j==0 else Color.WHITE)
	# Two smaller breast plates conceal the shoulder and flank bearings.
	piece("breast",Vector2(978,328),Vector2(1486,339),[935,280,1000,229,1283,229,1513,321,1511,371,1258,473,1058,468,937,395],GOLD)
	piece("cheek",Vector2(533,358),Vector2(854,369),[466,294,703,292,891,316,924,401,725,441,546,419,467,408],GOLD)

func wing(id:String,c:Color)->void:
	piece(id,Vector2(86,775),Vector2(567,677),[29,718,198,663,489,628,587,657,588,711,400,856,102,844,30,819],c)

func limb(id:String,c:Color)->void:
	piece(id,Vector2(646,741),Vector2(949,742),[592,685,746,703,1006,689,1004,805,755,786,595,800],c)

func lift_at(u:float,a:float,b:float)->float:
	return smoothstep(a,b,u)

func _plan(e,dt:float)->void:
	var t:float=e.age
	var winding:bool=e.state=="tell"
	var strike:bool=e.state=="strike"
	var link:bool=e.state=="link"
	var r:float=e.recovery_ratio()
	var u:float=e.progress()
	var crouch=0.
	var thrust=0.
	var spread=0.
	var pitch=0.
	var recoil_w=0.
	var energy=0.
	var attack_u=u if strike else 0.
	var hover=0.
	var w=u if winding else 1. if strike else 1.-r if e.state=="recover" else 0.
	var breath=sin(t*2.91)
	var base_l=Vector2(-138.+sin(t*3.1)*4.,-111.+breath*7.)
	var base_r=Vector2(-98.+sin(t*3.41+.7)*6.,-101.+cos(t*2.71)*6.)
	var aim0=base_l
	var aim1=base_r
	var angle0=1.142+.062*sin(t*3.17)
	var angle1=1.23+.075*cos(t*3.71)
	var step_phase=sin(walk*TAU)
	var amount=clampf(absf(speed)/2.2,0.,1.)
	base_l.x+=step_phase*11.*amount
	base_r.x-=step_phase*12.*amount
	aim0=base_l
	aim1=base_r
	active=false
	if e.state=="emerge":
		var v=1.-smoothstep(.08,.96,u)
		crouch=46.*v
		thrust=23.*v
		spread=.26+.73*sin(PI*u)
		energy=.87
		aim0=base_l.lerp(Vector2(-43.,-75.),v)
		aim1=base_r.lerp(Vector2(-17.,-61.),v)
		angle0=lerpf(angle0,.24,v)
		angle1=lerpf(angle1,.42,v)
	if e.state in ["tell","strike","recover"] and not e.parried:
		var w0=smoothstep(.0,.85,w)
		var release=1. if e.state!="recover" else 1.-smoothstep(.0,.79,r)
		match e.style:
			"cross","scissor":
				var n=0. if winding else (attack_u if strike else 1.)
				var a=smoothstep(.01,.236,n)
				var b=smoothstep(.443,.704,n)
				var c=smoothstep(.735,.988,n) if e.style=="scissor" else 0.
				var l=Vector2(-82,-254).lerp(Vector2(-226,-89),a)
				var f=Vector2(-61,-142).lerp(Vector2(-107,-244),smoothstep(.0,.35,n)).lerp(Vector2(-234,-109),b)
				if c>.0:l=l.lerp(Vector2(-124,-212),c)
				aim0=base_l.lerp(l,w0*release)
				aim1=base_r.lerp(f,w0*release)
				angle0=lerp_angle(angle0,lerpf(-.73,1.02,a)-c*1.85,w0*release)
				angle1=lerp_angle(angle1,lerpf(.16,-.64,smoothstep(.01,.325,n))+1.81*b,w0*release)
				pitch=release*w0*(-.21+.36*a-.17*b)
				crouch=release*w0*(-23.+39.*a-12.*b)
				thrust=w0*release*(19.-51.*a+14.*b)
				spread=w0*.63
				active=strike
			"rush","rebound":
				var n=attack_u
				if e.style=="rebound" and strike:
					n=clampf((n if n<.47 else n-.47)*2.12,0.,1.)
				var k=0. if winding else smoothstep(0.,.15,n) if strike else 1.
				var strike_v=w0*release
				crouch=(32.-15.*k)*strike_v
				thrust=(31.-63.*k)*strike_v
				pitch=.12*strike_v
				spread=release*w0*(.79+.21*k)
				energy=w0
				aim0=base_l.lerp(Vector2(-57,-147).lerp(Vector2(-189,-127),k),strike_v)
				aim1=base_r.lerp(Vector2(-32,-108).lerp(Vector2(-157,-84),k),strike_v)
				angle0=lerp_angle(angle0,.46-.62*k,strike_v)
				angle1=lerp_angle(angle1,.61-.38*k,strike_v)
				active=strike
			"vault","pounce":
				var n=attack_u
				var ascent=smoothstep(0.,.38,n)
				var plunge=smoothstep(.53,.81,n)
				if e.state=="recover":
					ascent=1.
					plunge=1.
				hover=ascent-plunge
				crouch=release*w0*(47.-64.*ascent+58.*plunge)
				thrust=release*w0*(26.-17.*ascent-34.*plunge)
				spread=w0*(.85-.54*plunge)
				pitch=w0*release*(-.04+.39*hover+.23*plunge)
				energy=w0
				aim0=base_l.lerp(Vector2(-96,-130).lerp(Vector2(-187,-219),ascent).lerp(Vector2(-202,-104),plunge),release*w0)
				aim1=base_r.lerp(Vector2(-58,-98).lerp(Vector2(-129,-179),ascent).lerp(Vector2(-137,-99),plunge),release*w0)
				angle0=lerp_angle(angle0,.58-.78*ascent+1.54*plunge,w0*release)
				angle1=lerp_angle(angle1,.78-.57*ascent+1.24*plunge,w0*release)
				active=strike and n>.47
			"fan":
				var n=attack_u
				spread=w0
				energy=w0
				pitch=-.31*w0
				crouch=-37.*w0
				thrust=18.*w0
				if strike:recoil_w=sin(n*3.*PI)*12.
				aim0=base_l.lerp(Vector2(-143,-241+recoil_w),w0)
				aim1=base_r.lerp(Vector2(-93,-211-recoil_w),w0)
				angle0=lerp_angle(angle0,-.51,w0)
				angle1=lerp_angle(angle1,.09,w0)
			"sweep","shock":
				var k=0. if winding else smoothstep(.03,.47,attack_u) if strike else 1.
				crouch=release*w0*(16.+23.*k)
				thrust=(17.-43.*k)*w0*release
				pitch=.29*k*w0*release
				spread=.71*w0
				aim0=base_l.lerp(Vector2(-116,-126).lerp(Vector2(-216,-49),k),w0*release)
				aim1=base_r.lerp(Vector2(-21,-203).lerp(Vector2(-174,-79),k),w0*release)
				angle0=lerp_angle(angle0,.09+.37*k,w0*release)
				angle1=lerp_angle(angle1,-.88+1.61*k,w0*release)
				active=strike
	if e.state=="evade":
		var power=sin(PI*u)
		spread=.37+.61*power
		energy=1.
		hover=power
		pitch=-.31*power
		thrust=27.*power
		crouch=23.-39.*power
		aim0=base_l.lerp(Vector2(-64,-166),power)
		aim1=base_r.lerp(Vector2(-38,-129),power)
		angle0=lerp_angle(angle0,.38,power)
		angle1=lerp_angle(angle1,.15,power)
	if link:
		spread=1.
		energy=1.
		pitch=-.29+.043*breath
		thrust=17.
		crouch=-21.+6.*breath
		aim0=Vector2(-143,-169+breath*14.)
		aim1=Vector2(-77,-99-breath*11.)
		angle0=.28+.21*breath
		angle1=.96+.27*breath
		hover=.87
	if e.stun>0. or e.parried:
		var impact=1.-smoothstep(.46,1.,r)
		crouch=58.*impact
		thrust=22.*impact
		pitch=.39*impact
		spread=.41*impact
		aim0=base_l.lerp(Vector2(-92,-62),impact)
		aim1=base_r.lerp(Vector2(-59,-51),impact)
		angle0=lerp_angle(angle0,.38,impact)
		angle1=lerp_angle(angle1,.46,impact)
	if death>0.:
		crouch=82.*smoothstep(.11,.59,death)-16.*sin(PI*minf(1.,death*2.7))
		thrust=11.+45.*smoothstep(.17,.54,death)
		pitch=.56*death
		spread=sin(PI*smoothstep(.0,.78,death))
		energy=1.-death
		aim0=base_l.lerp(Vector2(-121,-32),smoothstep(0.,.52,death))
		aim1=base_r.lerp(Vector2(-44,-29),smoothstep(0.,.59,death))
		angle0=lerp_angle(angle0,.22,smoothstep(.0,.43,death))
		angle1=lerp_angle(angle1,.17,smoothstep(.0,.49,death))
	var relax=1.-exp(-dt*(28. if not strike else 68.))
	if first:relax=1.
	var response=1.-exp(-dt*14.) if not first else 1.
	spring=lerpf(spring,crouch,relax)
	forward_lean=lerpf(forward_lean,thrust,relax)
	incline=lerpf(incline,pitch,relax)
	open=lerpf(open,spread,response)
	wing_drive=lerpf(wing_drive,energy,response)
	lift=lerpf(lift,hover,relax)
	for j in 2:
		hand_goals[j]=hand_goals[j].lerp(aim0 if j==0 else aim1,relax)
		blade_angles[j]=lerp_angle(blade_angles[j],angle0 if j==0 else angle1,relax)
	first=false

func history_clear()->void:
	for trail in trails:trail.clear()

func position_of(p:Vector3)->Vector3:
	return actor.position+Vector3(p.x*side,-p.y,p.z)*M

func draw_pose(e,dt:float)->void:
	if prior_face!=e.face:
		prior_face=e.face
		history_clear()
	side=-e.face
	var t:float=e.age
	if not first and dt>.0:
		var moved:float=(actor.position.x-last_x)*e.face
		speed=lerpf(speed,moved/dt,1.-exp(-dt*23.))
		walk_dist+=absf(moved)
		walk=fposmod(walk+moved/1.39,1.)
	last_x=actor.position.x
	_plan(e,dt)
	var stride=clampf(absf(speed)*.41,0.,1.)
	var body_t=sin(t*2.97)
	var hop=2.73*body_t+stride*4.1*cos(walk*TAU*2.)
	var flutter=sin(t*38.+wing_drive*4.6)
	var recoil_t=clampf(e.flash*8.,0.,1.)
	var impact=sin(t*56.)*recoil_t
	var broken_t=smoothstep(.38,.937,death)
	var root=Vector3(5.+forward_lean*.51+impact*3.,-111.+hop+spring*.73,0.)
	var upper=root+Vector3(-56.+forward_lean*.45+recoil_t*13.,-76.+spring*.31+incline*37.,.4)
	var base=upper+Vector3(-11.,-11.,-.5)
	var head=base+Vector3(-4.+impact*4.,-3.+sin(t*3.56)*3.1+broken_t*11.,6.)
	var nose=head+Vector3(-59.*cos(incline),59.*sin(incline)+sin(t*2.28)*5.,1.)
	var plate_end=root+Vector3(175.-broken_t*16.,22.-open*39.+12.*e.boss.carapace-incline*57.+cos(t*2.51)*6.-broken_t*24.,0.)
	var shell_start=root+Vector3(-11.,.0,-1.)
	joint("shell",shell_start,plate_end,.341)
	joint("neck",base,root+Vector3(13.,0.,0.),.36)
	joint("breast",root+Vector3(12.,-13.,2.),upper+Vector3(1.,1.,2.),.19)
	joint("cheek",upper+Vector3(-2.,-8.,4.),head+Vector3(-14.,23.,0.),.202)
	joint("head",head,nose,.292)
	eye=position_of(nose.lerp(head,.34)+Vector3(0.,5.,0.))
	core=position_of(base.lerp(root,.48))
	thorax=position_of(root)
	# Contralateral tripod pairs. The stance phase cancels body travel.
	for i in 4:
		var near=1. if i>=2 else -1.
		var front=1. if i%2==0 else -1.
		var u=fposmod(walk+(.5 if i in [0,3] else 0.),1.)
		var swing=smoothstep(.55,1.,u)
		var offset=(u-.275-swing)*139.*stride
		var load_motion=maxf(0.,sin(PI*swing))*stride
		var z=near*7.6
		var anchor=root+Vector3(27.-front*36.,8.+incline*11.*front,z)
		var spread=1.+.0014*spring
		var target=Vector3((41.-front*(102.+near*19.))*spread+offset,-4.-load_motion*27.,z*1.41)
		var fold=root+Vector3(38.-front*(65.+near*8.),66.+7.*sin(t*4.+i),z)
		target=target.lerp(fold,lift)
		var pole=Vector3(-.55*front,-1.,.18*near)
		var knee=solve(anchor,target,pole,80.,131.)
		if broken_t>.0:
			knee.y=lerpf(knee.y,-14.-i*3.,broken_t)
			target.x+=front*broken_t*17.
		var foot=target+Vector3(-front*21.-5.,4.,.0)
		var name_idx=str(i)
		joint("upper"+name_idx,anchor,knee,.286)
		joint("lower"+name_idx,knee,target,.203)
		joint("tarsus"+name_idx,target,foot,.149)
		planted[i]=position_of(foot)
	# Glass membranes rotate out of the chitin. Their projected depth and
	# thickness follow the actual roll around the leading edge.
	for i in 4:
		var near=1. if i>=2 else -1.
		var pair=1. if i%2==0 else -1.
		var flutter_angle=sin(t*(12.+18.*wing_drive)+pair*.57+near*.71)
		var angle=lerpf(-.013+.081*pair,.75+.28*pair+near*.14+flutter_angle*(.108+.241*wing_drive),open)
		var base_w=root+Vector3(-3.+8.*pair,-25.+1.71*pair,near*4.8)
		var length=lerpf(158.,211.,open)*(1.+.078*pair)
		var tip=base_w+Vector3(length*cos(angle),-length*sin(angle),near*(1.+39.*open*flutter_angle))
		tip.y+=broken_t*(77.+26.*pair)
		tip.x+=broken_t*near*53.
		joint("wing"+str(i),base_w,tip,.153+.125*open+.029*flutter*open)
		wing_tips[i]=position_of(tip)
	for j in 2:
		var n=str(j)
		var near=-1. if j==0 else 1.
		var attach_pt=upper+Vector3(7.+near*13.,4.-near*6.,near*12.)
		var wrist=Vector3(hand_goals[j].x,hand_goals[j].y+minf(17.,spring*.23),near*17.)
		wrist.x+=broken_t*near*29.+impact*3.
		var pole=Vector3(1.,1.,-.09*near)
		var elbow=solve(attach_pt,wrist,pole,84.,92.)
		var a:float=blade_angles[j]
		var len_blade=113. if j==1 else 108.
		var tip=wrist+Vector3(-cos(a)*len_blade,sin(a)*len_blade,.0)
		if tip.y> -2.:
			var excess=tip.y+2.
			wrist.y-=excess
			tip.y-=excess
		joint("humerus"+n,attach_pt,elbow,.263)
		joint("radius"+n,elbow,wrist,.247)
		joint("sickle"+n,wrist,tip,.278)
		elbows[j]=position_of(elbow)
		wrists[j]=position_of(wrist)
		tips[j]=position_of(tip)
		var list:Array=trails[j]
		if active and (list.is_empty() or tips[j].distance_to(list.back()[0])>.035):
			list.append([tips[j],wrists[j],t])
		while not list.is_empty() and (t-list[0][2]>.115 or list.size()>9):list.pop_front()
	finish()
