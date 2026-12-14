extends "res://afterrain/world/ritsu.gd"
# Stance is measured in metres of travel. Stop and weight-transfer phases
# do not advance the footstep clock.
var stage
var heading:=""
var cycle:=.915
var cadence:=0.
var weight:=0.
var sprint:=0.
var resting:=0.
var observed_feet:=[Vector3.ZERO,Vector3.ZERO]
var contact_flags:=[false,false]
var direction:=1
var in_motion:=false
var travel_axis:=Vector2.RIGHT
var lean:=0.
var stride_length:=0.
var heel_count:=0
var palm:=Vector3.ZERO
var idle:=false
var voice:=0.
var idle_phase:=0.
var visible_talk:=.0

var frame_dt:=.0
var brake:=.0
var previous_rate:=.0

func setup(city)->void:
	stage=city
	name="Gait"
	uniformed=stage.dressed()
	attach(stage.hero,stage.art.tex("runner" if uniformed else "offduty"),UNIT,360.)

func configure(view:String,armour:bool)->void:
	if heading==view and uniformed==armour:return
	heading=view
	uniformed=armour
	clear_mesh()
	hair_set=false
	if heading=="side":
		change_texture(stage.art.tex("runner" if uniformed else "offduty"))
		bind_side(uniformed,uniformed)
	else:
		change_texture(stage.art.tex("fieldkit" if uniformed else "daywear"))
		bind_depth(heading=="back")

func reset_stride()->void:
	idle=false
	in_motion=false
	weight=0.
	resting=0.
	cycle=.915
	lean=0.
	previous_rate=.0
	brake=.0

func advance(delta:Vector2,dt:float,view:String,face:int,running:bool,quiet:=false)->void:
	frame_dt=dt
	idle=false
	visible_talk=0.
	var dist=delta.length()
	var moving=dist>.00012 and dt>.000001
	if not in_motion and not moving: return
	if moving: resting=0.
	else: resting+=dt
	if not in_motion:
		cycle=.915
		sprint=1. if running else 0.
		in_motion=true
	var rate=clampf(dist/maxf(.001,dt),0.,7.)
	# Walking into depth is intentionally slower in the exploration maps.
	# Shorten low-speed strides, without attenuating the planted foot offset.
	if moving:travel_axis=delta/dist
	var v=clampf(rate/(4.35 if running else 1.79),0.,1.)
	sprint=move_toward(sprint,1. if running else 0.,dt*8.)
	weight=move_toward(weight,1. if moving else 0.,dt*(11.8 if moving else 9.4))
	if weight<.001 and not moving:
		reset_stride()
		stage.pose(view)
		return
	configure(view,stage.dressed())
	side=face if view=="side" else 1.
	direction=face
	var previous=cycle
	# Full contact-to-contact stride is 1.55m walking and 2.65m running.
	stride_length=lerpf(1.55,2.65,sprint)*lerpf(.76,1.,v)
	cycle+=dist/stride_length
	cadence=lerpf(cadence,rate,1.-exp(-22.*dt))
	var contact=moving and floori(previous*2.)<floori(cycle*2.)
	cycle=fposmod(cycle,1.)
	brake=lerpf(brake,clampf((rate-previous_rate)*1.9,-1.,1.),1.-exp(-dt*18.))
	previous_rate=rate
	var target_lean=(1. if moving else 0.)*lerpf(.026,.236,sprint)+.086*brake
	lean=move_toward(lean,target_lean,dt*2.95)
	animate(cycle,weight,sprint,stride_length)
	if contact:
		var foot=floori(cycle*2.)%2
		heel_count+=1
		stage.footstep(foot,sprint>.48,false,-4. if quiet else lerpf(-5.,0.,v),observed_feet[foot])

func foot_arc(t:float,fast:float,stride:float)->Vector3:
	var span=stride/UNIT
	var contact=lerpf(.575,.321,fast)
	var entry=lerpf(.237,.135,fast)*span
	var x=entry-t*span
	var swing=clampf((t-contact)/(1.-contact),0.,1.)
	var heel=1.-smoothstep(0.,lerpf(.108,.059,fast),t)
	var roll=smoothstep(contact-lerpf(.148,.108,fast),contact,t)*(1.-smoothstep(lerpf(.115,.38,fast),lerpf(.56,.78,fast),swing))
	var angle=lerpf(-.174,-.061,fast)*heel+lerpf(.51,.934,fast)*roll
	var lift=0.
	if t>contact:
		# Cubic swing path with matched entry and exit velocity. The toe
		# leaves the ground last. Higher knee-drive has a longer flight phase.
		var behind=entry-span*contact
		var h=swing
		var curve=h*h*(3.-2.*h)
		var speed=span*(1.-contact)
		x=lerpf(behind,entry,curve)-speed*h*(h-1.)*(2.*h-1.)*.82
		x-=lerpf(0.,42.,fast)*pow(sin(PI*pow(h,.63)),2.)
		lift=lerpf(19.5,73.,fast)*pow(maxf(0.,sin(PI*pow(h,.73))),1.48)
		angle+=lerpf(.22,.26,fast)*sin(PI*h)*(1.-smoothstep(.20,.69,h))
		angle-=lerpf(.174,.061,fast)*smoothstep(.56,.915,h)
	var edge=12. if angle<0. else 34.
	var contact_h=31.*cos(angle)+edge*absf(sin(angle))
	# Keep the heel or toe on its local pivot during the stance roll.
	x+=clampf(31.*sin(angle),-8.,21.)
	return Vector3(x,maxf(28.,contact_h)+lift,angle)

func stand(dt:float,view:String,face:int,speaking:bool)->void:
	frame_dt=dt
	configure(view,stage.dressed())
	side=face if view=="side" else 1.
	direction=face
	idle=true
	idle_phase=stage.sim
	visible_talk=move_toward(visible_talk,1. if speaking else .0,dt*4.8)
	voice=visible_talk*(.42+.22*sin(idle_phase*10.6)+.36*sin(idle_phase*5.2))
	lean=-.016+.016*sin(idle_phase*1.91)+visible_talk*.045
	animate(.0,.0,.0,1.55)

func gesture(face:int,reach:Vector2,amount:float)->void:
	frame_dt=1./60.
	idle=false
	if in_motion:reset_stride()
	configure("side",stage.dressed())
	side=face
	var dip=clampf((1.26-reach.y)*1.06,.0,1.)
	lean=(.087+dip*.69)*amount
	animate(.0,.0,.0,1.55,Vector3(reach.x,reach.y,amount))
	lean=.0


func animate(t:float,load_weight:float,fast:float,stride:float,gesture_target:=Vector3.ZERO)->void:
	var phase=t*TAU
	var w=load_weight
	var profile=heading=="side"
	var deep=1. if heading=="front" else -1.
	var shift=sin(phase-.23)*w
	var sway=cos(phase-.037)*w
	var touch=gesture_target.z
	var arm_deploy=uniformed and profile and stage.track and stage.battle and not stage.data.fight.is_empty()
	var breath=sin(idle_phase*2.41-.24) if idle else .0
	var settle=sin(idle_phase*1.51+.77) if idle else .0
	var spring_y=cos(phase*2.-.60)
	var run_step=sin(phase*2.-.07)
	var walk_h=179.3-6.4*spring_y
	var run_h=177.-10.7*run_step
	var hip_h=lerpf(187.3,lerpf(walk_h,run_h,fast),w)
	if stage.track and stage.battle:hip_h-=stage.battle.landing_load*20.5
	if touch>.0:hip_h-=clampf((1.12-gesture_target.y)*86.,.0,72.)*touch
	var pelvis=Vector3((-10.*touch+1.8*shift if profile else 5.15*shift),360.-hip_h,.0)
	if idle:pelvis+=Vector3(2.93*settle,.77*breath+1.11*voice,.0)
	var pitch=lean+w*(.018*sin(phase*2.-1.17)+fast*.022*sin(phase*2.))
	var neck=pelvis+Vector3(99.*sin(pitch) if profile else -2.82*shift,-99.*cos(pitch),0.)
	neck.y-=lerpf(1.41*spring_y,3.65*run_step,fast)*w
	if idle:neck+=Vector3(-1.56*settle+2.*voice,breath*.83+voice*.53,.0)
	var yaw=cos(phase-.42)*w
	if profile:
		var face_angle=pitch*.36+.027*shift+.029*breath+.112*voice
		var wind=.263+w*lerpf(.166,.628,fast)+.056*shift+.067*sin(phase*2.-.7)*w+.033*settle+.062*brake
		var flutter=lerpf(.056,.174,fast)*sin(phase*2.-.8)*w+.065*sin(stage.sim*2.38)
		spine(pelvis,neck,face_angle,pitch,yaw*.39,wind-touch*lean*.53,flutter,frame_dt)
	else:joint("body",pelvis+Vector3(0.,.0,1.),neck+Vector3(0.,.0,1.))
	for n in 2:
		var i=str(n)
		var sign_x=1. if n else -1.
		var u=fposmod(t+.5*n,1.)
		var sw=cos(u*TAU-.12)*w
		var path=foot_arc(u,fast,stride)
		contact_flags[n]=u<=lerpf(.575,.321,fast)
		var foot_y=360.-lerpf(31.,path.y,w)
		var hip:Vector3=pelvis
		var ankle:Vector3
		var knee:Vector3
		var offset=path.x*w
		var roll=path.z*w
		var z=sign_x*8.6
		if profile:
			var hip_turn=sw*lerpf(5.28,7.98,fast)
			hip+=Vector3(hip_turn,sign_x*shift*1.58,z)
			var axis=Vector3(travel_axis.x*side,0.,travel_axis.y) if in_motion else Vector3.RIGHT
			ankle=Vector3(sign_x*((1.-w)*17.+18.*touch),foot_y,z)+axis*offset
			knee=solve(hip,ankle,axis+Vector3(0.,0.,.036*sign_x),THIGH,CALF)
			shoes(i,hip,knee,ankle,roll)
			var arm_phase=cos(u*TAU-.38)*w
			var shoulder=neck+Vector3(-arm_phase*lerpf(5.,8.,fast)-6.,17.+sign_x*shift*1.24,sign_x*22.)
			if n==1:shoulder=socket+Vector3(-arm_phase*2.2,.0,22.)
			var pendulum=lerpf(.318,.755,fast)
			var arm_angle=-arm_phase*pendulum-lerpf(.167,.585,fast)*w-.022
			if idle:arm_angle+=-.105+.067*settle+.082*sign_x-.136*voice
			var elbow=orbit(shoulder,ARM,arm_angle)
			var flex=lerpf(.269,1.196,fast)*w+maxf(0.,-sw)*lerpf(.182,.244,fast)+.122
			if idle:flex+=.132+.06*breath+.53*voice*(1. if n else .11)
			if arm_deploy:flex-=.25*w
			var wrist=orbit(elbow,41.5,arm_angle+flex)
			var relax=clampf(arm_angle+flex*.72-.07+.096*sin(u*TAU-1.49)*w,-1.5,1.6)
			var fingers=orbit(wrist,25.,relax)
			if touch>.0:
				var goal=Vector3(gesture_target.x/UNIT,360.-gesture_target.y/UNIT,21.)
				if n==0:goal=shoulder+Vector3(-25.+12.*sin(stage.sim*4.),99.,-14.)
				goal=shoulder+(goal-shoulder).limit_length(107.)
				fingers=fingers.lerp(goal,touch)
				var palm_dir=shoulder.direction_to(fingers)
				wrist=wrist.lerp(fingers-palm_dir*20.,touch)
				elbow=solve(shoulder,wrist,Vector3(-.94,.71,.17*sign_x),ARM,43.)
				if n==1:palm=world_at(fingers)
			sleeve(i,shoulder,elbow,wrist,fingers)
			if uniformed:running_grip(i,elbow,wrist,sw,arm_deploy)
		else:
			hip+=Vector3(sign_x*15.,sign_x*shift*2.,deep*sw*4.)
			ankle=Vector3(sign_x*lerpf(28.,13.5,w)+travel_axis.x*offset,foot_y,travel_axis.y*offset)
			knee=solve(hip,ankle,Vector3(.087*sign_x,.0,deep),THIGH,CALF)
			var toe=Vector3(ankle.x+sign_x*2.,minf(360.,ankle.y+31.-roll*6.),ankle.z+roll*24.*deep)
			leg_depth(i,hip,knee,ankle,toe)
			var shoulder=neck+Vector3(sign_x*26.,18.+sign_x*shift*1.9,-sw*deep*6.)
			var extension=w*fast
			var wrist=shoulder+Vector3(sign_x*(20.+2.6*absf(sw)-extension*12.),94.-sw*sw*lerpf(10.,33.,fast)-24.*extension,-deep*sw*lerpf(34.,51.,fast)+deep*extension*21.)
			if idle:wrist+=Vector3(sign_x*(1.67*breath+2.52*voice),-1.42*breath-2.6*voice,deep*(2.5*settle+3.7*voice))
			var elbow=solve(shoulder,wrist,Vector3(sign_x*.19,.24,-deep),44.5,53.)
			arm_depth(i,shoulder,elbow,wrist)
		observed_feet[n]=Vector3(ankle.x*side,360.-ankle.y,ankle.z)*UNIT
	finish()


func running_grip(k:String,elbow:Vector3,wrist:Vector3,swing:float,engaged:bool)->void:
	if not engaged:
		joint("blade"+k,wrist,wrist,.0)
		joint("fist"+k,wrist,wrist,.0)
		return
	var along=elbow.direction_to(wrist)
	var grip=wrist+along*9.4
	var angle=2.79+.13*swing if k=="1" else .54-.07*swing
	var tip=grip+Vector3(cos(angle),sin(angle),.0)*(157. if k=="1" else 151.)
	tip.y=minf(tip.y,sole_y-10.)
	joint("palm"+k,wrist,wrist,.0)
	joint("blade"+k,grip,tip)
	joint("fist"+k,wrist+Vector3.BACK*1.6,grip+along*3.8+Vector3.BACK*1.6)
