extends "res://afterrain/world/workshop.gd"

# Objects with more than one moving part. Their state is visual only: inventory,
# progress, dialogue and checkpoint ownership stay in the campaign.
const CENTRE=Vector3(13.04,0.,.81)
const PHONE=Vector3(10.81,1.494,.929)
const DARK=Color("111523")
const BRASS=Color("996039")
const LIGHT=Color("9ff9e6")
const GESTURES={
	"archive":[.55,.69],"cat":[.55,1.3],"pc":[.45,1.29],"window":[.41,1.59],
	"soda":[.49,1.13],"ticket":[.45,.37],"fuse":[.53,.62],"trace":[.44,.47],
	"washer":[.44,.84],"scarf":[.54,.79],"radio":[.48,1.49],"phone":[.141,1.51],
	"relay":[.45,1.2],"board":[.403,1.49],"workman":[.45,1.21],"gate":[.45,1.23]}
var current:=""
var age:=0.
var direction:=1
var was_touching:=false
var lid
var catches:Array=[]
var inner
var reward
var clasp_time:=-1.
var raised:=0.
var dial
var cord
var ring:=.0
var handset
var original:=Vector3.ZERO
var token
var taking:=-1.
var bobbin
var display
var final_socket:=Vector3.ZERO
var hand:=Vector3.ZERO

func build(dist)->void:
	start(dist)
	match scene:
		"street":chest()
		"platform":telephone()
		"shaft":tape_deck()
		"market":switchboard()
	bake()

func stamp(id:String,box:Rect2,at:Vector3,scale_v:float,rank:int,parent:Node3D)->MeshInstance3D:
	return mount(id,box,at,box.size.y*scale_v,0,Color.WHITE,rank,parent)

func chest()->void:
	var container=group("SupplyCase",CENTRE)
	var unit=.84/421.
	# The lower half stays bolted to the pavement after looting.
	var base=stamp("hardware",Rect2(20,284,607,269),Vector3(0.,-.014,.0),unit,1,container)
	base.name="Case"
	block(Vector3(.0,.249,-.191),Vector3(1.068,.487,.37),Color("273139"))
	block(Vector3(.0,.505,-.161),Vector3(1.067,.046,.339),Color("101b23"))
	block(Vector3(.0,.52,-.088),Vector3(.79,.037,.041),Color("72e4dc"))
	for k in [-1.,1.]:
		block(Vector3(.526*k,.519,-.171),Vector3(.063,.051,.362),BRASS)
		block(Vector3(.421*k,.505,-.346),Vector3(.162,.115,.078),Color("675044"))
	bake(container)
	shade(CENTRE.x,.009,CENTRE.z-.07,1.71,.94)
	lid=group("Lid",Vector3(0.,.521,-.341),container)
	stamp("hardware",Rect2(20,132,607,155),Vector3(0.,-.003,.346),unit,1,lid)
	block(Vector3(0.,.056,.167),Vector3(1.079,.101,.333),Color("29313c"))
	block(Vector3(0.,-.001,.152),Vector3(.95,.013,.26),Color("293e46"))
	block(Vector3(.0,-.01,.224),Vector3(.71,.01,.012),LIGHT)
	for j in 7:
		block(Vector3((j-3)*.117,-.014,.125),Vector3(.059,.013,.094),Color("192133"))
	bake(lid)
	for f in [-1.,1.]:
		var pin=group("Catch",Vector3(.322*f,.58,.038),container)
		block(Vector3(.0,-.056,.0),Vector3(.077,.122,.045),Color("ff941f"))
		block(Vector3(.0,-.057,.027),Vector3(.026,.028,.017),BRASS)
		block(Vector3(.0,-.132,.0),Vector3(.09,.031,.062),Color("c05a1c"))
		bake(pin)
		catches.append(pin)
	inner=glow(CENTRE+Vector3(0.,.587,.045),1.37,.71,Color(.26,1.,.78,.89),3)
	reward=plate("item_ward",CENTRE,Vector2(.363,.363),Rect2(0,0,1,1),0,Color.WHITE,6)
	reward.hide()
	if g.flag("cache"):clasp_time=3.
	update_case(.0)

func update_case(dt:float)->void:
	var was=clasp_time
	if clasp_time>=.0:clasp_time+=dt
	for i in 2:
		var t=clasp_time-.045*i
		catches[i].rotation.x=-1.96*smoothstep(.038,.218,t)
	var open=smoothstep(.181,.61,clasp_time)
	raised=open
	lid.rotation.x=-open*1.408-.067*sin(17.6*(clasp_time-.61))*open*(1.-smoothstep(.61,.89,clasp_time))
	var show=clampf((clasp_time-.33)/.79,0.,1.)
	if was<.19 and clasp_time>=.19:g.snd("lock",-.72)
	if was<.602 and clasp_time>=.602:g.snd("catch",-2.)
	inner.material_override.set_shader_parameter("appear",open*(.13+.87*(1.-show)))
	reward.visible=show>.0 and show<1.
	if reward.visible:
		var p=CENTRE+Vector3(.0,.504+.91*sin(PI*show*.67),.07)
		var end=s.hero.position+Vector3(.19*direction,1.11,.083)
		reward.position=p.lerp(end,smoothstep(.53,1.,show))
		reward.rotation.y=.41*sin(PI*show*2.)
		reward.scale=Vector3.ONE*(.19+.81*sin(PI*show))
		reward.material_override.set_shader_parameter("appear",smoothstep(.0,.14,show)*(1.-smoothstep(.71,1.,show)))

func telephone()->void:
	# A recessed cradle replaces the painted telephone grip and fixed cord.
	block(PHONE+Vector3(0.,-.094,-.038),Vector3(.179,.65,.052),Color("422422"))
	block(PHONE+Vector3(0.,-.097,-.005),Vector3(.157,.63,.023),Color("281e22"))
	block(PHONE+Vector3(.0,-.06,.016),Vector3(.079,.42,.047),Color("17191f"))
	for r in [-1.,1.]:
		block(PHONE+Vector3(.0,.13*r,.022),Vector3(.116,.021,.071),Color("785447"))
		block(PHONE+Vector3(.0,.13*r,.063),Vector3(.113,.009,.014),Color("e8ae66"))
	bake()
	handset=group("Receiver",PHONE+Vector3.BACK*.075)
	var handle=plate("hotline",Vector3.ZERO,Vector2(.141,.406),Rect2(0,0,1,1),0,Color.WHITE,8,handset)
	# Trace only the removable piece on the original payphone sheet.
	var hull=PackedVector2Array([Vector2(226,655),Vector2(238,628),Vector2(264,609),Vector2(295,611),Vector2(323,631),Vector2(335,658),Vector2(330,706),Vector2(312,725),Vector2(309,837),Vector2(332,858),Vector2(334,900),Vector2(319,924),Vector2(292,940),Vector2(256,939),Vector2(236,925),Vector2(224,894),Vector2(230,850),Vector2(247,837),Vector2(248,719),Vector2(228,706)])
	var pixels:Vector2=art.tex("hotline").get_size()
	var ta=[]
	ta.resize(Mesh.ARRAY_MAX)
	var v=PackedVector3Array()
	var uv=PackedVector2Array()
	for p in hull:
		v.append(Vector3(p.x-278.,774.-p.y,.0)*.00119)
		uv.append(p/pixels)
	ta[Mesh.ARRAY_VERTEX]=v
	ta[Mesh.ARRAY_TEX_UV]=uv
	ta[Mesh.ARRAY_INDEX]=Geometry2D.triangulate_polygon(hull)
	handle.mesh=ArrayMesh.new()
	handle.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ta)
	cord=MultiMeshInstance3D.new()
	add_child(cord)
	cord.name="CoiledCable"
	var strand=MultiMesh.new()
	strand.transform_format=MultiMesh.TRANSFORM_3D
	var bead=CylinderMesh.new()
	bead.height=1.
	bead.top_radius=.012
	bead.bottom_radius=.011
	bead.radial_segments=6
	bead.rings=0
	strand.mesh=bead
	strand.instance_count=32
	cord.multimesh=strand
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("15101d")
	cord.material_override=mat
	display=glow(PHONE+Vector3(.176,.124,.056),.184,.122,Color(.32,.99,.92,.84),3)
	update_phone(.0)

func update_phone(dt:float)->void:
	var active=current=="phone" and (g.mode=="tune" or (g.mode=="dialogue" and g.sequence=="phone")) and age>=.121
	var was=ring
	ring=move_toward(ring,1. if active else .0,dt*2.87)
	var t=smoothstep(.0,1.,ring)
	if was>.0 and ring<=.0:g.snd("catch",-4.)
	var origin=PHONE+Vector3.BACK*.075
	if active:final_socket=hand+Vector3(-.045*direction,.056,.051)
	handset.position=origin.lerp(final_socket,smoothstep(.0,.69,ring))+Vector3(.0,.11,.14)*sin(t*PI)
	handset.rotation.z=direction*(.23*t+.17*sin(PI*t))
	handset.scale=Vector3.ONE*(1.-.13*t)
	display.material_override.set_shader_parameter("appear",.16+.24*cos(time*11.)+.58*t)
	var a=PHONE+Vector3(-.055,-.208,.033)
	var b=handset.position-handset.basis.y*.198
	var last=a
	for i in 32:
		var q=(i+1.)/32.
		var p=a.lerp(b,q)
		p.y-=(.155+.33*t)*4.*q*(1.-q)
		p.x+=.008*cos(q*PI*30.)+.046*t*sin(time*4.1-q*4.)*sin(q*PI)
		p.z+=.028*sin(q*PI)
		var delta=p-last
		var y=delta.normalized()
		var x=Vector3.BACK.cross(y).normalized()
		if x.length_squared()<.05:x=Vector3.RIGHT
		var basis=Basis(x,delta*1.12,x.cross(y))
		cord.multimesh.set_instance_transform(i,Transform3D(basis,(p+last)*.5))
		last=p

func tape_deck()->void:
	if g.flag("tape"):return
	var p=Vector3(15.03,1.973,2.76)
	bobbin=group("Cartridge",p)
	stamp("hardware",Rect2(277,955,107,65),Vector3(.0,-.058,.0),.00194,3,bobbin)
	block(p+Vector3(.0,.0,-.018),Vector3(.252,.136,.021),Color("191620"))
	block(p+Vector3(.0,.071,.0),Vector3(.27,.017,.018),Color("a9714a"))
	display=glow(p+Vector3(0.,.06,.051),.51,.34,Color(1.,.52,.17,.68),3)

func switchboard()->void:
	var pos=Vector3(20.06,1.19,1.15)
	dial=group("Breaker",pos)
	block(Vector3(0.,.087,.0),Vector3(.045,.227,.074),Color("756578"))
	block(Vector3(0.,.214,.022),Vector3(.22,.078,.095),Color("d68847"))
	block(Vector3(.0,.229,.069),Vector3(.17,.021,.014),Color("ffc988"))
	bake(dial)
	display=glow(pos+Vector3(.0,-.11,.054),.74,.51,Color(.21,1.,.87,.79),4)
	dial.rotation.z=-.74
	display.material_override.set_shader_parameter("appear",.0)


func engage(id:String)->void:
	if not GESTURES.has(id):return
	if id=="trace" and not g.flag("wake"):return
	if id=="archive":
		if not g.flag("notice") or g.flag("cache"):return
		if g.v.stock[1]>=3:reward.material_override.set_shader_parameter("atlas",art.tex("item_credits"))
		clasp_time=.0
		g.snd("shunt",-2.6)
	if id=="soda" and (g.flag("drink") or g.v.stock[2]>=3):return
	current=id
	age=.0
	var target=s.point(id)
	direction=1 if target.x>=s.hero.position.x else -1
	if id=="relay":direction=1 if s.hero.position.x<20.06 else -1
	if id=="ticket" or id=="trace" or id=="fuse":
		token=d.actors.get("pass" if id=="ticket" else "chip") if id!="fuse" else bobbin
		if token:
			original=token.position
			taking=.0

func touch(dt:float)->void:
	if current.is_empty() and not was_touching:return
	age+=dt
	var locked=g.mode in ["tune","dialogue","radio"]
	if g.mode=="dialogue" and current!=g.sequence and current in ["phone","cat","washer","pc","radio"]:locked=false
	if g.mode=="transit":current=""
	var moving=g.mode=="play" and s.moving
	var engage_for=.69 if current in ["archive","soda","ticket","fuse","trace"] else .48
	var amount=smoothstep(.0,.26,age)*(1.-smoothstep(engage_for,engage_for+.38,age))
	if current=="phone" and locked:amount=smoothstep(.0,.33,age)
	if current in ["pc","radio","washer","cat"] and locked:
		amount=smoothstep(.0,.32,age)*(.86+.12*sin(age*4.4))
	if moving or g.mode=="transit" or (s.track and g.mode=="play"):
		amount=.0
	if amount>.001:
		var target=GESTURES[current]
		var h:float=target[1]
		var depth:float=target[0]
		if current=="phone":
			depth=lerpf(.55,.092,smoothstep(.11,.412,age))
			h=lerpf(1.43,1.48,smoothstep(.11,.412,age))
		if current=="cat":h+=.039*sin(10.*age)
		if current=="relay":h+=.19*cos(PI*smoothstep(.18,.61,age))
		if current in ["ticket","trace","fuse","archive"]:h=lerpf(h,1.04,smoothstep(.39,.79,age))
		s.gait.gesture(direction,Vector2(depth,h),amount)
		hand=s.gait.palm
		was_touching=true
		s.hero.update_ground(s.sim,s.hero.position.y)
	elif was_touching:
		was_touching=false
		if g.mode!="transit" and not moving and not s.track:
			s.data.face=direction
			s.look="side"
			s.pose("side")

func lift_item(dt:float)->void:
	if taking<.0 or not is_instance_valid(token):return
	taking+=dt
	var n=smoothstep(.038,.684,taking)
	var target=s.hero.position+Vector3(.259*direction,1.039,.108)
	if was_touching:target=hand+Vector3(0.,.044,.084)
	token.position=original.lerp(target,n)+Vector3(0.,.321*sin(n*PI),.0)
	token.rotation.z=direction*(.31*sin(n*PI)-.17*n)
	token.visible=taking<.86
	token.scale=Vector3.ONE*(1.-.96*smoothstep(.61,.86,taking))
	if token.has_method("update_ground"):token.update_ground(time)
	if taking>.86:
		taking=-1.
		token.hide()

func advance(dt:float)->void:
	super.advance(dt)
	touch(dt)
	match scene:
		"street":update_case(dt)
		"platform":update_phone(dt)
		"market":
			if current=="relay":
				var k=smoothstep(.137,.526,age)
				dial.rotation.z=-.74+2.75*k
				display.material_override.set_shader_parameter("appear",k*(.7+.26*sin(time*6.)))
		"shaft":
			if display:
				display.material_override.set_shader_parameter("appear",(.52+.31*cos(time*7.3))*(1.-smoothstep(.16,.48,age) if current=="fuse" else 1.))
	lift_item(dt)
