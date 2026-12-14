extends Node3D

const Places=preload("res://afterrain/core/district.gd")
const SetPiece=preload("res://afterrain/world/set.gd")
const Figure=preload("res://afterrain/world/figure.gd")
const Clash=preload("res://afterrain/world/clash.gd")
const CONVERSATION={"soup":"yu","scrap":"zhou","porch":"zhou","team":"team","shop":"officer","finish":"yu","workman":"man","ema":"ema","haruka":"haruka","leo":"leo","luna":"luna"}
const LANE=3.30
const TRAVEL=2.12
const RUN=5.16
const Gait=preload("res://afterrain/world/gait.gd")
const Duelist=preload("res://afterrain/world/duelist.gd")
var gait
var fencer
var rungs
var art
var g
var data: Dictionary
var room := ""
var decor
var hero
var shiro
var companion
var battle
var speed := Vector2.ZERO
var look := "front"
var highlighted := ""
var pulse_time := 0.0
var rumble := 0.
var kick:=Vector2.ZERO
var kick_velocity:=Vector2.ZERO
var sim := 0.0
var aim := Vector3.ZERO
var track := false
var moving := false
var aim_x := 0.0
var stage_width := 0.0
var zoom := 0.0
var cinematic := 0.0
var combat_pad := 0.0
var aisle_follow:=0.
@onready var cam: Camera3D=$Camera

func load_room(owner_game) -> void:
	g=owner_game
	data=g.v
	art=g.art
	room=data.room
	stage_width=Places.PLACES[room][2]
	moving=false
	for obj in [hero,shiro,decor,battle]:
		if is_instance_valid(obj):
			remove_child(obj)
			obj.free()
	battle=null
	speed=Vector2.ZERO
	look="front" if room=="home" else "side"
	rumble=0
	kick=Vector2.ZERO
	kick_velocity=Vector2.ZERO
	aim_x=0
	sim=0
	pulse_time=0
	highlighted=""
	zoom=0
	cinematic=0
	combat_pad=0
	aisle_follow=0.
	decor=SetPiece.new()
	decor.name="District"
	add_child(decor)
	decor.assemble(self,room,data.flags)
	hero=Figure.new(art,decor.is_wet,.69,4)
	hero.name="Ritsu"
	add_child(hero)
	hero.position=Vector3(data.pos.x,0.,data.pos.y)
	gait=Gait.new()
	gait.setup(self)
	fencer=Duelist.new()
	fencer.mount(self)
	rungs=null
	if room=="shaft":
		rungs=preload("res://afterrain/world/ladder.gd").new()
		rungs.mount(self)
	shiro=Figure.new(art,false,0.,5)
	shiro.name="Shiro"
	add_child(shiro)
	shiro.show_frame("shiro",.47)
	companion=preload("res://afterrain/world/companion.gd").new()
	companion.mount(self)
	shiro.position=hero.position+Vector3(-.74*data.face,1.56,-.22)
	pose(look)
	track=not data.fight.is_empty() or room in ["market","shaft"] or (room=="core" and not data.flags.has("mantis"))
	if track: begin()
	find_focus()
	update_camera(0.,true)
	g.fx.reset_world()

func dressed() -> bool:
	return data.flags.has("kit") and room not in ["home","return"]

func pose(id: String) -> void:
	if gait and gait.in_motion: gait.reset_stride()
	gait.stand(.0,id,data.face,false)

func begin() -> void:
	track=true
	if is_instance_valid(battle):
		remove_child(battle)
		battle.queue_free()
	battle=Clash.new()
	battle.name="Encounter"
	add_child(battle)
	hero.position.z=LANE
	battle.setup(self)
	highlighted=""
	decor.apply_state(data.flags)

func release() -> void:
	if is_instance_valid(battle):
		if room=="shaft" and battle.floor_at(hero.position.x,INF)<0.:
			hero.position.x=battle.safe_x
		battle.queue_free()
	battle=null
	track=false
	hero.position.y=0
	hero.light(Color.WHITE,0)
	hero.fade(1.)
	speed=Vector2.ZERO
	data.pos=Vector2(hero.position.x,hero.position.z)
	look="side"
	pose(look)
	decor.apply_state(data.flags)
	find_focus()

func point(id: String) -> Vector3:
	var p=Places.spot(room,id)
	if p.is_empty(): return Vector3.ZERO
	return Vector3(p[1],p[3],p[2])

func visible_spot(id: String) -> bool:
	var flags: Dictionary=data.flags
	match id:
		"porch": return flags.has("delivery")
		"ticket": return not flags.has("name")
		"archive": return not flags.has("cache")
		"machine": return not flags.has("mimic")
		"trace": return flags.has("mantis") and not flags.has("chip")
		"workman","out": return flags.has("mantis")
		"fuse": return not flags.has("tape")
		"gate": return flags.has("warden")
		"relay": return flags.has("ambush")
	return true

func label(id: String) -> String:
	if id=="hatch" and g.flag("warden"): return "直达实验室闸门"
	if id=="gate": return "启动闸门终端"
	if id=="dream" and g.flag("vr"): return "重访晚晴洗衣房"
	if id=="scrap" and g.flag("letter") and not g.flag("delivery"): return "把留言交给周伯"
	if id=="radio" and g.flag("letter"): return "检查已保存的留言"
	if id=="phone" and g.flag("line"): return "再听一次来电"
	if id=="leo" and g.flag("brief"): return "与雷欧交谈"
	if id=="shop" and g.flag("kit"): return "调整整备"
	if id=="pc" and not g.flag("call"): return "接听值班电话"
	if id=="window": return "听窗外的雨"
	if id=="machine" and g.flag("line"): return "检查失控的售货机"
	if id=="trace" and not g.flag("wake"): return "观察黑色芯片"
	if id=="soda" and g.flag("drink"): return "查看售货机"
	var p=Places.spot(room,id)
	return p[4] if p.size()>0 else ""

func find_focus() -> void:
	highlighted=""
	if room=="shaft" and not is_instance_valid(battle): return
	if data.fight not in ["","swarm"] or (track and room not in ["market","shaft"]): return
	var pos=Vector2(hero.position.x,hero.position.z)
	var best := INF
	for entry in Places.SPOTS[room]:
		var id:String=entry[0]
		if not visible_spot(id) or (data.fight=="swarm" and id!="fuse"): continue
		if room=="shaft" and (not battle.grounded or battle.climbing or (hero.position.y<1.1 and id=="fuse") or absf(battle.vertical)>.20): continue
		var dist=(pos-Vector2(entry[1],entry[2]))*Vector2(1.,.65)
		var d=dist.length()
		if d<=entry[5] and d<best:
			highlighted=id
			best=d

func tick(dt: float) -> void:
	if room.is_empty() or not visible: return
	var active:bool=g.mode=="play"
	var ambient:bool=g.mode in ["play","dialogue","tune","radio","gift","loadout","transit"]
	var world_dt=dt if ambient else 0.0
	if ambient:
		sim+=dt
		pulse_time=maxf(0,pulse_time-dt)
		rumble=maxf(0,rumble-dt*4.1)
		kick_velocity+=(-kick*736.-kick_velocity*39.)*dt
		kick+=kick_velocity*dt
	if room=="return" and sim>=1.34 and sim-dt<1.34 and ambient:
		g.snd("train",-4.)
	if active:
		if track and battle: battle.tick(dt)
		else: walk(dt)
		if not is_instance_valid(hero): return
		if room!="shaft" or (battle!=null and battle.grounded):
			data.pos=Vector2(hero.position.x,hero.position.z)
		find_focus()
	if not track and g.mode!="transit" and ambient:
		# Coming to a conversation at a run should settle both feet. A hand
		# interaction owns the pose until the phone, latch or parcel is released.
		if not active:
			speed=Vector2.ZERO
			moving=false
			if gait.in_motion:gait.advance(Vector2.ZERO,world_dt,look,data.face,false)
		if not moving and not gait.in_motion and not decor.life.handles.was_touching:
			var talking=g.mode=="dialogue" and g.line<g.story.size()
			var partner:String=CONVERSATION.get(highlighted,"")
			if talking and decor.actors.has(partner):
				var to_partner:Vector3=decor.actors[partner].position-hero.position
				if absf(to_partner.x)>.32:
					data.face=1 if to_partner.x>0. else -1
					look="side"
				else:look="back" if to_partner.z<=.0 else "front"
			gait.stand(world_dt,look,data.face,talking and g.story[g.line][0]=="律")
		hero.update_ground(sim)
	if ambient:
		var offset=Vector3(-.87*data.face,1.55,-.19)
		if track: offset=Vector3(-.91*data.face,1.95,-.22)
		if g.mode=="tune": offset=Vector3(.52,1.91,.0)
		offset.y+=sin(sim*2.82)*.082
		var dest:Vector3=hero.position+offset
		dest.x=clampf(dest.x,.77,stage_width-.75)
		shiro.position=shiro.position.lerp(dest,1.-exp(-5.45*dt))
		companion.animate(world_dt,dest.x-shiro.position.x)
		if g.mode!="transit":shiro.fade(.71 if track else .99)
		if pulse_time>0:
			shiro.light(Color("7df7ec"),minf(.9,pulse_time*1.5))
		else: shiro.light(Color.WHITE,0.)
	if ambient or g.mode=="dead": update_camera(dt)
	if ambient: decor.update(world_dt,hero.position,cam)

func walk(dt: float) -> void:
	var input:Vector2=g.stick()
	var run:bool=g.down("dash")
	var top=RUN if run else TRAVEL
	var accel=54. if input.is_zero_approx() else 62. if input.dot(speed)<-.02 else 42.
	speed=speed.move_toward(input*top,dt*accel)
	var pos:Vector3=hero.position
	var start=Vector2(pos.x,pos.z)
	var move=speed*Vector2(1.,.85)*dt
	var target=walk_limit(start+move)
	# A ramp may redirect a step but must never accelerate a walk or sprint.
	# Keep enough space for imported saves placed inside a newly built prop.
	var budget=speed.length()*dt+.00001
	if target.distance_squared_to(start)>budget*budget and budget>.00001:
		var low=.0
		var high=1.
		var safe=walk_limit(start)
		if safe.distance_squared_to(start)<.00001:
			for j in 8:
				var mid=(low+high)*.5
				var candidate=walk_limit(start+move*mid)
				if candidate.distance_squared_to(start)>budget*budget:high=mid
				else:
					low=mid
					safe=candidate
			target=safe
	var diff=target-Vector2(pos.x,pos.z)
	moving=diff.length()>.0005
	hero.position=Vector3(target.x,0,target.y)
	if moving:
		if absf(diff.x)>absf(diff.y)*.78:
			look="side"
			data.face=1 if diff.x>0 else -1
		elif absf(diff.y)>.00001: look="back" if diff.y<0 else "front"
	if moving or gait.in_motion: gait.advance(diff,dt,look,data.face,run)

func ground_material()->String:
	match room:
		"street","return","roof":return "puddle"
		"home","market":return "deck"
		"shaft","core":return "grate"
		"platform":return "grate" if hero.position.z<1.14 else "stone"
		_:return "stone"

func footstep(foot:int,run:bool,landing:=false,gain:=0.,contact:=Vector3.ZERO)->void:
	var floor_id=ground_material()
	g.audio.contact(floor_id,run,foot,landing,gain)
	if floor_id=="puddle":
		g.fx.spawn("pool",hero.position+Vector3(contact.x,.018,contact.z),1,.81 if landing else (.51 if run else .35))

const Relief=preload("res://afterrain/world/relief.gd")

func walk_limit(target:Vector2)->Vector2:
	target.y=clampf(target.y,.74,4.58)
	if room=="street":
		target=avoid(target,Vector2(24,.15),.91)
		# The drained case stays on the curb even after its latch opens.
		target=avoid(target,Vector2(13.04,.6),.67 if not g.flag("cache") else .54)
	if room=="platform":
		target=avoid(target,Vector2(10.9,.85),.59)
		if not g.flag("mimic"):target=avoid(target,Vector2(16.35,1.48),.82)
	for person in ["yu","leo","haruka","luna","officer","ema","zhou","man","team"]:
		if not decor.actors.has(person):continue
		if person=="man" and decor.passenger and not decor.passenger.dismissed and g.flag("wake"):continue
		var p=decor.actors[person]
		if p.visible:target=avoid(target,Vector2(p.position.x,p.position.z),.51)
	target=decor.life.walkable(target)
	# Keep the silhouette clear of the cropped sides of the perspective floor.
	var margin=maxf(1.48,.415*target.y+.89)
	target.x=clampf(target.x,margin,stage_width-margin)
	return target

func avoid(a:Vector2,c:Vector2,radius:float)->Vector2:
	var dx=absf(a.x-c.x)
	if dx>c.y+radius*1.415-.74:return a
	# At a rear counter the route behind the person is too narrow. Join its
	# outline to the fixtures. Free-standing characters can be passed either way.
	if c.y-radius<.89 or c.y-radius<decor.life.walkable(Vector2(c.x,.74)).y+.13:
		a.y=maxf(a.y,Relief.rounded_front(dx,c.y+radius,radius))
		return a
	var d=a-c
	if d.length_squared()>=radius*radius:return a
	if d.is_zero_approx():return c+Vector2.DOWN*radius
	return c+d.normalized()*radius

func update_camera(dt: float, snap:=false) -> void:
	var p:Vector3=hero.position
	var combat:bool=track
	var target_zoom=1.0 if combat else 0.
	var scene_zoom=.81 if g.mode=="transit" else (1.0 if g.mode=="dialogue" and not combat else 0.)
	var response=1.-exp(-5.1*dt) if not snap else 1.
	zoom=lerpf(zoom,target_zoom,response)
	cinematic=lerpf(cinematic,scene_zoom,response)
	var focus=0.0
	var padding=0.
	if g.mode=="transit":
		focus=0.
	elif combat:
		focus=data.face*.89
		var dx=99.
		if battle and not data.fight.is_empty():
			for foe in battle.foes:
				if foe.dead or (foe.transforming and foe.kind=="mantis"): continue
				var gap:float=foe.pos.x-p.x
				if absf(gap)<absf(dx): dx=gap
			if absf(dx)<13.0:
				var weight=.60 if data.fight=="mantis" else .46
				focus=clampf(dx*weight,-4.45,4.45)
				if data.fight=="mantis": padding=.94+smoothstep(4.8,8.5,absf(dx))*1.68
				elif data.fight in ["mimic","warden"]: padding=.22
	elif moving: focus=clampf(speed.x*.16,-.73,.73)
	combat_pad=lerpf(combat_pad,padding,response)
	aim_x=lerpf(aim_x,focus,1.-exp(-4.45*dt)) if not snap else focus
	var elevation=0.0
	if combat: elevation=clampf((p.y-.60)*.49,0,1.32)
	if room=="shaft": elevation=maxf(elevation,.44)
	if room=="core" and combat and battle and not battle.foes.is_empty():elevation=maxf(elevation,.29+maxf(0.,battle.foes[0].pos.y-.31)*.54)
	var y=lerpf(3.24,2.72,zoom)+elevation
	var z=16.0+.85*zoom-1.38*cinematic+combat_pad
	if g.mode=="transit":z-=cinematic*.81
	# A shallow dolly when crossing the aisle. The camera only responds
	# to player position and is fully still at rest. Framing during combat
	# and the two-stage door moves uses the authored cinematic camera.
	var touring=g.archive.prefs.motion and not combat and g.mode=="play"
	var follow=clampf((p.z-2.66)*.189,-.348,.351) if touring else .0
	aisle_follow=lerpf(aisle_follow,follow,1. if snap else 1.-exp(-4.38*dt))
	z+=aisle_follow
	y+=aisle_follow*.266
	var pitch=lerpf(-6.38,-4.18,zoom)-cinematic*1.04
	var fov=lerpf(26.50,26.70,zoom)-cinematic*.94
	if room=="home": fov-=.48
	var width=tan(deg_to_rad(fov*.5))*(z+.4)*1280./720.
	if room=="shaft": width-=1.14
	width=minf(width,stage_width*.5)
	var desired_x=clampf(p.x+aim_x,width,stage_width-width)
	if not combat and g.archive.prefs.motion:
		# Ease into the edges instead of freezing the camera over the first
		# and last six metres. Never reveal beyond the scenic perimeter.
		var a=p.x+aim_x-width
		var b=p.x+aim_x-stage_width+width
		var softness=3.04*(1.-.86*cinematic)
		desired_x=width+.5*(a+sqrt(a*a+softness)-b-sqrt(b*b+softness))
	var desired=Vector3(desired_x,y,z)
	if snap: aim=desired
	else:
		aim.x=lerpf(aim.x,desired.x,1.-exp(-7.1*dt))
		aim.y=lerpf(aim.y,desired.y,1.-exp(-5.7*dt))
		aim.z=z
		aim.x=clampf(aim.x,width,stage_width-width)
	# A sudden change of facing or a dash must never move the player under the bezel.
	var span=tan(deg_to_rad(fov*.5))*(z-p.z)*1280./720.
	var allowed=maxf(1.,span-(.79 if combat else .66))
	aim.x=clampf(clampf(aim.x,p.x-allowed,p.x+allowed),width,stage_width-width)
	var shake=Vector3.ZERO
	if g.archive.prefs.motion:
		shake=Vector3(sin(sim*137.),cos(sim*94.),0)*rumble*.054+Vector3(kick.x,kick.y,0.)
	cam.position=aim+shake
	cam.fov=fov
	cam.rotation.x=deg_to_rad(pitch)

func impact(direction:int,power:float)->void:
	rumble=maxf(rumble,power*.77)
	kick_velocity+=Vector2(direction*5.34,2.46)*power
	kick_velocity=kick_velocity.limit_length(8.)

func project(p: Vector3) -> Vector2:
	return cam.unproject_position(p)

func projected_scale(p: Vector3) -> float:
	return absf(project(p).y-project(p+Vector3.UP).y)
