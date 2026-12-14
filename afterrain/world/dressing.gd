extends "res://afterrain/world/workshop.gd"
# Local motion cues. Movable fittings, active machines and the near plane.
const PROPS={
	"table":["stoop",Rect2(14,15,851,425)],
	"guardrail":["stoop",Rect2(888,79,883,329)],
	"seats":["stoop",Rect2(38,464,811,406)],
	"console":["stoop",Rect2(888,455,875,410)],
	"fern":["fixtures",Rect2(32,515,463,490)],
	"crate":["fixtures",Rect2(566,511,401,498)],
	"drum":["fixtures",Rect2(1053,517,421,488)],
	"lantern":["fixtures",Rect2(100,1,324,492)],
	"condenser":["fixtures",Rect2(530,80,465,365)],
	"cloth":["fixtures",Rect2(1107,30,351,460)]
}
const TERMINAL=Color("82ffeb")
const ORANGE=Color("ff9654")
const IRIS=Color("d986fc")
const NIGHT=Color("101523")
var screens:Array=[]
var pivots:Array=[]
var lamps:Array=[]
const MAP_LIGHT=preload("res://afterrain/world/diorama.gdshader")
var table_model:MultiMeshInstance3D
var roots:Array=[]
var foreground:Array=[]
var verticals:Array=[]
var items:Array=[]
var lod:Dictionary={}
var cue:=""
var local_clock:=10.
var ledges:Array=[]
var room_light:Array=[]
var field_timer:=0.
var band:=0
var cat
var cat_pose:=-1
var food
var kiosk
var bill:MeshInstance3D
var audio_wait:Dictionary={}
var drops:Array=[]
var ventilators:Array=[]
var gate_works:Array=[]
var lights:Dictionary={}
var echo:Node3D
var fizz:=0.
var downpour:Array=[]
var cascade:=0.
var reel
var reveal_kit:Node3D

func build(dist)->void:
	start(dist)
	match scene:
		"home":apartment()
		"street","return":arcade()
		"office":dispatch()
		"laundry":sunset()
		"platform":station()
		"roof":roof()
		"market":market()
		"shaft":spillway()
		"core":laboratory()
	bake()

func prop(id:String,x:float,y:float,z:float,h:float,tint:=Color.WHITE,mode:=0,parent:Node3D=null,rank:=0)->MeshInstance3D:
	var def=PROPS[id]
	var obj=mount(def[0],def[1],Vector3(x,y,z),h,mode,tint,rank,parent)
	obj.name=id.capitalize()
	return obj

func near_art(id:String,x:float,z:float,h:float,tint:Color,y:=.01,wind:=false)->MeshInstance3D:
	var obj=prop(id,x,y,z,h,tint,15 if wind else 0,null,9)
	var radius:float=obj.mesh.size.x*.5
	shade(x,y+.008,z,maxf(1.,radius*3.),.91,.72)
	foreground.append([obj,x,z,radius+.32,1.])
	return obj

func pendulum(id:String,x:float,y:float,z:float,h:float,amount:float,rate:float,tint:=Color.WHITE)->Node3D:
	var hold=group("Pendant",Vector3(x,y,z))
	prop(id,0.,-h,0.,h,tint,8 if id=="cloth" else 0,hold,2)
	if id=="lantern":
		var flare=glow(Vector3(0.,-h*.50,.024),h*2.04,h*1.87,Color(1.,.30,.06,.48),3,hold)
		lamps.append([flare,x,.32,.68])
		glow(Vector3(0.,-h*.45,.033),h*.68,h*.51,Color(1.,.84,.39,.29),4,hold)
	pivots.append([hold,rate,amount,x*1.79])
	return hold

func bearing(pos:Vector3,diameter:float,rate:float,tint:Color,alpha:=.81)->MeshInstance3D:
	var v=effect(pos,Vector2.ONE*diameter,10,Color(tint,alpha),1)
	v.material_override.set_shader_parameter("strength",rate)
	return v

func cooling(x:float,y:float,z:float,h:float,rate:float)->void:
	prop("condenser",x,y,z,h,Color(.83,.88,.97))
	var p=Vector3(x-.192*h,y+.468*h,z+.033)
	bearing(p,h*.584,rate,Color("475e71"),.93)
	# Small mount, drain pipe and an actual rotating fan are separate.
	block(Vector3(x,y-.028,z-.047),Vector3(h*1.15,.06,z*.62),Color("243343"))
	bar(Vector3(x+.41*h,y+.41*h,z-.083),Vector3(x+.77*h,y+.41*h,z-.083),.062,Color("3c3840"))
	ventilators.append(p)

func point(p:Vector3,w:float,h:float,c:Color,rate:float,low:float=.21,rank:=0)->MeshInstance3D:
	var lens=glow(p,w,h,c,rank)
	lamps.append([lens,p.x*1.32+2.*p.y,rate,low])
	return lens

func scatter(x:float,color:Color,level:=.28,radius:=2.31)->void:
	room_light.append([x,color,level,radius])

func ext(pic:String,rect:Rect2,depth:float,color:Color,kind:=0)->MeshInstance3D:
	var front=painting(pic,rect,depth,kind)
	var c=front.position
	var size=front.mesh.size
	var h=size.y
	var w=size.x
	block(Vector3(c.x,c.y,depth*.47),Vector3(w-.002,h-.003,depth*.97),color)
	block(Vector3(c.x,c.y+h*.5,depth*.55),Vector3(w+.022,.033,depth*1.01),color.lightened(.117))
	if c.y-h*.5<.46:shade(c.x,.011,depth+.037,w*1.47,.84,.73)
	return front

func furnish_light(x:float,y:float,z:float,w:float,c:Color)->void:
	block(Vector3(x,y,z),Vector3(w,.086,.15),NIGHT)
	block(Vector3(x,y-.043,z+.054),Vector3(w*.87,.037,.08),c)
	point(Vector3(x,y-.04,z+.113),w*1.88,.56,Color(c,.34),1.18,.66)
	effect(Vector3(x,y*.54,z+.092),Vector2(w*2.1,y*.93),9,Color(c,.082),-1)
	floorlight(Vector3(x,.014,2.28),w*1.38,4.44,Color(c,.18))

func apartment()->void:
	near_art("table",5.27,5.91,.779,Color(.72,.77,.85))
	near_art("fern",12.84,6.18,1.14,Color(.6,.69,.78),.0,true)
	near_art("table",16.14,5.83,.746,Color(.54,.61,.73))
	for x in [4.8,8.96,14.46]:
		bar(Vector3(x,5.81,.16),Vector3(x,5.01,.35),.051,Color("1b2631"))
	cable(Vector3(4.48,5.39,1.32),Vector3(6.46,5.26,1.38),.56,.028,Color("191627"))
	cable(Vector3(4.91,5.46,1.36),Vector3(6.61,5.21,1.39),.38,.017,Color("353344"))
	var near_lamp=pendulum("lantern",14.74,5.52,1.16,1.04,.046,1.56,Color(1.,.87,.86))
	near_lamp.rotation.z=-.035
	point(Vector3(6.3,2.44,.23),3.77,4.13,Color(.15,.68,.74,.098),1.4,.43)
	scatter(1.77,Color("ffba78"),.38,2.81)
	scatter(7.31,Color("86dfe9"),.25,3.8)
	scatter(12.01,TERMINAL,.21,1.98)
	periodic("kettle",8.34,13.1,5.6,-3.)
	periodic("drip",5.3,9.41,3.1,-2.)

func dispatch()->void:
	var x0=10.82
	var y0=1.316
	# The entire projection is instanced from one source mesh.
	table_model=MultiMeshInstance3D.new()
	table_model.name="SevenBlocks"
	add_child(table_model)
	table_model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	table_model.position=Vector3(x0,y0+.032,.469)
	var blocks=MultiMesh.new()
	blocks.transform_format=MultiMesh.TRANSFORM_3D
	blocks.use_custom_data=true
	blocks.mesh=BoxMesh.new()
	blocks.instance_count=33
	table_model.multimesh=blocks
	for j in 3:
		for i in 11:
			var h=.264+pow(.5+.5*sin(i*41.+j*19.35),2.)*.73
			h*=1.-.48*absf((i-5.)/5.)
			if j==1 and i==5:h=1.26
			var size=Vector3(.146+.032*(i%3),h,.174)
			var coord=Vector3((i-5)*.256+.071*(j-1),.0,(j-1)*.209)
			blocks.set_instance_transform(j*11+i,Transform3D(Basis.IDENTITY.scaled(size),coord))
			blocks.set_instance_custom_data(j*11+i,Color(i+j*1.31,j*.5,h,1. if i==5 and j==1 else .0))
	var material=ShaderMaterial.new()
	material.shader=MAP_LIGHT
	material.render_priority=-3
	table_model.material_override=material
	moving_materials.append(material)
	glow(Vector3(x0,y0+.31,.76),4.44,1.91,Color(.1,.96,.88,.36),2)
	floorlight(Vector3(x0,.022,2.83),3.12,4.78,Color(.11,.84,.84,.32))
	bill=effect(Vector3(x0,y0+.02,.642),Vector2(3.34,.104),4,Color(.76,1.,.98,.88),0)
	near_art("console",5.02,5.98,.85,Color(.48,.61,.74))
	near_art("console",16.03,5.94,.847,Color(.46,.62,.73))
	near_art("fern",19.71,5.81,1.32,Color(.57,.69,.76),0.,true)
	near_art("fern",3.51,6.13,1.23,Color(.47,.63,.66),0.,true)
	for x in [4.1,10.84,17.3]:
		var c=TERMINAL if x>6 and x<15 else ORANGE
		furnish_light(x,5.24,.96,1.63,c)
		scatter(x,c,.24,2.91)
	periodic("keycap",4.73,3.67,.44,-4.)
	periodic("relay_on",17.19,11.32,6.16,-8.)

func arcade()->void:
	var early=scene=="return"
	for j in [5.32,10.37,17.21,21.13]:
		var p=Vector3(j,5.97,.24)
		cable(p,p+Vector3(4.16,-.43,.131),.66,.041,Color("161c26"))
		cable(p,p+Vector3(4.12,-.46,.092),.82,.017,Color("273145"))
	for x in [6.77,7.32,7.82]:
		glow(Vector3(x,1.467,.53),1.21,1.62,Color(1.,.51,.11,.213))
	point(Vector3(7.66,3.78,.104),3.3,2.25,Color(1.,.15,.045,.28),3.62,.54)
	point(Vector3(17.14,3.267,.16),4.51,1.89,Color(.08,.94,.8,.24),1.73,.61)
	scatter(7.24,ORANGE,.43,3.04)
	scatter(17.24,TERMINAL,.32,3.17)
	periodic("steam",7.07,7.46,2.42,0.)
	periodic("vent",13.63,10.25,4.17,-4.)
	periodic("drip",4.12,4.06,.39,-2.)
	if early:
		for x in [3.,8.32,11.52,17.71]:
			var shaft=effect(Vector3(x,3.27,1.4),Vector2(2.6,7.37),9,Color(1.,.59,.31,.18),2)
			shaft.rotation.z=.57
			floorlight(Vector3(x+1.11,.022,2.66),2.1,5.24,Color(1.,.56,.32,.27))
		near_art("crate",4.44,6.23,.84,Color(.94,.73,.71))
		near_art("fern",15.3,6.47,1.15,Color(.87,.78,.64),.01,true)
		return
	for x in [37.5,38.77,40.07,41.3,42.54]:
		point(Vector3(x,1.04,.116),1.63,2.75,Color(.66,.18,1.,.27),2.41,.43)
		floorlight(Vector3(x,.018,2.137),2.03,4.82,Color(.81,.08,.91,.34))
	for i in 3:
		var p=Vector3(30.34+1.15*i,1.41,.449)
		point(p,1.94,2.63,Color(.42,.82,1.,.27),3.16,.75)
		scatter(p.x,Color("93d4fb"),.22,1.13)
		floorlight(Vector3(p.x,.018,2.63),2.14,5.09,Color(.15,.61,.96,.3))
	scatter(39.89,Color("ec79ff"),.36,3.81)
	periodic("generator",31.02,13.3,.3,0.)
	periodic("drip",42.7,6.21,1.44,0.)
	kiosk=mount("item_cell",Rect2(Vector2.ZERO,art.tex("item_cell").get_size()),Vector3(31.51,.37,.91),.253,0,Color.WHITE,3)
	kiosk.visible=false
	for i in 4:
		var pt=Vector3(5.14+i*11.1,0.,5.93)
		near_art("guardrail",pt.x,pt.z,.634,Color(.47,.57,.71))
	for x in [12.13,28.11,44.83]:
		near_art("crate",x,6.39,.79,Color(.56,.68,.78))
	hung_cables(21.37,39.5,5.54,.76)

func hung_cables(left:float,right:float,high:float,z:float)->void:
	var a=Vector3(left,high,z)
	var b=Vector3(right,high-.44,z-.18)
	cable(a,b,.87,.047,Color("0f1426"))
	cable(a-.11*Vector3.UP,b,.64,.029,Color("342d37"))
	cable(a,b,.39,.018,Color("293748"))
	for i in range(1,13):
		var t=i/13.
		var pos=a.lerp(b,t)+Vector3.DOWN*(.87*4.*t*(1.-t))
		block(pos+Vector3.DOWN*.057,Vector3(.057,.127,.063),Color("141521"))
		block(pos+Vector3.DOWN*.137,Vector3(.066,.087,.057),ORANGE)
		point(pos+Vector3(0.,-.16,.04),.66,.69,Color(1.,.36,.08,.51),1.28+.11*i,.51)

func sunset()->void:
	near_art("fern",4.36,6.04,1.12,Color(.84,.73,.62),.01,true)
	near_art("table",14.81,6.13,.746,Color(.81,.65,.64))
	for x in [5.32,11.41,15.02]:scatter(x,Color("ffbf7b"),.24,2.86)
	periodic("wash",5.32,4.3,.17,-1.)
	periodic("vent",17.6,8.6,1.3,0.)

func station()->void:
	for x in [4.26,12.6,21.25]:
		block(Vector3(x,3.23,-.22),Vector3(.134,6.46,.211),Color("192c39"))
		block(Vector3(x+.054,3.19,-.106),Vector3(.019,6.38,.04),Color("526372"))
		for sign3 in [-1.,1.]:
			bar(Vector3(x,4.23,-.21),Vector3(x+1.03*sign3,5.51,-.22),.11,Color("1f3843"),.14)
	for pair in [[5.16,2.57],[12.97,2.176],[20.77,2.833]]:
		var at=Vector3(pair[0],pair[1],-.927)
		for i in 2:glow(at+Vector3.DOWN*.66*i,2.64,2.16,Color(.21,.76,.91,.088),-67)
	periodic("drip",11.71,3.67,.82,-2.)
	periodic("hiss",21.22,9.31,4.97,-2.)
	var signal3=point(Vector3(10.88,2.13,1.04),1.07,1.08,Color(1.,.17,.05,.52),5.3,.03,3)
	lights.phone=signal3
	kiosk=point(Vector3(16.37,1.58,1.54),1.76,2.39,Color(.38,.84,1.,.26),2.36,.42,2)
	near_art("guardrail",6.04,6.38,.59,Color(.48,.61,.73))
	near_art("guardrail",19.67,6.38,.59,Color(.48,.61,.73))
	near_art("crate",22.28,6.43,.75,Color(.52,.66,.74))
	scatter(10.9,ORANGE,.18,1.62)
	scatter(16.4,TERMINAL,.21,2.)

func roof()->void:
	# A sewn windsock with each coloured segment pivoting about its own seam.
	var m=Vector3(3.67,4.87,.15)
	block(m+Vector3.DOWN*.38,Vector3(.046,2.02,.049),NIGHT)
	block(m+Vector3.UP*.61,Vector3(.107,.093,.084),ORANGE)
	point(m+Vector3.UP*.59,.87,.73,Color(1.,.18,.07,.72),2.4,.16)
	var sock=group("AirportSock",m+Vector3.UP*.38)
	for i in 9:
		var span=.238
		var next=group("Sleeve",Vector3(span if i else .0,0.,.0),sock)
		d.beam("Web",Vector3(span*.5,.0,.0),Vector3(span+.012,.371-i*.021,.129),"#b54a43" if i%2==0 else "#e5d6ca",next)
		items.append(next)
		sock=next
	for x in [6.17,15.94]:near_art("guardrail",x,7.08,.57,Color(.46,.51,.68))
	for x in [7.01,13.89,20.24]:scatter(x,Color("db86da"),.175,2.18)
	periodic("vent",8.27,8.73,.66,-3.)

func market()->void:
	hung_cables(.92,16.04,5.48,.61)
	hung_cables(16.04,25.21,5.14,1.11)
	for x in [9.03,12.36,15.63]:
		point(Vector3(x,3.67,.26),2.51,1.21,Color(1.,.46,.13,.47),1.43,.67)
		effect(Vector3(x,1.91,.34),Vector2(3.24,3.61),9,Color(1.,.46,.18,.124),-1)
		floorlight(Vector3(x,.017,2.76),2.32,5.41,Color(1.,.37,.08,.19))
		scatter(x,ORANGE,.24,1.66)
	for x in [6.02,13.2,19.17]:
		near_art("guardrail",x,6.86,.65,Color(.481,.56,.65))
	near_art("drum",8.01,6.64,.804,Color(.54,.57,.71))
	near_art("crate",17.44,6.83,.842,Color(.54,.51,.61))
	periodic("vent",10.44,5.62,2.43,-1.)
	periodic("steam",4.1,5.41,1.3,-1.)
	periodic("roll",19.91,12.13,4.22,-3.)
	add_mist(4.13,.32,.72,3.07,.99,Color(.94,.71,.56,.28))
	add_mist(17.61,.29,.83,3.5,1.07,Color(.79,.7,.69,.24))

func add_mist(x:float,y:float,z:float,w:float,h:float,c:Color)->void:
	var layer=effect(Vector3(x,y,z),Vector2(w,h),5,c,-1)
	verticals.append([layer,x,y,z])

func spillway()->void:
	# Main falling sheet, aeration and two independent lines of falling water.
	for x in [10.92,18.21]:
		var p=Vector3(x,-1.49,1.83)
		effect(p,Vector2(.53,5.04),7,Color(.43,.91,.95,.48),-11)
		add_mist(x,-.48,2.22,3.71,2.79,Color(.21,.71,.77,.37))
		glow(p,4.23,6.03,Color(.13,.84,1.,.22),-8)
		for k in 4:
			var v=effect(Vector3(x+.1*k,1.36,.88),Vector2(.024,.13+.083*k),4,Color(.51,1.,.98,.82),-1)
			drops.append([v,x,-.22,.31*k])
	for x in [7.17,13.97,21.87,27.83]:
		var end=x+4.84
		cable(Vector3(x,5.56,1.37),Vector3(end,5.72,.82),1.01,.093,Color("132837"))
		cable(Vector3(x,5.64,1.39),Vector3(end,5.7,.87),1.19,.046,Color("3b3840"))
		var p=Vector3(x+.84,4.45,1.14)
		bar(p,p+Vector3.UP*1.96,.049,Color("182735"))
		block(p,Vector3(.354,.28,.22),Color("674832"))
		block(p+Vector3(0.,-.055,.112),Vector3(.26,.15,.088),Color("ffa552"))
		point(p+Vector3.DOWN*.131,1.37,1.44,Color(1.,.45,.12,.71),1.42,.49)
		effect(p+Vector3.DOWN*2.,Vector2(2.7,4.1),9,Color(.99,.53,.22,.16),0)
		scatter(p.x,ORANGE,.22,1.69)
	for x in [4.44,12.81,19.61,25.04,31.85]:
		var p=Vector3(x,-3.1,-1.36)
		bar(p,p+Vector3.UP*11.,.195,Color("143140"),.41)
		bar(p+Vector3(.09,.0,.21),p+Vector3(.09,11.,.21),.029,Color("346168"))
		for y in [-1.3,2.43,4.23]:
			block(Vector3(x,y,-1.17),Vector3(.36,.203,.36),Color("244354"))
	for x in [2.3,11.2,18.4,26.1,32.7]:
		var pipe=Vector3(x,-2.23,5.49)
		block(pipe,Vector3(1.01,4.,.56),Color("112333"))
		block(pipe+Vector3(.0,1.57,.06),Vector3(1.07,.21,.581),Color("263e4a"))
		block(pipe+Vector3(.27,1.69,.32),Vector3(.08,.034,.064),Color("ed904e"))
		near_art("drum",x,5.74,.906,Color(.38,.56,.69),-1.01)
	periodic("generator",9.61,9.36,.5,1.)
	periodic("steam",22.39,4.32,.27,1.)
	periodic("drip",13.36,2.25,1.17,1.)
	periodic("vent",31.12,5.69,1.67,-1.)

func laboratory()->void:
	# Outer hoop, suspended conduit and a moving head inside the broken cylinder.
	var violet=Color("c260f8")
	for j in 32:
		var a=j*TAU/32.
		var b=(j+1)*TAU/32.
		var p=Vector3(10.51+2.14*cos(a),.67,.44+.46*sin(a))
		var q=Vector3(10.51+2.14*cos(b),.67,.44+.46*sin(b))
		bar(p,q,.114,Color("35243b"),.119)
		bar(p+Vector3.UP*.071,q+Vector3.UP*.071,.022,violet,.031)
		var high=Vector3(0.,4.88,0.)
		bar(p+high,q+high,.211,Color("341f3a"),.131)
		bar(p+high-Vector3.UP*.09,q+high-Vector3.UP*.09,.056,violet,.037)
	for x in [8.418,12.604]:
		block(Vector3(x,3.08,.49),Vector3(.07,4.82,.064),Color("785889"))
		block(Vector3(x+.043,3.06,.54),Vector3(.02,4.63,.019),Color("efc8ff"))
	var shell=effect(Vector3(10.51,3.121,.519),Vector2(4.18,4.87),17,Color(.75,.23,1.,.097),-1)
	var flare=glow(Vector3(10.51,1.064,.61),5.36,4.4,Color(.73,.12,1.,.42),0)
	gate_works.append(shell)
	gate_works.append(flare)
	gate_works.append(floorlight(Vector3(10.53,.021,3.11),5.7,6.02,Color(.77,.15,1.,.45)))
	# Flush the containment structure here. Otherwise the first orbit mesh
	# inherits the whole cylinder and spins its columns through the deck.
	bake()
	echo=group("SuspendedReceiver",Vector3(10.51,2.21,.81))
	for j in 3:
		var rig=group("Orbit",Vector3.ZERO,echo)
		var width=.36+.108*j
		for k in 22:
			var a=k*TAU/22.
			var b=(k+1)*TAU/22.
			var p=Vector3(cos(a),sin(a),0.)*width
			var q=Vector3(cos(b),sin(b),0.)*width
			if k%8!=3:bar(p,q,.031,Color("f0c4ff") if k%4==1 else Color("9657bb"))
		bake(rig)
		items.append(rig)
	for i in 2:
		var x=8.39+i*4.32
		for j in 3:
			var start_p=Vector3(x+(.11*j-.15),5.57,.48)
			var dir=1. if i else -1.
			cable(start_p,Vector3(x+dir*(3.84+.31*j),6.85,.48+j*.167),.797+j*.123,.106-j*.015,Color("231a37"))
			cable(start_p+Vector3.UP*.065,Vector3(x+dir*(3.84+.31*j),6.88,.44+j*.167),.81+j*.123,.021,Color("89528a"))
	for i in 2:
		var sign_x=-1 if i==0 else 1
		var x=10.51+sign_x*2.24
		near_art("console",10.51+sign_x*5.94,6.92,.79,Color(.51,.58,.74),-.04)
		near_art("drum",10.51+sign_x*3.66,6.81,.91,Color(.55,.53,.71),-.26)
		periodic("steam",x,7.38+i*1.3,.75+1.86*i,-1.5)
	for x in [8.46,10.53,12.45]:scatter(x,Color("d389fc"),.31,1.44)
	periodic("bubble",12.84,3.45,1.47,-1.2)
	periodic("generator",10.57,5.81,.2,-1.)
	periodic("weld",9.38,8.61,4.81,-1.6)
	# No heads-up attack markup: room lighting follows the power draw.
	for i in 7:
		var p=Vector3(8.79+i*.575,1.67,.61)
		var fil=effect(p,Vector2(.068,.92),4,Color(.88,.54,1.,.92),1)
		ledges.append([fil,p.x,.137*i])

func periodic(id:String,x:float,period:float,when:float,level:=.0)->void:
	audio_wait[id+str(x)]=[id,x,period,when,level]

func respond(id:String)->void:
	cue=id
	local_clock=0.
	match id:
		"cat":g.snd("cat")
		"window":
			if not d.life.skyline.trains.is_empty():
				var t=d.life.skyline.trains[0]
				var p=fposmod(time+t.offset,t.span)*t.speed-t.dist
				if p< -9. or p>t.len+8.:t.offset=fposmod((t.dist-8.)/t.speed-time,t.span)
		"pc","board","shop","phone","radio","gate":g.snd("keycap")
		"relay":g.snd("relay_on")
		"washer":g.snd("wash",4.)
		"scarf":g.snd("drag",-9.)
		"soup","finish":g.snd("steam",6.)
		"ticket","fuse","porch","trace":g.snd("catch")
		"soda":
			if not g.flag("drink") and g.v.stock[2]<3:
				fizz=1.
				g.snd("can")
		"workman":g.snd("flux",-6.)

func update_cat()->void:
	var frame=0
	var t=fposmod(time,13.)
	if cue=="cat" and local_clock<4.22:
		var a=local_clock
		frame=1 if a<.16 else 2 if a<.44 else 3 if a<1.45 else 2 if a<3.44 else 1
	elif t>11.45:frame=2 if t>11.72 and t<12.73 else 1
	elif fposmod(t,4.43)<.38:frame=1
	if frame!=cat_pose:
		cat_pose=frame
		var p=Vector2(31.+frame*543.,179.)
		if frame==3:p.x+=1.
		cat.material_override.set_shader_parameter("crop",Vector4(p.x/2172.,p.y/724.,488./2172.,429./724.))
	cat.scale.y=1.+.019*sin(time*2.74)

func lighting(dt:float)->void:
	for item in lamps:
		var t=time*item[2]+item[1]
		var a=.49+.33*sin(t)+.139*cos(t*2.11)
		if item[2]>4.:a*=.8+.2*sin(t*7.)
		item[0].material_override.set_shader_parameter("appear",lerpf(item[3],1.,a))
	var actor=s.hero
	var cam=s.cam
	var sight=actor.position
	for obj in foreground:
		var z:float=(obj[2]-sight.z)/maxf(1.,cam.position.z-sight.z)
		var project_x=lerpf(sight.x,cam.position.x,z)
		var shadow=smoothstep(obj[3]*.56,obj[3]+.25,absf(project_x-obj[1]))
		var feet_y:float=s.project(sight).y
		var upper_y:float=s.project(obj[0].position+Vector3.UP*obj[0].mesh.size.y*.5).y
		var cover=clampf((feet_y-upper_y+5.)/56.,0.,1.)
		var a=lerpf(1.,.38,(1.-shadow)*cover)
		obj[4]=move_toward(obj[4],a,dt*4.46)
		obj[0].material_override.set_shader_parameter("appear",obj[4])
	for m in verticals:
		m[0].position.x=m[1]+.43*sin(time*.7+m[1])
		m[0].position.y=m[2]+.186*sin(time*1.09+m[3])
	var tint=Color.WHITE
	var strength=.0
	for region in room_light:
		var factor=1.-smoothstep(.0,region[3],absf(actor.position.x-region[0]))
		if factor>strength:
			strength=factor
			tint=Color.WHITE.lerp(region[1],region[2]*factor*(.91+.09*sin(time*3.06)))
	if scene in ["home","office","platform","laundry"]:
		for unit in d.life.skyline.trains:
			if unit.z<=-12.:continue
			var tx:float=(unit.rig.position.x-actor.position.x)*unit.dir
			if tx> -3. and tx<unit.len+2.:
				var a=sin(tx*2.13)
				tint=tint.lerp(Color(1.,.88,.69),.068+.06*a)
	actor.set_tint(tint)
	for p in pivots:p[0].rotation.z=(sin(time*p[1]+p[3])+.34*sin(time*2.73+p[3]*.33))*p[2]
	for p in drops:
		var u=fposmod(time*(.48 if scene=="core" else 1.81)+p[3],1.)
		var loc:Vector3=Vector3(p[1]+.119*sin(9.*u+p[3]*57.),p[2]+(u*1.48 if scene=="core" else 1.61-u*u*4.35),p[0].position.z)
		p[0].position=loc
		p[0].material_override.set_shader_parameter("appear",.88*sin(u*PI))

func advance(dt:float)->void:
	super.advance(dt)
	local_clock+=dt
	lighting(dt)
	for id in audio_wait:
		var a=audio_wait[id]
		a[3]-=dt
		if a[3]>0.:continue
		a[3]=a[2]*(1.+.17*sin(a[1]*3.81+time))
		var gap=absf(a[1]-s.hero.position.x)
		if gap<=7.71 and g.mode in ["play","dialogue"]:
			g.snd(a[0],a[4]-gap*1.12-(3.5 if s.track else 0.))
	match scene:
		"home":update_cat()
		"office":
			table_model.rotation.y=.28*sin(time*.36)
			var signal_gain=absf(sin(local_clock*PI)) if cue=="leo" and local_clock<2. else 0.
			table_model.material_override.set_shader_parameter("trace",signal_gain)
			bill.position.y=1.391+fposmod(time*.473,1.32)
			bill.material_override.set_shader_parameter("appear",.63*(1.-smoothstep(2.33,2.70,bill.position.y)))
		"laundry":
			for i in roots.size():
				var rate:float=[1.3,-2.,1.03][i]
				if cue=="washer" and i==1 and local_clock<1.81:rate*=1.+sin(PI*local_clock/1.81)*.63
				roots[i].material_override.set_shader_parameter("strength",rate)
		"street":
			if fizz>0.:
				fizz=maxf(0.,fizz-dt)
				var u=1.-fizz
				kiosk.visible=true
				kiosk.position.y=.42-.387*smoothstep(.03,.29,u)+.30*absf(sin(PI*2.59*maxf(.0,u-.29)))*fizz
				kiosk.position.z=.913+u*.79
				kiosk.rotation.z=-u*4.19
				kiosk.material_override.set_shader_parameter("appear",smoothstep(0.,.23,fizz))
			elif kiosk:kiosk.visible=false
		"platform":
			lights.phone.visible=not g.flag("line")
			kiosk.visible=d.actors.machine.visible
		"roof":
			for i in items.size():items[i].rotation.z=-.021-.112*sin(time*5.-i*.65)
		"core":
			var online=not g.flag("mantis")
			var second:bool=s.battle!=null and s.battle.phase
			var power=1. if second else .65 if online else .12
			for item in gate_works:item.material_override.set_shader_parameter("appear",power*(.83+.14*sin(time*4.77)))
			echo.visible=online and not g.flag("chip")
			echo.position.y=2.85+.254*sin(2.21*time)
			for i in items.size():
				items[i].rotation.y=time*(.719+i*.19)*(1. if i!=1 else -1.)
				items[i].rotation.x=.57*i+sin(time*1.41+i)*.78
			for l in ledges:
				var q=fposmod(l[2]+time*(.87 if second else .32),1.)
				l[0].position.y=1.05+q*4.
				l[0].position.x=l[1]+.155*sin(time*2.65+l[1])
				l[0].material_override.set_shader_parameter("appear",power*sin(q*PI))
