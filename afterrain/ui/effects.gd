extends Node2D

const InkTrail=preload("res://afterrain/ui/ink_trail.gd")

const BOLD=preload("res://afterrain/font/NotoSansSC-900.ttf")
const TECH=preload("res://prologue/type/Rajdhani-SemiBold.ttf")
const CYAN=Color("83fff6")
const GOLD=Color("ffc27a")
const PINK=Color("ff4466")
const INDIGO=Color("9086ff")
const WHITE=Color("fff9e8")
var g
var events:Array=[]
var labels:Array=[]
var burst_timer:=0.0
var burst_name:=""
var damage_flash:=0.
var rain:PackedVector4Array=[]
var spark:PackedVector4Array=[]
var seed_rng=RandomNumberGenerator.new()

func _ready() -> void:
	seed_rng.seed=3719
	for i in 490:
		rain.append(Vector4(seed_rng.randf()*1352,seed_rng.randf()*779,seed_rng.randf(),seed_rng.randf()))
	for i in 86:
		spark.append(Vector4(seed_rng.randf()*1352,seed_rng.randf()*779,seed_rng.randf(),seed_rng.randf()))

func reset_world() -> void:
	events.clear()
	labels.clear()
	damage_flash=0.
	burst_timer=0.

func spawn(id: String,at: Vector3, face:=1, k:=1.) -> void:
	var length:float={"scan":.97,"pool":.63,"shatter":.53,"phase":.48,"comet":.73,"field":.78,"super":.78,"beam":.52,"guard":.43,"wound":.34,"muzzle":.15,"burst":.44,"rush":.31,"impact":.43,"nick":.245,"flake":.25,"split":.37,"splinters":.56,"quill":.27}.get(id,.29)
	events.append([id,at,face,k,length,0.,seed_rng.randf()*TAU])

func pop(text: String,pos: Vector3,color: Color,k: float) -> void:
	labels.append([text,pos,color,k,0.,seed_rng.randf_range(-37.,37.)])

func _process(dt: float) -> void:
	if g==null: return
	if g.mode in ["play","dead","dialogue","transit"]:
		for i in range(events.size()-1,-1,-1):
			events[i][5]+=dt
			if events[i][5]>=events[i][4]: events.remove_at(i)
		for i in range(labels.size()-1,-1,-1):
			labels[i][4]+=dt
			if labels[i][4]>.91: labels.remove_at(i)
		burst_timer=maxf(0,burst_timer-dt)
		damage_flash=maxf(0,damage_flash-dt)
	queue_redraw()

func _draw() -> void:
	if g==null or not g.city.visible or g.city.room.is_empty(): return
	var s=g.city
	var t:float=s.sim
	if s.room in ["street","platform"]:
		weather(t,s.room)
	if s.room in ["core","market","shaft","office","laundry","return"]: dust(t)
	for vent in s.decor.steam:
		vapor(s.project(vent),t+vent.x)
	if s.track and s.battle:
		arena(s.battle)
	for e in events: render_event(e,s)
	for label in labels: float_text(label,s)
	if g.v.ward:
		var p=s.project(s.hero.position+Vector3.UP*.89)
		draw_arc(p,91.,.21,1.21,21,Color(CYAN,.71),2.4,true)
		draw_arc(p,91.,3.36,4.35,21,Color(CYAN,.71),2.4,true)
	if damage_flash>0 and g.archive.prefs.motion:
		var a=damage_flash*.71
		for i in 8:
			draw_rect(Rect2(i*8,i*8,1280-i*16,720-i*16),Color(PINK,a*(1.-i/8.)),false,9.)

func weather(t:float,room:String) -> void:
	var count=300 if room=="street" else 190 if room=="platform" else 64
	var offset:float=g.city.cam.position.x*41.
	for j in count:
		var d=rain[j]
		var length=7.+d.z*19.
		var y=fposmod(d.y+t*(482.+d.z*670.),771.)-24.
		var x=fposmod(d.x-t*(42.+d.z*85.)-offset*(.7+d.w),1352.)-36
		if room=="platform" and y<92: continue
		var a=(.082+.17*d.w)*(.56 if room=="return" else 1.)
		draw_line(Vector2(x,y),Vector2(x-length*.104,y+length),Color(.72,.9,1.,a),1.15 if d.z>.82 else .72,true)
	for j in 64:
		var d=rain[j]
		var k=fposmod(d.y+t*(1.+d.w),1.)
		var p=Vector2(fposmod(d.x-offset*1.61,1320.)-20,505+d.z*210)
		if k<.63:
			draw_line(p-Vector2(k*11.,0),p+Vector2(k*11.,0),Color(.58,.85,.94,(.63-k)*.33),.97)
			if k<.18: draw_line(p,p+Vector2(2,-k*27),Color(.81,.95,1.,.55),1.)
	if room=="street":
		for i in 15:
			var a=spark[i]
			var k=fposmod(a.x+t*(.054+a.z*.021),1.)
			var x=fposmod(a.y*3.+sin(k*12.+a.y)*54.-k*230-offset*1.75,1420.)-76
			var y=k*642.+15.
			var c=Color("f2773e") if i%2 else Color("ffb150")
			var v=Vector2(3.3+a.w*4.,1.).rotated(k*17.+a.x)
			draw_line(Vector2(x,y)-v,Vector2(x,y)+v,Color(c,.45*sin(PI*k)),2.4,true)

func dust(t:float)->void:
	for i in 55:
		var q=spark[i]
		var x=fposmod(q.x-g.city.cam.position.x*61+13*sin(t*.67+q.y),1320.)-20.
		var y=fposmod(q.y-t*(6.+q.w*24.),741.)-10.
		var c=INDIGO if g.v.room=="core" else GOLD
		draw_rect(Rect2(x,y,1.+q.z*2.,1.+q.z*2.),Color(c,.18+.26*sin(q.x+t*1.22)))

func vapor(p:Vector2,t:float)->void:
	if p.x< -140 or p.x>1420: return
	for i in 8:
		var age=fposmod(t*.57+i*.127,1.)
		var at=p+Vector2(12.*sin(age*5.+i*.18)+age*15.,-age*92.)
		draw_circle(at,4+age*19.,Color(.86,.94,.96,.064*sin(PI*age)),true,-1,true)

func arena(b)->void:
	var s=g.city
	resonance(b)
	if s.fencer.visible:
		var tint=[Color("75ffea"),Color("a9adff"),Color("ffb269")][clampi(s.fencer.stroke,0,2)]
		sword_motion(s.fencer.trails,s,b.clock,tint,s.fencer.stroke)
	for e in b.foes:
		if e.dead or e.transforming or e.kind=="node": continue
		if not e.hand_path.is_empty():sword_motion([e.hand_path],s,b.clock,Color("f2c799"))
		var unit:float=s.projected_scale(e.pos)
		var p:Vector2=s.project(e.pos)
		if p.x< -180 or p.x>1460: continue
		var c=p+Vector2(0,-unit*e.size-20)
		if e.kind!="mantis" and (e.life<e.maximum or e.shield>0):
			var width=86. if e.kind=="guard" else 62.
			draw_rect(Rect2(c.x-width*.5-2,c.y-2,width+4,9),Color("071223db"))
			draw_rect(Rect2(c.x-width*.5,c.y,width*e.life/float(e.maximum),4),PINK if e.exposed<=0 else CYAN)
			if e.shield>0: draw_rect(Rect2(c.x-width*.5,c.y+6,width*e.shield/104.,3),GOLD)
	for ball in b.bolts:
		var p:Vector2=s.project(ball.p)
		if ball.kind=="pulse":
			var q=p-Vector2(ball.dir*48.,-ball.vy*1.7)
			draw_line(q,p,Color(GOLD,.29),7.,true)
			draw_line(q,p,WHITE,2.35,true)
			draw_circle(p,3.2,GOLD)
		elif ball.kind=="quill":
			var scale_v:float=s.projected_scale(ball.p)
			var velocity=Vector2(ball.vx,-ball.vy).normalized()
			var wing=velocity.orthogonal()
			glint(p,scale_v*.36,Color(.11,.99,.72,.43))
			for k in [-1,1]:
				var end=p-velocity*scale_v*.39+wing*scale_v*k*.158
				draw_needle(end,p+velocity*scale_v*.137,scale_v*.077,Color("8afbd5"))
				draw_line(p-velocity*scale_v*.14,end,Color(.82,1.,.97,.86),1.24,true)
			draw_line(p-velocity*scale_v*.39,p-velocity*scale_v*.91,Color(.1,.97,.73,.24),2.9,true)
		elif ball.kind=="wave":
			var scale_v:float=s.projected_scale(ball.p)
			var nose=p+Vector2(.168*ball.dir,.112)*scale_v
			glint(nose,scale_v*.49,Color(.99,.59,.13,.28))
			for i in 5:
				var y=absf(sin(i*1.85+b.clock*21.))
				var q=p-Vector2((.025+.12*i)*ball.dir,-.069)*scale_v
				draw_needle(q,q+Vector2(.08*ball.dir,-.16-.32*y)*scale_v,(.086-.009*i)*scale_v,Color(GOLD,.95-i*.13))
				draw_line(nose,q,Color(WHITE,.72),1.54,true)
		else:
			var u:float=s.projected_scale(ball.p)
			glint(p,u*.246,Color(1.,.55,.22,.32))
			draw_circle(p,u*.118,Color("452e42"))
			var k=fposmod(b.clock*8.,TAU)
			for i in 3:draw_arc(p,u*.096,k+TAU*i/3.,k+TAU*i/3.+1.66,12,Color("ffd486"),3.33,true)
			draw_circle(p,u*.048,WHITE)
	for enemy in b.foes:
		if enemy.kind=="mantis" and enemy.boss!=null:
			elytra(enemy,s)
			break

func glint(p:Vector2,r:float,c:Color)->void:
	InkTrail.glint(self,p,r,c)

func draw_needle(base:Vector2,tip:Vector2,width:float,ink:Color)->void:
	InkTrail.draw_needle(self,base,tip,width,ink)

func elytra(foe,s)->void:
	var rig=foe.boss.rig
	if not is_instance_valid(rig) or not foe.view.visible:return
	var u:float=s.projected_scale(foe.pos)
	var glow_color=Color("7fffdc") if not foe.h.phase else Color("c199ff")
	var t:float=foe.age
	var g0=s.project(rig.eye)
	glint(g0,.292*u,Color(glow_color,.29+.08*sin(t*3.47)))
	if rig.open>.18:
		for i in range(2,4):
			var w:Vector2=s.project(rig.wing_tips[i])
			var a=Vector2(s.project(rig.core))
			for j in range(3):
				var k=fposmod(t*1.327+j*.343,1.)
				var drop=w.lerp(a,k*.31)+Vector2(sin(k*6.+i*2.+j*4.)*.16,k*.57)*u
				draw_needle(drop,drop+Vector2(.056*foe.face,-.076)*u,3.47*rig.open,Color(glow_color,.73*(1.-k)))
	sword_motion(rig.trails,s,t,glow_color)

func sword_motion(paths:Array,s,t:float,trail_hue:Color,signature:=-1)->void:
	InkTrail.sword_motion(self,paths,s,t,trail_hue,signature,g.archive.prefs.motion)

func contact_fx(id:String,p:Vector2,dir:float,u:float,t:float,z:float)->void:
	var a=1.-t
	var heavy=id in ["split","splinters"]
	var steel=id=="flake"
	var tint=Color("70fbe2") if steel or id=="quill" else (Color("cdaeff") if id=="splinters" else Color("ffb85e"))
	var size=1.34 if heavy else 1.
	if t<.48:
		var k=1.-t/.48
		glint(p,u*(.46+.41*t)*size,Color(tint,k*.68))
		draw_circle(p,maxf(.11,u*.145*k),Color(WHITE,k))
		for j in 4:
			var v=Vector2.from_angle(z+.43+j*PI*.5)
			draw_needle(p-v*u*.076,p+v*u*k*(1.21 if j%2==0 else .47)*size,u*.096*k,Color(WHITE,.86*k))
	if id in ["nick","split","flake"] and t<.61:
		var n=Vector2(dir,-.43 if id=="nick" else .68).normalized()
		var tip=p+n*u*.96*size
		draw_needle(p-n*u*.83*size,tip,u*.041*a,Color("#ffefc7",a))
		draw_line(p-n*u*.314,tip,Color(WHITE,a*.68),1.3,true)
	for j in (21 if heavy else 13):
		var phi=z+j*2.399
		var offset=Vector2.from_angle(phi)
		if id!="splinters":offset.x=lerpf(offset.x,absf(offset.x)*dir,.65)
		var reach=(.19+.77*absf(sin(j*39.7+z)))*size
		var v=offset*u*reach
		var q=p+v*(1.-a*a)+Vector2(.0,t*t*u*.59)
		var w=Color(tint if j%4 else WHITE,a)
		draw_needle(q-v*(.17*a+.012),q+Vector2(.0,.056*t*u),maxf(.7,u*.034*a),w)
		if j%4==0:
			var axis=Vector2.from_angle(phi+6.*t)*u*.036*a
			draw_line(q-axis,q+axis,w,2.4*a+.41)

func float_text(q:Array,s) -> void:
	var t:float=q[4]/.91
	var p:Vector2=s.project(q[1])+Vector2(q[5]*(t+.18),-83.*(1.-pow(1.-t,3.))+12.*t*t)
	var color=Color(q[2],clampf((1.-t)*3.,0.,1.))
	var f:Font=TECH if q[0].is_valid_int() or q[0].begins_with("+") else BOLD
	var size=roundi((22.+9.*q[3]+sin(minf(1.,t*4.)*PI)*9.)*(1. if f==TECH else .72))
	p.x-=90.
	draw_string_outline(f,p,q[0],HORIZONTAL_ALIGNMENT_CENTER,180,size,6,Color(.02,.035,.06,color.a*.8))
	draw_string(f,p,q[0],HORIZONTAL_ALIGNMENT_CENTER,180,size,color)

func render_event(e:Array,s) -> void:
	var id:String=e[0]
	var p:Vector2=s.project(e[1])
	var dir:float=e[2]
	var u:float=s.projected_scale(e[1])*e[3]
	var t:float=e[5]/e[4]
	var a=1.-t
	var z:float=e[6]
	var c=CYAN
	if id in ["wound","hostile","burst"]: c=PINK
	if id in ["muzzle","hit","beam","dust"]: c=GOLD
	if id in ["comet","super"]: c=INDIGO
	if id in ["nick","split","splinters","flake","quill"]:
		contact_fx(id,p,dir,u,t,z)
		return
	if id in ["scan","field","guard","super","phase","burst","shatter"]:
		var r=u*(.53+sqrt(t)*(.71 if id=="guard" else 1.42 if id!="scan" else 6.73))
		if id=="scan": r=30+u*8.*t
		for j in 2:
			var k=r*(1.-.087*j)
			draw_arc(p,k,0,TAU,88,Color(c,a*(.57-j*.16)),(3.3-j)*a+.3,true)
		if id in ["super","field","guard"]:
			var ang=z+t*2.15
			for i in 6:
				var v=p+Vector2.from_angle(ang+i*PI/3.)*r
				var w=p+Vector2.from_angle(ang+(i+1)*PI/3.)*r
				draw_line(v,w,Color(c,a*.80),2.5,true)
				draw_circle(v,4.*a+1.,Color(WHITE,a))
		if id=="scan": return
	if id in ["pool","dust"]:
		for j in 2:
			var v:PackedVector2Array=[]
			for i in 29:
				var ang=i/28.*TAU
				v.append(p+Vector2(cos(ang),.21*sin(ang))*u*(.21+t*.56+j*.13))
			draw_polyline(v,Color(Color("baf7ff") if id=="pool" else GOLD,.48*a),1.5,true)
		if id=="pool": return
	if id in ["comet","beam","super"]:
		var glow=sin(PI*t)
		var top=p+Vector2(144*dir if id=="beam" else 0,-960)
		var foot=p+Vector2(0,u*.78)
		for j in [1.,.62,.32,.11]:
			draw_line(top,foot,Color(c if j>.22 else WHITE,glow*(1.-j*.81)),maxf(1.,u*glow*j*1.3),true)
		draw_arc(foot,u*glow*.78,0,TAU,32,Color(WHITE,a),5.,true)
	if id=="rush":
		for i in 11:
			var q=p+Vector2(dir*(i%4)*7,cos(i*2.1)*u*.43)
			draw_line(q,q-Vector2(dir*u*(.7+t*1.66)*abs(sin(i+z)),0),Color(CYAN,a*.6),1.6,true)
		return
	if id=="impact":
		for j in 2:
			var points:PackedVector2Array=[]
			for i in 45:
				var q=TAU*i/44.
				points.append(p+Vector2(cos(q),sin(q)*.14)*u*(.42+1.45*(1.-a*a)-j*.19))
			draw_polyline(points,Color(WHITE if j==0 else CYAN,.94*a),3.71*a+.5,true)
		for j in 18:
			var x=sin(j*3.048)*1.53
			var k=Vector2(x*u,-u*.95*absf(cos(j*32.1)))*sin(t*2.1)
			draw_line(p+Vector2(k.x,0),p+k,Color(CYAN,.64*a),1.6,true)
		c=CYAN
	if id=="hostile":
		draw_arc(p,u*(.62+.52*t),-1.18 if dir>0 else PI-1.18,1.18 if dir>0 else PI+1.18,30,Color(PINK,a),7.*a+.3,true)
	for j in (26 if id in ["shatter","super","hit"] else 12):
		var angle=z+j*2.4
		var length=u*(.33+.86*absf(cos(j*5.71+z)))
		var v=Vector2.from_angle(angle)
		if id in ["hit","muzzle","hostile"]: v=Vector2(absf(v.x)*dir,v.y*.63)
		if id=="dust": v.y=-absf(v.y)*.36
		var q=p+v*length*(1.-a*a)+Vector2(0,u*t*t*.45)
		draw_line(q-v*u*(.06+.15*a),q,Color(c if j%3 else WHITE,a),a*(3.6 if j%2 else 2.5)+.21,true)
	if t<.32:
		draw_circle(p,u*.21*(1.-t),Color(WHITE,a*.62))

func resonance(b)->void:
	var link=b.circuit
	if not b.phase or link.boss==null or link.boss.dead:return
	var cam=g.city
	var tint=Color("b587ff")
	var t:float=link.phase_time
	var heart:Vector2=cam.project(link.boss.boss.rig.core)
	if link.linked:
		glint(heart,67.+5.3*sin(t*4.3),Color(tint,.49))
		for e in b.foes:
			if e.kind!="node" or e.dead:continue
			var foot:Vector2=cam.project(e.pos)
			var u:float=cam.projected_scale(e.pos)
			var p=foot-Vector2(0.,u*(1.01+sin(t*3.+e.pos.x)*.061))
			# Braided power cables carry real travelling current into each lock.
			for sid in [-1.,1.]:
				var line=PackedVector2Array()
				for j in 41:
					var k=j/40.
					var v=heart.lerp(p,k)
					v.y+=sin(k*PI)*(51.+sid*8.*sin(k*18.-t*4.4)+sid*4.1)
					line.append(v)
				draw_polyline(line,Color("130e22b3"),4.2,true)
				draw_polyline(line,Color(tint,.59),1.39,true)
				for j in 4:
					var i=posmod(floori(40.-t*32.)+j*10,40)
					draw_line(line[i],line[i+1],Color(WHITE,.91),1.84,true)
			var f=e.life/float(e.maximum)
			glint(p,u*.727,Color(tint,.37+.21*sin(t*4.2)))
			glint(foot,u*.357,Color(tint,.33))
			for j in 3:
				var angle=j*TAU/3.+t*1.64
				var q=p+Vector2(cos(angle)*.454,sin(angle)*.146)*u
				var v=Vector2.from_angle(angle*1.71)*u*.063
				draw_needle(q-v,q+v,u*.055,Color("d8beff"))
			var top=p+Vector2.UP*u*.49
			var bottom=p+Vector2.DOWN*u*.43
			var a=p+Vector2(-.338*u,0.)
			var c=p+Vector2(.338*u,0.)
			var axis=p+Vector2(.08*u*sin(t*3.4),.084*u)
			var glass=Color("ffedd5") if e.flash>0. else Color("8859db")
			for tri in [[a,top,axis,glass.lightened(.38)],[axis,top,c,glass],[a,axis,bottom,glass.darkened(.32)],[axis,c,bottom,glass.lightened(.16)]]:
				draw_colored_polygon(PackedVector2Array([tri[0],tri[1],tri[2]]),tri[3])
			draw_polyline(PackedVector2Array([a,top,c,bottom,a]),Color("f5e8ff"),1.6,true)
			if f<.72:draw_polyline(PackedVector2Array([top,axis,axis+Vector2(-.114*u,.041*u),bottom]),Color("221439"),2.3,true)
			if f<.36:draw_line(axis,c,Color("221439"),2.8,true)
	for col in link.strikes:
		var pos=Vector3(col[0],0.,cam.LANE)
		var p:Vector2=cam.project(pos)
		var u:float=cam.projected_scale(pos)
		var top=Vector2(p.x,-21.)
		var remain:float=col[1]
		if remain>0.:
			var strength=1.-remain/float(col[2])
			# Crackling droplets and local ionisation, never a targeting stripe.
			glint(p+Vector2.UP*u*.066,u*(.36+.42*strength),Color(tint,.25+strength*.45))
			for i in 19:
				var k=fposmod(t*1.36+i*.713,1.)
				var x=sin(i*9.24+t*2.23)*(.21+.46*k)
				var a=p+Vector2(x,-k*k*(.23+strength*.97))*u
				var c=Color(tint if i%3 else WHITE,clampf((1.-k)*(.48+strength),.0,1.))
				draw_needle(a,a+Vector2(-x*.056,-.142*strength)*u,2.51,c)
		else:
			var energy=clampf(1.+remain/.33,0.,1.)
			glint(p,u*1.18*energy,Color(tint,.79*energy))
			for side in [-1.,0.,1.]:
				var chain=PackedVector2Array()
				for i in 24:
					var k=i/23.
					var q=top.lerp(p,k)
					q.x+=u*(.104*sin(i*37.18+t*70.+side*4.)+.325*side)*sin(k*PI)
					chain.append(q)
				draw_polyline(chain,Color(tint,.48*energy),maxf(.5,u*.32*energy),true)
				draw_polyline(chain,Color(WHITE,.94*energy),maxf(.6,u*.068*energy),true)
