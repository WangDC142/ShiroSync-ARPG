extends Node3D

const Watch=preload("res://afterrain/world/watch.gd")
const Circuit=preload("res://afterrain/world/resonance.gd")
const Hostile=preload("res://afterrain/world/hostile.gd")
const Figure=preload("res://afterrain/world/figure.gd")
const Map=preload("res://afterrain/world/set.gd")
const Book=preload("res://afterrain/core/district.gd")
const MOVE=5.64
# Keep the ground dodge long enough to clear a diving mantis even with
# the quicker new stop. An air dash has separate reach for platforming.
const GROUND_DASH=13.24
const AIR_DASH=11.93
const GRAVITY=35.2
const FALL=46.5
const JUMP=12.52
const JUMP_CUT=.82
const APEX_ZONE=1.84
const HANG=24.
const STEP_OFF=.112
const JUMP_BUFFER=.153
const PULSE_CANCEL=.126
const BLADE_RANGE=1.72
const COMBO=[.263,.304,.437]
const IMPACT=[5./60.,6./60.,8./60.]
const FOLLOW=[.176,.203,.334]
const DAMAGE=[16,20,31]
var s
var g
var hero
var data:Dictionary
var foes:Array=[]
var bolts:Array=[]
var ghosts:Array=[]
var fx_people:Array=[]
var time_stop:=0.
var phase:=false
var circuit
var rise_cd:=0.
var air_combo:=0
var slam_height:=0.
var clock:=0.
var action:="idle"
var elapsed:=0.
var span:=0.
var landed:=false
var grounded:=true
var vertical:=0.
var horizontal:=0.
var coyote:=STEP_OFF
var leap:=false
var cut:=false
var takeoff_time:=-1.
var safe_x:=0.
var combo:=-1
var combo_left:=0.
var chain:=0
var chain_time:=0.
var dash_cd:=0.
var gun_cd:=0.
var pending_pulse:=false
var landing_load:=.0
var invulnerable:=0.
var perfect:=false
var dash_path:Array[Vector3]=[]
var air:=true
var climbing:=false
var jump_buf:=0.
var blade_buf:=0.
var shot_buf:=0.
var dash_buf:=0.
var end_timer:=0.
var imprint:=0.
var step:=0.
var foe_number:=0
var walk_min:=2.25
var walk_max:=18.
var safe_span:=0.
var falling:=0.
var done:=false
var slow:=0.
var fallen_boss
var strike_record:Dictionary={}

func setup(stage) -> void:
	s=stage
	g=s.g
	circuit=Circuit.new(self)
	data=s.data
	hero=s.hero
	walk_max=s.stage_width-2.22
	if s.room=="shaft" and data.fight.is_empty(): walk_max=34.40
	safe_x=hero.position.x
	safe_span=maxf(0.,floor_at(safe_x,INF))
	hero.position.y=safe_span
	data.face=1
	s.pose("side")
	hero.update_ground(0.,hero.position.y)
	match data.fight:
		"drill": g.drill.fill(self)
		"mimic":
			walk_min=8.71
			walk_max=22.28
			spawn("mimic",16.35,Vector2(9.38,21.81))
		"ambush":
			walk_max=16.26
			for x in [7.32,11.39,15.43]: spawn("merc",x,Vector2(2.45,15.82))
		"swarm":
			walk_max=30.14
			for x in [13.83,16.42]: spawn("rat",x,Vector2(12.38,16.94))
			for x in [21.3,23.17]: spawn("rat",x,Vector2(19.61,24.13))
		"warden":
			walk_min=24.98
			spawn("guard",30.82,Vector2(25.69,33.50))
		"mantis": spawn("mantis",13.61,Vector2(3.68,17.32))

func spawn(kind: String,x: float,limit: Vector2) -> void:
	var body=Figure.new(s.art,s.decor.is_wet,2.08 if kind=="mantis" else 1.03,2)
	add_child(body)
	foes.append(Hostile.new(self,body,kind,x,limit,foe_number))
	foe_number+=1

func can_commit(unit) -> bool:
	var busy=0
	for e in foes:
		if e!=unit and e.state in ["strike","tell"] and not e.dead: busy+=1
	return busy<(2 if g.archive.prefs.difficulty==2 else 1)

func floor_at(x: float, below: float) -> float:
	if s.room!="shaft": return 0.
	var y=-9.
	for deck in Map.LEDGES:
		if x>=deck[0]-.035 and x<=deck[1]+.035 and deck[2]<=below+.035:
			y=maxf(y,deck[2])
	return y

func command(cmd: String) -> void:
	if end_timer>0 or done or falling>0: return
	match cmd:
		"jump": jump_buf=JUMP_BUFFER
		"dash": dash_buf=.16
		"attack": blade_buf=.17
		"pulse": shot_buf=.17
		"support": assist()
		"sync": duet()

func fx(id: String,p: Vector3,dir: int=1,scale_v:=1.) -> void:
	g.fx.spawn(id,p,dir,scale_v)

func popup(label: String,p: Vector3,c: Color,amt: float) -> void:
	g.fx.pop(label,p,c,amt)

func fill(amount: float) -> void:
	var old:float=data.sync
	data.sync=clampf(data.sync+amount,0.,100.)
	if data.sync>=100. and old<100.:
		g.snd("found")
		popup("合击就绪",hero.position+Vector3.UP*2.07,Color("84f6ef"),.81)

func register_hit() -> void:
	chain+=1
	chain_time=1.8
	data.best=maxi(data.best,chain)

func assist() -> void:
	if data.cool>.0:
		g.note("支援重新连线中　%.1f 秒"%data.cool,1.1)
		return
	var who=Book.SUPPORT[data.support]
	var target=null
	var distance=INF
	var inside:Array=[]
	for e in foes:
		if e.dead or e.transforming: continue
		var delta:float=e.pos.distance_to(hero.position)
		if delta<=[7.8,9.1,10.4][data.support] and absf(hero.position.y-e.pos.y)<4.:
			inside.append(e)
			if delta<distance:
				distance=delta
				target=e
	if inside.is_empty() and (data.support!=0 or data.hp>=100):
		g.note("靠近敌人后再呼叫支援",1.32)
		return
	data.cool=who[5]
	var id:String=who[3]
	if id=="haruka": inside=[target]
	if id=="ema": data.hp=mini(100,data.hp+18)
	ally(id)
	g.snd(["jam","cannon","luna"][data.support])
	g.fx.burst_name=who[0]+"    /    "+who[1]
	g.fx.burst_timer=1.01
	for e in inside:
		fx(["field","beam","comet"][data.support],e.pos+Vector3.UP*(e.size*.51),data.face,1.)
		e.receive([19,54,39][data.support],id,data.face)
	s.rumble=maxf(s.rumble,.61)
	fill(11.)

func ally(id: String) -> void:
	var fig=Figure.new(s.art,false,0.,3)
	add_child(fig)
	fig.position=hero.position+Vector3(-data.face*1.25,.17,-.14)
	fig.show_frame(id,1.81,data.face<0)
	fig.set_tint(Color(.87,1.,1.))
	var rig=Watch.new()
	var entry=s.art.cut(id)
	rig.fit(fig,entry.source,entry.atlas.region)
	rig.assist(.0)
	fx_people.append([fig,.71,rig])
	fx("field",fig.position+Vector3.UP,data.face,.87)

func duet() -> void:
	if data.sync<100:
		g.note("同步值 %d / 100　命中、反制或精准闪避均可积累"%floori(data.sync),1.55)
		return
	var targets:Array=[]
	for e in foes:
		if not e.dead and not e.transforming and e.pos.distance_to(hero.position)<=10.4: targets.append(e)
	if circuit.linked and targets.size()>1:
		targets.sort_custom(func(a,b):return absf(a.pos.x-hero.position.x)<absf(b.pos.x-hero.position.x))
		targets.resize(1)
	if targets.is_empty():
		g.note("合击范围内没有目标")
		return
	data.sync=0.
	time_stop=.115
	invulnerable=maxf(invulnerable,.79)
	fx("super",hero.position+Vector3.UP,1,1.)
	s.rumble=1.25
	g.snd("burst")
	g.fx.burst_name="全队连携    /    白昼回声"
	g.fx.burst_timer=1.46
	for id in ["ema","haruka","luna"]:
		ally(id)
		var pic=fx_people.back()[0]
		fx_people.back()[2].home.x=hero.position.x+[-1.15,1.13,2.41][["ema","haruka","luna"].find(id)]*data.face
		pic.position=fx_people.back()[2].home
	for e in targets:
		fx("comet",e.pos+Vector3.UP,1,1.6)
		e.receive(93 if e.kind!="merc" else 73,"duet",data.face)

func do_action(id: String,length: float) -> void:
	action=id
	span=length
	elapsed=0.
	landed=false

func jump_window()->bool:
	if action=="blade":return landed and elapsed>=IMPACT[combo]+.017
	if action=="dash":return grounded and elapsed>=.103
	if action=="land":return elapsed>=.062
	return action not in ["hurt","rise","dive"]

func drift(dt:float,down:float)->void:
	# One release per launch. A late release trims less height than a tap.
	# The rise attack has its own hang time, unaffected by the jump key.
	if leap and not cut and vertical>0. and not g.down("jump"):
		vertical*=JUMP_CUT
		cut=true
	var gravity=GRAVITY
	if vertical<0.:gravity=FALL*(1.32 if down>.6 and leap else 1.)
	if leap:
		if vertical>0. and cut:gravity=40.7
		gravity=lerpf(HANG if not cut else 31.,gravity,smoothstep(.1,APEX_ZONE,absf(vertical)))
	elif action=="rise":gravity=25.2
	elif action=="blade" and not grounded and vertical<=.0:gravity=23.
	vertical=maxf(-16.8,vertical-gravity*dt)

func act(dt: float, move: Vector2) -> void:
	var mx=move.x
	var px:float=hero.position.x
	var py:float=hero.position.y
	elapsed+=dt
	if elapsed>=span: action="idle"
	if grounded:
		coyote=STEP_OFF
		air=true
	else: coyote-=dt
	var ladder:bool=s.room=="shaft" and absf(px-Map.RAIL_X)<.76 and py<1.81
	if ladder and action=="idle" and ((move.y<-.35 and py<1.36) or (move.y>.50 and py>1.22)):
		if not climbing: g.snd("climb")
		climbing=true
	if climbing and absf(mx)>.62 and absf(move.y)<.22: climbing=false
	if climbing and jump_buf<=0 and dash_buf<=0:
		grounded=false
		vertical=0.
		leap=false
		horizontal=0.
		if s.gait.in_motion:s.gait.reset_stride()
		var going_up=move.y<=.0
		# Face the ladder on its near side before taking weight off the deck.
		# Remain in front of the lip until both feet have cleared it.
		var dz=move_toward(hero.position.z,4.688,dt*11.84)
		if dz>4.54:
			py=clampf(py-move.y*dt*2.31,0.,1.46)
		var climb_in=smoothstep(.0,.31,py)
		var climb_out=smoothstep(1.18,1.46,py)
		var approach=Map.RAIL_X+.34*climb_out
		if not going_up:approach-=.722*(1.-climb_in)
		if dz>4.41 or py>1.42:px=move_toward(px,approach,dt*6.6)
		if floori((py+.051)/.233)!=floori((hero.position.y+.051)/.233):g.snd("climb",-3.)
		if (py>=1.459 and move.y<0) or (py<=.002 and move.y>0):
			climbing=false
			grounded=true
			landing_load=.42
		hero.position=Vector3(px,py,dz)
		s.rungs.hold(py)
		hero.update_ground(clock,py)
		if climbing:hero.shadow.visible=false
		return
	if dash_buf>0 and dash_cd<=.0 and (grounded or air or climbing) and action!="hurt":
		if absf(mx)>.13: data.face=1 if mx>0 else -1
		climbing=false
		if not grounded: air=false
		leap=false
		do_action("dash",.205 if grounded else .198)
		dash_buf=0.
		blade_buf=0.
		invulnerable=maxf(invulnerable,.26)
		dash_cd=.58
		perfect=false
		dash_path.clear()
		imprint=0.
		g.snd("dash")
		fx("rush",hero.position+Vector3.UP*.63,data.face,1.)
	elif jump_buf>0. and (climbing or coyote>.0) and jump_window():
		jump_buf=0.
		vertical=JUMP
		leap=true
		cut=false
		takeoff_time=clock
		landing_load=.0
		grounded=false
		coyote=0.
		climbing=false
		action="idle"
		g.snd("jump")
		fx("dust",hero.position,data.face,.66)
	if not climbing and action!="hurt":
		var can_act=(action=="idle" and (not leap or clock-takeoff_time>.055 or blade_buf>0.)) or (action=="blade" and elapsed>=FOLLOW[combo]) or (action=="pulse" and elapsed>PULSE_CANCEL)
		if shot_buf>0 and gun_cd<=0 and (can_act or (action=="blade" and landed and elapsed>IMPACT[combo]+.012)):
			if absf(mx)>.15: data.face=1 if mx>0 else -1
			shot_buf=0.
			gun_cd=.289
			do_action("pulse",.225)
			pending_pulse=true
			g.snd("pistol")
			s.rumble=maxf(s.rumble,.21)
		elif (blade_buf>0 or g.down("attack")) and can_act:
			if absf(mx)>.12: data.face=1 if mx>0 else -1
			blade_buf=0.
			if grounded and move.y<-.48 and rise_cd<=0 and not ladder:
				rise_cd=1.14
				leap=false
				vertical=9.10
				coyote=0.
				grounded=false
				do_action("rise",.275)
				combo=0
				combo_left=.78
				g.snd("blade2")
			elif not grounded and move.y>.44 and py-floor_at(px,INF)>.30:
				leap=false
				slam_height=py
				do_action("dive",.95)
				combo_left=0.
				g.snd("dash")
			else:
				combo=(combo+1)%3 if combo_left>0 else 0
				combo_left=.70
				do_action("blade",COMBO[combo])
				g.snd(["blade","blade2","blade3"][combo])
	match action:
		"dash":
			dash_path.append(hero.position)
			if dash_path.size()>7:dash_path.pop_front()
			horizontal=data.face*(GROUND_DASH if grounded else AIR_DASH)
			vertical=0.
			imprint-=dt
		"hurt":
			horizontal=move_toward(horizontal,0,dt*9.6)
		"rise":
			horizontal=data.face*2.25
			if not landed and elapsed>=.049:
				landed=true
				lift()
		"dive":
			horizontal=move_toward(horizontal,mx*2.2,dt*22.)
			vertical=-13.5
		"land":
			horizontal=0.
		"blade":
			var beat=elapsed/IMPACT[combo]
			var burst=smoothstep(.08,.72,beat)*(1.-smoothstep(1.,1.77,beat))
			horizontal=data.face*([2.03,1.91,3.26][combo]*burst+.28)
			if not grounded:
				horizontal+=mx*1.85
				vertical=maxf(vertical,-4.3)
			# Shorten the lunge against large targets so a held combo stays in reach.
			for obstacle in foes:
				if obstacle.dead or obstacle.transforming or obstacle.kind=="rat": continue
				var forward:float=(obstacle.pos.x-px)*data.face
				if forward>.0 and forward<obstacle.radius+.44:
					horizontal=0.
					break
			if not landed and elapsed+.00001>=IMPACT[combo]:
				landed=true
				slash()
		"pulse":
			horizontal=mx*2.8
		_:
			if absf(mx)>.1: data.face=1 if mx>0 else -1
			var accel=87. if grounded else 63.
			if absf(mx)<.08:accel=93. if grounded else 43.
			elif horizontal*mx<-.08:accel=118. if grounded else 89.
			horizontal=move_toward(horizontal,mx*MOVE,dt*accel)
			if grounded and absf(horizontal)<=.21 and not s.gait.in_motion and data.fight.is_empty():
				s.pose("side")
	if action!="dash":drift(dt,move.y)
	var nx=clampf(px+horizontal*dt,walk_min,walk_max)
	var ny=py+vertical*dt
	var y=floor_at(nx,py+.075)
	if s.room=="shaft" and px>=24.45 and py<.40 and nx<24.48:
		nx=24.48
		y=floor_at(nx,py+.075)
	if ny<=y and vertical<=0:
		if action=="dive":
			plunge(Vector3(nx,y,s.LANE))
			do_action("land",.124)
		air_combo=0
		leap=false
		if not grounded and vertical< -3.35:
			landing_load=clampf(-vertical/13.7,.35,1.)
			fx("dust",Vector3(nx,y,s.LANE),data.face,.88)
			s.footstep(0,true,true,clampf((-vertical-7.)*.48,-3.,2.))
		ny=y
		vertical=0.
		grounded=true
		if s.room=="shaft":
			for d in Map.LEDGES:
				if y==d[2] and nx>d[0]+.78 and nx<d[1]-.78:
					safe_x=nx
					safe_span=y
		else: safe_x=nx
	else: grounded=false
	var lane:float=s.LANE
	if s.room=="shaft" and nx<6.96 and ny<1.415:
		lane+=1.387*smoothstep(4.42,5.38,nx)*(1.-smoothstep(6.29,6.94,nx))
	hero.position=Vector3(nx,ny,move_toward(hero.position.z,lane,dt*10.58))
	if action=="idle" and grounded:
		s.gait.advance(Vector2(nx-px,0.),dt,"side",data.face,true)
	if ny< -2.8:
		damage(10,0,true)
		hero.position=Vector3(safe_x,safe_span,s.LANE)
		vertical=0
		leap=false
		horizontal=0
		grounded=true
		climbing=false
		air=true
		falling=.14
		dash_cd=0
		action="idle"
		g.note("回到最近的落脚点　·　起跳后按冲刺可延长距离",2.1)
	hero.update_ground(clock,y)

func lift() -> void:
	var face:int=data.face
	for e in foes:
		if e.dead or e.transforming: continue
		var dx:float=(e.pos.x-hero.position.x)*face
		if dx<-.38 or dx>1.86+e.radius or absf(e.pos.y-hero.position.y)>1.52: continue
		e.receive(23,"blade",face)
		if not e.dead and e.kind in ["merc","rat"]:
			e.launch(7.92)
		register_contact(e,face,.93)
		fill(9.)
		time_stop=.043
		s.rumble=.57
	if time_stop>0.:g.snd("strike")

func plunge(impact:Vector3)->void:
	var strength=clampf((slam_height-impact.y)/2.,.41,1.)
	fx("impact",impact+Vector3.UP*.12,data.face,1.02+strength*.24)
	g.snd("slam")
	s.impact(data.face,.68+.23*strength)
	var power=roundi(24+strength*18)
	for e in foes:
		if e.dead or e.transforming: continue
		var dx:float=e.pos.x-impact.x
		if absf(dx)>1.76+e.radius or absf(e.pos.y-impact.y)>1.75: continue
		var facing=1 if dx>0 else -1
		e.receive(power,"blade",facing)
		if not e.dead and e.kind in ["merc","rat"]:
			e.launch(3.01)
			e.recoil=facing*3.86
		register_contact(e,facing,1.)
		fill(11.)
		time_stop=.064

func register_contact(e,face:int,force:float)->void:
	fx("hit",e.pos+Vector3(-face*e.radius*.44,e.size*.55,.11),face,force)

func slash() -> void:
	var face:int=data.face
	for e in foes:
		if e.dead or e.transforming: continue
		var gap:float=(e.pos.x-hero.position.x)*face
		var vertical_gap:float=e.pos.y-hero.position.y
		if gap< -e.radius-.12 or gap>BLADE_RANGE+e.radius or vertical_gap>1.65 or vertical_gap< -e.size-.21: continue
		var plate_hit:bool=e.shield>0
		var at_x:float=clampf(gap-.61*e.radius,.0,BLADE_RANGE)
		var at_y:float=clampf(hero.position.y+[1.23,1.08,.99][combo],e.pos.y+.25,e.pos.y+e.size*.8)
		var where=Vector3(hero.position.x+face*at_x,at_y,e.pos.z+.14)
		fx("flake" if plate_hit else ("split" if combo==2 else "nick"),where,face,1.18 if combo==2 else .94)
		e.receive(DAMAGE[combo],"blade",face)
		if not grounded and not e.dead and e.lifted>.05 and air_combo<2:
			air_combo+=1
			vertical=maxf(vertical,1.26)
			e.fly=maxf(e.fly,2.91)
			e.interrupt(.39)
		fill(12. if data.tuned else 8.)
		data.cool=maxf(0.,data.cool-(.54 if data.tuned else .31))
		if not plate_hit:g.snd("strike_heavy" if combo==2 else "strike",.54 if combo==1 else 0.)
		elif e.shield<=0:g.snd("strike_heavy",-3.)
		s.impact(face,[.36,.5,.93][combo]*(.84 if plate_hit else 1.))
		time_stop=maxf(time_stop,[.041,.051,.083][combo] if not plate_hit else .045)
		strike_record[combo]=strike_record.get(combo,0)+1

func projectile(p: Vector3,dir: int,kind: String) -> void:
	var dy=0.
	var speed=20.0 if kind=="pulse" else 6.32 if kind=="ring" else 7.0
	if kind=="pulse":
		var nearest=8.6
		for e in foes:
			if e.dead or e.transforming: continue
			var ahead:float=(e.pos.x-p.x)*dir
			if ahead>-.55 and ahead<nearest and absf(e.pos.y-hero.position.y)<1.22:
				nearest=ahead
				dy=clampf((e.pos.y+e.size*.56-p.y)/maxf(.5,ahead),-.72,.55)*speed
	bolts.append({"p":p,"kind":kind,"dir":dir,"vx":dir*speed,"vy":dy,"ttl":.49 if kind=="pulse" else 2.26})

func quill(pos:Vector3,velocity:Vector2)->void:
	bolts.append({"p":pos,"kind":"quill","dir":1 if velocity.x>0. else -1,"vx":velocity.x,"vy":velocity.y,"ttl":2.29})

func projectiles(dt: float) -> void:
	for i in range(bolts.size()-1,-1,-1):
		var b=bolts[i]
		var last:Vector3=b.p
		b.p+=Vector3(b.vx,b.vy,0)*dt
		b.ttl-=dt
		if b.kind=="pulse":
			var nearest=INF
			var hit=null
			for e in foes:
				if e.dead or e.transforming: continue
				var dx:float=(e.pos.x-last.x)*b.dir
				var reach:float=e.radius+.12
				var y:float=b.p.y-e.pos.y
				if dx>=-reach-.48 and dx<absf(b.p.x-last.x)+reach and dx<nearest and y>=-.13 and y<=e.size+.24:
					hit=e
					nearest=dx
			if hit:
				# Consume before resolving the hit. A fatal pulse starts the
				# collapse immediately, which also clears every remaining shot.
				bolts.remove_at(i)
				hit.receive(9,"pulse",b.dir)
				fx("hit",b.p,b.dir,.56)
				fill(2.7)
				g.snd("spark")
				if end_timer>0.:return
				continue
		else:
			if b.kind=="quill" and b.p.y<.065:
				fx("quill",b.p,b.dir,.65)
				b.ttl=.0
			if absf(hero.position.x-b.p.x)<(.365 if b.kind=="quill" else .46) and b.ttl>.0:
				var gap:float=hero.position.y-b.p.y
				if gap<.26 and gap> -1.68:
					damage(12 if b.kind=="quill" else 14,b.dir)
					b.ttl=0.
			if b.p.x<.0 or b.p.x>s.stage_width:b.ttl=0.
		if b.ttl<=0: bolts.remove_at(i)

func evaded(face:int)->void:
	if perfect or action!="dash" or invulnerable<=0.:return
	perfect=true
	g.snd("perfect")
	data.dodges+=1
	fill(22.)
	data.cool=maxf(0.,data.cool-1.63)
	slow=.36
	fx("phase",hero.position+Vector3.UP,face,1.)
	popup("精准闪避",hero.position+Vector3.UP*2.14,Color("95fff1"),.93)

func damage(value: int,face: int,force:=false) -> void:
	if done or end_timer>0 or data.hp<=0: return
	if invulnerable>0 and not force:
		evaded(face)
		return
	invulnerable=.73
	if data.ward:
		data.ward=false
		fx("guard",hero.position+Vector3.UP,face,1.)
		g.snd("armor")
		popup("屏障",hero.position+Vector3.UP*2.,Color("87fff2"),.75)
		return
	var amount=roundi(value*[.50,1.,1.40][g.archive.prefs.difficulty])
	if g.drill.on and g.drill.kind<2: amount=0
	data.hp=maxi(0,data.hp-amount)
	g.snd("hit")
	horizontal=face*3.36
	s.impact(face,.84)
	time_stop=maxf(time_stop,.042)
	chain=0
	fx("wound",hero.position+Vector3.UP,face,1.)
	g.fx.damage_flash=.32
	climbing=false
	leap=false
	do_action("hurt",.19)
	if data.hp<=0:
		if g.flag("rescue") and not g.flag("saved_once"):
			g.mark("saved_once")
			data.hp=36
			invulnerable=1.75
			fx("guard",hero.position+Vector3.UP,1,1.4)
			g.snd("found")
			popup("守夜  +36",hero.position+Vector3.UP*2.18,Color("a1fff0"),1.)
		else: g.lose()

func phase_change(e) -> void:
	phase=true
	circuit.enter(e)
	s.rumble=1.05
	g.snd("molting")
	fx("splinters",e.pos+Vector3.UP,1,1.4)
	if not g.drill.on:g.speak("phase")

func defeated(e) -> void:
	if e.kind=="node":
		circuit.sever(e)
		return
	data.kills+=1
	var amount:int={"mimic":12,"merc":6,"rat":4,"guard":15,"mantis":36}[e.kind]
	data.parts+=2 if e.kind in ["guard","mantis"] else 1
	g.gain(amount)
	popup("+%d"%amount,e.pos+Vector3.UP*1.26,Color("ffbf74"),.82)
	fx("shatter",e.pos+Vector3.UP*e.size*.55,e.face,1.34)
	g.snd("break")
	for other in foes:
		if not other.dead: return
	end_timer=1.683 if e.kind=="mantis" else .51
	time_stop=.092
	if e.kind=="mantis":
		fallen_boss=e
		e.boss.begin_break(e)

func after_image() -> void:
	var img=Figure.new(s.art,false,0.,1)
	add_child(img)
	img.position=hero.position+Vector3(0,0,-.07)
	# Freeze the current joint pose for this instant.
	var rig=s.fencer
	var shape=ArrayMesh.new()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=rig.coords
	arrays[Mesh.ARRAY_TEX_UV]=rig.coords_uv
	arrays[Mesh.ARRAY_COLOR]=rig.hues
	arrays[Mesh.ARRAY_INDEX]=rig.faces
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	img.body.mesh=shape
	img.mat=rig.rig_mat.duplicate()
	img.mat.render_priority=1
	img.body.material_override=img.mat
	img.light(Color("78edff"),.69)
	img.fade(.34)
	ghosts.append([img,.24])

func echoes(dt: float) -> void:
	for list in [ghosts,fx_people]:
		for i in range(list.size()-1,-1,-1):
			var a=list[i]
			a[1]-=dt
			if a[1]<=0.:
				a[0].queue_free()
				list.remove_at(i)
			else:
				if a.size()==3:
					a[2].assist(.71-a[1])
					a[0].fade(.94*smoothstep(.0,.34,a[1]))
				else:a[0].fade(clampf(a[1]*1.46,0.,.88))

func animate_action(dt:float)->void:
	var armed_stance=not data.fight.is_empty() and not s.gait.in_motion and absf(horizontal)<=.21
	if not climbing and (action!="idle" or not grounded or armed_stance):
		if s.gait.in_motion:s.gait.reset_stride()
		s.fencer.attack_pose(self,dt)
		if action=="dash" and imprint<=0.:
			if g.archive.prefs.motion:after_image()
			imprint=.036
		if pending_pulse:
			pending_pulse=false
			var muzzle:Vector3=s.fencer.muzzle
			projectile(muzzle,data.face,"pulse")
			fx("muzzle",muzzle,data.face,.85)
		return
	if s.fencer.facing!=0:s.fencer.release_pose()

# Finish the follow-through and land while the final enemy falls. The
# simulation accepts no more hits or inputs once this encounter is won.
func settle(dt:float)->void:
	clock+=dt
	elapsed+=dt
	if elapsed>=span:action="idle"
	horizontal=move_toward(horizontal,0.,dt*23.)
	if not grounded:
		var floor_y=floor_at(hero.position.x,hero.position.y+.065)
		vertical=maxf(-16.8,vertical-(FALL if vertical<.0 else GRAVITY)*dt)
		hero.position.y+=vertical*dt
		if hero.position.y<=floor_y and vertical<=0.:
			hero.position.y=floor_y
			grounded=true
			vertical=0.
			s.footstep(0,true,true,-3.)
			do_action("land",.15)
		hero.update_ground(clock,floor_y)
	elif action=="idle" and s.gait.in_motion:
		s.gait.advance(Vector2.ZERO,dt,"side",data.face,true,true)
	if grounded and action=="idle":horizontal=.0
	hero.fade(1.)
	hero.light(Color.WHITE,.0)
	animate_action(dt)

func tick(dt: float) -> void:
	if done: return
	echoes(dt)
	if time_stop>0:
		time_stop-=dt
		return
	for e in foes:
		if e.dead and e.view.visible and e.kind!="mantis":e.fallout(dt)
	if end_timer>0:
		settle(dt)
		if fallen_boss!=null:fallen_boss.boss.collapse(fallen_boss,dt)
		end_timer-=dt
		if end_timer<=0:
			done=true
			g.win_encounter()
		return
	clock+=dt
	slow=maxf(0,slow-dt)
	falling=maxf(0,falling-dt)
	combo_left-=dt
	chain_time-=dt
	if chain_time<=0: chain=0
	dash_cd-=dt
	rise_cd-=dt
	gun_cd-=dt
	landing_load=move_toward(landing_load,0.,dt*7.53)
	invulnerable-=dt
	if phase: circuit.tick(dt)
	if g.mode!="play": return
	if falling<=0: act(dt,g.stick())
	animate_action(dt)
	if g.mode!="play": return
	for e in foes:
		if end_timer>0 or g.mode!="play": break
		e.tick(dt*(.29 if slow>0 else 1.))
	if g.mode!="play": return
	if end_timer<=0: projectiles(dt)
	for key in ["jump_buf","shot_buf","blade_buf","dash_buf"]: set(key,maxf(0.,get(key)-dt))
	hero.light(Color("ff887e"),.45 if action=="hurt" else 0.)
	hero.fade(.51 if invulnerable>.28 and int(clock*16)%2==0 else 1.)
	if data.fight=="" and s.room=="shaft" and not g.flag("warden") and hero.position.x>=25.54:
		g.start_encounter("warden")
