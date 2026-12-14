extends "res://afterrain/world/joints.gd"
# Jiang carries his lunch tin all the way from the lab to the street.
const UNIT=1.86/625.
var scene
var cycle:=0.
var gait:=0.
var t:=0.
var facing:=-1
var velocity:=0.
var direction:=1
var last_wet:=0.
var dismissed:=false

func mount(d)->void:
	scene=d
	var f=d.actors.man
	name="Raincoat"
	attach(f,d.art.tex("residents"),UNIT,619.)
	origin_x=599.
	piece("far_leg",Vector2(572,355),Vector2(560,474),[539,332,578,324,602,347,599,457,590,483,547,490,549,376,534,374],Color(.8,.82,.89))
	piece("far_sock",Vector2(560,474),Vector2(559,563),[536,464,594,453,593,541,584,576,535,574,520,502],Color(.8,.82,.89))
	piece("near_leg",Vector2(636,355),Vector2(636,473),[601,338,641,316,680,341,694,449,671,489,606,480,599,415])
	piece("near_sock",Vector2(637,470),Vector2(637,563),[598,451,674,445,677,496,658,546,658,576,608,571,596,494])
	for i in 2:piece("foot"+str(i),Vector2(562,557),Vector2(508,557),[496,588,531,574,530,543,590,541,595,618,488,625],Color(.76,.81,.88) if i==0 else Color.WHITE)
	piece("coat",Vector2(597,350),Vector2(584,148),[466,319,507,131,582,84,664,84,693,110,728,278,705,322,669,347,644,325,622,350,608,366,535,359,483,346])
	piece("hood",Vector2(581,146),Vector2(557,45),[514,131,487,87,505,14,589,14,636,52,605,103,607,149,582,159,562,148,531,142])
	piece("hand",Vector2(517,325),Vector2(512,375),[492,314,533,318,531,369,520,396,495,390,491,362])
	piece("tin",Vector2(509,380),Vector2(509,476),[483,377,503,369,526,369,538,381,538,399,548,406,546,483,457,486,457,407,480,396])
	if d.scene=="core" and d.stage.g.flag("wake"):
		f.position.x=clampf(d.stage.data.pos.x-1.24,4.,17.1)
	if d.scene=="return":dismissed=true

func walk_to(target:Vector3,dt:float,max_speed:=3.21,alpha:=1.)->void:
	if dt<=0.:return
	var delta:Vector3=target-actor.position
	var travel=delta.length()
	var v=clampf(travel*8.23,.0,max_speed)
	velocity=move_toward(velocity,v,dt*18.53)
	var start:Vector3=actor.position
	actor.position=actor.position.move_toward(target,velocity*dt)
	var move:Vector3=actor.position-start
	draw_pose(move,dt,alpha)

func move_to(p:Vector3,dt:float,alpha:float)->void:
	var move:Vector3=p-actor.position
	actor.position=p
	draw_pose(move,dt,alpha)

func draw_pose(delta:Vector3,dt:float,opacity_v:float)->void:
	if absf(delta.x)>dt*.15:facing=1 if delta.x>0. else -1
	side=-facing
	t+=dt
	var length=Vector2(delta.x,delta.z).length()
	var walking=length>.00066
	gait=move_toward(gait,clampf(length/maxf(dt*1.96,.0001),.0,1.),dt*8.45)
	var last=cycle
	var sprint=clampf(velocity-2.91,0.,1.)
	cycle+=length/lerpf(1.39,2.05,sprint)
	if walking and floori(last*2.)!=floori(cycle*2.) and opacity_v>.57 and actor.position.distance_to(scene.stage.hero.position)<6.4:
		scene.stage.g.audio.contact("puddle" if scene.scene=="return" else "grate",sprint>.6,floori(cycle*2.)%2,false,-6.7)
	cycle=fposmod(cycle,1.)
	var w=gait
	var z_swing=sin(cycle*TAU)*w
	var hip=Vector3(598.,351.+w*(5.+8.*cos(cycle*TAU*2.-.56)),0.)
	var shoulder=hip+Vector3(-12.-18.*w-7.*z_swing,-202.+2.*sin(t*2.7)+4.*w,0.)
	var head=shoulder+Vector3(-23.+3.*cos(t*3.7),-101.+4.*z_swing,1.)
	joint("coat",hip,shoulder)
	joint("hood",shoulder,head)
	var wrist=hip+Vector3(-78.+13.*z_swing,-23.+2.*cos(t*3.),11.)
	var fist=wrist+Vector3(-5.+z_swing*23.,47.,0.)
	joint("hand",wrist,fist)
	joint("tin",fist,fist+Vector3(6.*sin(t*3.5)+18.*sin(cycle*TAU-.72)*w,95.,0.))
	for i in 2:
		var q=fposmod(cycle+.5*i,1.)
		var k=-1. if i==0 else 1.
		var swing=smoothstep(.57,1.,q)
		var lift=sin(swing*PI)*w
		var dx=(q-.275-swing)*410.*w
		var pivot=hip+Vector3(k*lerpf(33.,16.,w),1.,k*6.)
		var foot=Vector3(599.+k*lerpf(37.,14.,w)+dx,557.-lift*52.,k*13.)
		var knee=solve(pivot,foot,Vector3.LEFT,115.,109.)
		var prefix="far_" if i==0 else "near_"
		joint(prefix+"leg",pivot,knee)
		joint(prefix+"sock",knee,foot)
		joint("foot"+str(i),foot,foot+Vector3(-54.,lift*20.,.0))
	finish()
	actor.fade(opacity_v)
	actor.update_ground(t)
	if actor.shadow:actor.shadow.visible=opacity_v>.4 and actor.position.z>.32
	if water_copy and actor.position.z<.34:water_copy.visible=false

func update(dt:float,hero:Vector3)->void:
	if dt<=0. or scene.stage.g.mode=="transit" or not actor.visible:return
	if scene.scene=="core":
		if not scene.stage.g.flag("wake"):return
		var dx:float=hero.x-actor.position.x
		if absf(dx)>1.53:direction=1 if dx>0 else -1
		var distance=absf(dx)
		var x:float=clampf(hero.x-direction*1.24,3.9,17.54)
		if distance<1.45:x=actor.position.x
		var z=clampf(hero.z-.63,1.57,2.29)
		walk_to(Vector3(x,.0,z),dt,5.46 if distance>2.24 else 2.82)
	elif not dismissed:
		var dest=Vector3(8.94,0.,1.31)
		if actor.position.x>9.53:dest.z=2.18
		walk_to(dest,dt,3.56)
		if actor.position.distance_to(dest)<.02 and dest.z<1.5:
			dismissed=true
			actor.show_frame("man",1.85)
			actor.update_ground(t)
