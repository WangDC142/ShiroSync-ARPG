extends RefCounted
# These routes have sockets at both ends, including the return lift and shortcut.
const ROUTES={
	"home/street":["exit","lift"],"street/home":["lift","exit"],
	"office/street":["door","office"],"street/office":["office","door"],
	"laundry/street":["leave","dream"],"street/laundry":["dream","leave"],
	"platform/street":["west","train"],"street/platform":["train","west"],
	"platform/market":["hatch","lower"],"market/shaft":["relay","service"],
	"platform/shaft":["hatch","gate"],"shaft/platform":["gate","hatch"],
	"shaft/core":["gate","entry"],"core/return":["out","office"]
}
var origin:=""
var destination:=""
var path:Array=[]
var door
var clock:=0.
var depart_length:=0.
var arrival_length:=0.
var begin:=Vector3.ZERO
var end:=Vector3.ZERO
var waiting:=Vector3.ZERO
var pocket:=Vector3.ZERO
var aligned:=Vector3.ZERO
var approach:=0.
var through:=0.
var emerged:=false
var locked:=false
var speed:=1.
var chamber:=false
var passenger
var passenger_from:=Vector3.ZERO
var entered:=false
var last_alpha:=1.

func prepare(g)->void:
	origin=g.v.room
	destination=g.trip
	path=ROUTES[origin+"/"+destination]
	door=g.city.decor.life.entries[path[0]]
	begin=g.city.hero.position
	chamber=door.style=="canopy"
	aligned=door.mouth+Vector3.BACK*minf(1.01,maxf(.52,begin.z-door.mouth.z))
	pocket=door.mouth+Vector3.FORWARD*(.47 if chamber else .87)
	approach=clampf(begin.distance_to(aligned)/3.72,.20,.96)
	through=clampf(aligned.distance_to(pocket)/2.65,.45,.78)
	depart_length=approach+through+.62
	clock=0.
	g.city.moving=false
	g.city.speed=Vector2.ZERO
	g.city.hero.fade(1.)
	g.city.hero.light(Color.WHITE,0.)
	g.city.hero.body.rotation=Vector3.ZERO
	g.city.gait.reset_stride()
	g.city.highlighted=""
	g.city.pose("back")
	g.city.look="back"
	if origin=="core" and g.city.decor.actors.has("man"):
		passenger=g.city.decor.passenger
		passenger_from=passenger.actor.position
		approach=maxf(approach,clampf(passenger_from.distance_to(door.mouth)/4.47-.45,.25,1.34))
		depart_length=approach+through+.62
	g.snd("keycap",-2.)

func cross(g,dt:float)->void:
	# A held walk input during a transition is harmless. The last safe landing
	# is saved before any cinematic pose moves the hero behind the threshold.
	if g.down("skip"):speed=move_toward(speed,1.82,dt*2.)
	var step=dt*speed
	clock+=step
	if g.arrived:approach_city(g,step)
	else:leave_city(g,step)

func step_to(g,target:Vector3,dt:float,back:bool,opacity:=1.)->void:
	var city=g.city
	var delta:Vector3=target-city.hero.position
	city.hero.position=target
	city.moving=delta.length()>.00055
	var along=absf(delta.x)>absf(delta.z)*1.36 and absf(delta.x)>.003
	var heading="side" if along else ("back" if back else "front")
	if along:g.v.face=1 if delta.x>0. else -1
	city.look=heading
	var velocity=Vector2(delta.x,delta.z)
	if city.moving or city.gait.in_motion:
		city.gait.advance(velocity,dt,heading,g.v.face,velocity.length()>dt*3.64,true)
	elif not city.gait.visible:city.pose(heading)
	city.hero.fade(opacity)
	city.hero.update_ground(city.sim)
	if city.hero.shadow:city.hero.shadow.visible=target.z>=door.mouth.z-.25 and opacity>.12
	if city.hero.wet and target.z<door.mouth.z+.22:
		city.hero.reflected.visible=false
		if city.gait.water_copy:city.gait.water_copy.visible=false
	var a=clampf((1.23-target.z+door.mouth.z)*.165,0.,.19)
	city.hero.light(door.illum,a*door.phase)
	city.shiro.fade(opacity)
	last_alpha=opacity

func leave_city(g,dt:float)->void:
	var t=clock-approach
	var open_at=maxf(.01,approach-.35)
	var open=smoothstep(open_at,open_at+.52,clock)
	var close=smoothstep(through+.018,through+.444,t)
	var position=begin.lerp(aligned,smoothstep(.0,approach,clock))
	var u=clampf(t/through,0.,1.)
	if t>=0.:
		var leave=u*u*(2.42-1.42*u)
		position=aligned.lerp(pocket,leave)
	door.set_open(open*(1.-close))
	if t>=.0 and open>.91:entered=true
	if door.style=="lift":
		door.lift_car.position.y=-smoothstep(through-.04,through+.58,t)*.75
		position.y=door.lift_car.position.y*.65
	if passenger!=null:
		# Enter a pace ahead, leaving enough room for both travellers.
		var v=clampf((t+.094)/through,0.,1.)
		var near=aligned+Vector3(-.46,.0,.21)
		var point=passenger_from.lerp(near,smoothstep(.0,maxf(.1,approach-.094),clock))
		if v>.0:point=near.lerp(pocket+Vector3(-.241,position.y,.02),smoothstep(.0,1.,v))
		passenger.move_to(point,dt,1.-smoothstep(.85,1.,v))
	step_to(g,position,dt,true,1.-smoothstep(.90,1.,u))
	g.fade=smoothstep(through+.275,through+.605,t)
	if clock>=depart_length:
		locked=door.did_close
		transfer(g)

func transfer(g)->void:
	g.arrived=true
	g.fade=1.
	g.v.room=g.trip
	g.v.fight=g.travel_fight
	g.v.pos=g.landing
	g.v.face=1
	if not g.v.fight.is_empty():
		g.v.hp=maxi(g.v.hp,62)
		g.v.pos=Vector2(g.RETURN_POS[g.v.fight],3.3)
	passenger=null
	g.city.load_room(g)
	end=g.city.hero.position
	g.checkpoint()
	g.music()
	g.notice_t=0.
	g.show_intro=2.34
	door=g.city.decor.life.entries[path[1]]
	clock=0.
	chamber=door.style=="canopy"
	pocket=door.mouth+Vector3.FORWARD*(.49 if chamber else .86)
	waiting=door.mouth+Vector3.BACK*minf(.99,maxf(.6,end.z-door.mouth.z-.22))
	through=clampf(pocket.distance_to(waiting)/2.58,.45,.82)
	approach=clampf(end.distance_to(waiting)/3.63,.25,.88)
	arrival_length=.415+through+approach+.145
	g.city.hero.position=pocket
	if door.style=="lift":
		door.lift_car.position.y=-.62
		g.city.hero.position.y=door.lift_car.position.y*.65
	g.city.look="front"
	g.city.pose("front")
	g.city.hero.fade(.0)
	if destination=="return" and g.city.decor.passenger:
		passenger=g.city.decor.passenger
		passenger.dismissed=false
		passenger.actor.position=pocket+Vector3(-.27,.0,-.11)
		passenger.actor.fade(0.)
	g.city.shiro.position=pocket+Vector3(-.32,1.46,.0)
	g.city.shiro.fade(.0)
	g.city.update_camera(0.,true)
	g.snd("chime",-5.)
	emerged=true

func approach_city(g,dt:float)->void:
	var t=clock-.415
	g.fade=1.-smoothstep(.006,.295,clock)
	var open=smoothstep(.123,.604,clock)
	var close=smoothstep(through-.076,through+.253,t)
	door.set_open(open*(1.-close))
	var u=clampf(t/through,0.,1.)
	var position=pocket.lerp(waiting,smoothstep(0.,1.,u))
	if t>through:
		position=waiting.lerp(end,smoothstep(0.,approach,t-through))
	if door.style=="lift":
		door.lift_car.position.y=-.62*(1.-smoothstep(.014,.62,clock))
		position.y=door.lift_car.position.y*.65
	if passenger:
		var release=clampf((t+.132)/through,.0,1.)
		var aisle=pocket.lerp(waiting,smoothstep(.0,1.,release))
		aisle.x-=.26+.91*smoothstep(.46,1.,release)
		if release>=1.:
			aisle=aisle.lerp(Vector3(14.89,0.,2.16),smoothstep(through-.132,through+approach+.147,t))
		passenger.move_to(aisle,dt,smoothstep(-.17,.03,t))
	step_to(g,position,dt,false,smoothstep(-.055,.067,t))
	if clock>=arrival_length:
		g.fade=0.
		g.city.hero.position=end
		g.city.speed=Vector2.ZERO
		g.city.moving=false
		g.city.hero.light(Color.WHITE,0.)
		g.city.hero.fade(1.)
		g.city.hero.update_ground(g.city.sim)
		g.city.look="side" if g.city.track else "front"
		g.v.face=1
		g.city.pose(g.city.look)
		g.v.pos=Vector2(end.x,end.z)
		g.city.find_focus()
		g.change("play")
		if not g.travel_cue.is_empty():g.speak(g.travel_cue)
