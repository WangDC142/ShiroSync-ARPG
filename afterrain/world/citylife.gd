extends "res://afterrain/world/workshop.gd"

const FURNITURE=preload("res://afterrain/world/dressing.gd")
const THRESHOLD=preload("res://afterrain/world/threshold.gd")
const HORIZON=preload("res://afterrain/world/skyline.gd")
var skyline
var entries:Dictionary={}
var stuff
var rooms:Array=[]
var handles
var fans:Array=[]
var lines:Array=[]
var trinkets:Array=[]
var swinging:Array=[]
var refractions:Array=[]
var current:=""
var moments:Dictionary={}
var pings:Array=[]
var shimmer:=[]
var occluders:Array=[]
var fixtures:Array=[]
var action_clock:=0.

func build(dist)->void:
	start(dist)
	skyline=HORIZON.new()
	skyline.name="Harbor"
	add_child(skyline)
	skyline.build(d)
	match scene:
		"home": cabin()
		"office": control_room()
		"platform": concourse()
		"laundry": laundry()
		"roof": helipad()
		"street","return": blocks()
	bake()
	for def in THRESHOLD.sockets(scene):
		var entry=THRESHOLD.new()
		add_child(entry)
		entry.install(self,def)
		entries[def[0]]=entry
	stuff=FURNITURE.new()
	stuff.name="Fittings"
	add_child(stuff)
	stuff.build(d)
	if scene in ["street","return"]:
		fit_room(preload("res://afterrain/world/supper.gd"),"YuNoodles")
	if scene=="street":
		fit_room(preload("res://afterrain/world/arcades.gd"),"ShoppingArcade")
	if scene=="home":
		fit_room(preload("res://afterrain/world/cabin.gd"),"LivingQuarters")
	if scene=="office":
		fit_room(preload("res://afterrain/world/bureau.gd"),"DispatchInterior")
	if scene=="laundry":
		fit_room(preload("res://afterrain/world/laundrette.gd"),"EveningLaundry")
	if scene in ["platform","roof"]:
		fit_room(preload("res://afterrain/world/viaduct.gd"),"Viaduct")
	if scene in ["shaft","core","market"]:
		fit_room(preload("res://afterrain/world/works.gd"),"Waterworks")
	open_walls()
	handles=preload("res://afterrain/world/handles.gd").new()
	handles.name="Interactions"
	add_child(handles)
	handles.build(d)

func fit_room(script:Script,label:String)->void:
	var room=script.new()
	room.name=label
	add_child(room)
	room.install(self)
	rooms.append(room)

func walkable(p:Vector2)->Vector2:
	for room in rooms:p=room.collides(p)
	return p

func inspect_depth(limit:int)->void:
	for room in rooms:room.inspect_depth(limit)

func window(id:String,x:float,y:float,r:float,b:float,splits:Array,horizontal:Array,rain:=true)->void:
	var a=metric(id,x,y)
	var z=metric(id,r,b)
	var size=Vector2(z.x-a.x,a.y-z.y)
	var center=(a+z)*.5
	var edge=Color("1a282e") if rain else Color("432d36")
	var line=Color("41606a") if rain else Color("98684f")
	for side in [-1.,1.]:
		block(center+Vector3(size.x*.5*side,0.,-.146),Vector3(.076,size.y+.17,.475),edge)
		block(center+Vector3(size.x*.5*side,.0,.099),Vector3(.018,size.y+.09,.036),line)
		block(center+Vector3(0.,size.y*.5*side,-.146),Vector3(size.x+.13,.067,.475),edge)
		block(center+Vector3(0.,size.y*.5*side,.039),Vector3(size.x+.10,.014,.029),line)
	var pane=effect(center+Vector3(0.,0.,-.167),size,3,Color(.39,.81,.90,.76) if rain else Color(1.,.69,.55,.53),-66)
	pane.material_override.set_shader_parameter("wet",1. if rain else 0.)
	for bar_x in splits:
		var loc=metric(id,bar_x,y,-.11)
		block(Vector3(loc.x,center.y,-.112),Vector3(.092,size.y,.22),edge)
		block(Vector3(loc.x+.046,center.y,.006),Vector3(.012,size.y,.019),line)
	for bar_y in horizontal:
		var loc=metric(id,x,bar_y,-.117)
		block(Vector3(center.x,loc.y,-.113),Vector3(size.x,.075,.158),edge)
		block(Vector3(center.x,loc.y+.038,-.026),Vector3(size.x,.012,.012),line)

func cabin()->void:
	hole("apartment",270,74.6,731.2,237.1)
	window("apartment",270,74.6,731.2,236.2,[357.6,644.6],[])
	glow(metric("apartment",520,41,.13),5.8,.88,Color(1.,.57,.21,.35),-1)
	floorlight(Vector3(8.74,.018,2.3),5.7,4.7,Color(.17,.74,.85,.19))


func control_room()->void:
	hole("dispatch",281.3,34.1,710.7,212.9)
	window("dispatch",281.3,34.1,710.7,212.9,[291.,375.,453.,564.,668.],[99.8,188.])
	floorlight(Vector3(10.94,.013,2.04),4.4,4.2,Color(.08,.85,.74,.24))
	for x in [7.93,13.83]:
		var sign_f=1. if x<10. else -1.
		var base=Vector3(x,1.39,.19)
		var elbow=base+Vector3(-sign_f*.132,.62,0.)
		var head=elbow+Vector3(.57*sign_f,.28,0.)
		for a in [[base,elbow],[elbow,head]]:
			bar(a[0],a[1],.061,Color("67452e"))
			bar(a[0]+Vector3(.016,.0,.034),a[1]+Vector3(.016,0.,.034),.013,Color("dda850"))
		block(head+Vector3.DOWN*.07,Vector3(.43,.106,.24),Color("624836"))
		block(head+Vector3.DOWN*.128,Vector3(.38,.017,.251),Color("fee7a0"))
		glow(head+Vector3(.0,-.19,.14),1.08,.6,Color(1.,.69,.2,.54),2)
		effect(head+Vector3(.0,-.53,.122),Vector2(1.21,.83),9,Color(1.,.74,.35,.29),1)

func laundry()->void:
	hole("laundry",385.4,43.2,790.9,190.4)
	window("laundry",385.4,43.2,790.9,190.4,[452.1,517.8,575.8,709.1],[94.5,178.3],false)
	var sun=metric("laundry",606,98,.058)
	glow(sun,5.44,4.44,Color(1.,.56,.24,.24))
	for k in 4:
		var light=effect(Vector3(10.42+k*1.31,1.99,1.),Vector2(2.02,5.1),9,Color(1.,.68,.38,.093),-1)
		light.rotation.z=-.51
		floorlight(Vector3(9.16+k*1.34,.017,2.57),1.56,5.46,Color(.99,.47,.18,.32))


func concourse()->void:
	polygon("concourse",[165,55,184,55,185,47,825,47,825,58,848,58,866,86,866,289,165,289])
	# No painted horizon is left between the rails.
	for i in range(11):
		var x=4.25+i*1.765
		block(Vector3(x,.746,.135),Vector3(.101,1.49,.18),Color("172130"))
		block(Vector3(x,.746,.237),Vector3(.021,1.48,.033),Color("3c5760"))
		block(Vector3(x,.258,.16),Vector3(.24,.28,.31),Color("1f2b34"))
		block(Vector3(x,1.48,.13),Vector3(.221,.09,.28),Color("253440"))
		if i%3==1:
			block(Vector3(x,1.565,.149),Vector3(.114,.115,.126),Color("fc9361"))
			glow(Vector3(x,1.64,.242),.87,.78,Color(1.,.27,.14,.8),-2)
	for y in [.52,1.,1.46]:
		block(Vector3(13.13,y,.19),Vector3(17.94,.065,.141),Color("142534"))
		block(Vector3(13.13,y+.036,.254),Vector3(17.93,.017,.024),Color("679298"))
	for x in [5.76,11.4,17.2]:
		cable(Vector3(x-1.68,5.57,.12),Vector3(x+1.71,5.57,.08),.85,.082,Color("132231"))
		cable(Vector3(x-1.62,5.56,.18),Vector3(x+1.65,5.58,.11),.71,.043,Color("263343"))
	for x in [8.41,12.21,19.28]:
		glow(Vector3(x,5.29,.46),2.64,.76,Color(1.,.65,.32,.43))
		effect(Vector3(x,3.03,.43),Vector2(2.91,4.42),9,Color(1.,.8,.46,.12),-1)
		floorlight(Vector3(x,.019,2.12),1.54,4.77,Color(.9,.56,.36,.23))
	for i in 4:
		var p=Vector3(5.43+5.01*i,.45,-.9)
		glow(p,6.8,1.36,Color(.11,.72,.86,.29),-63)

func helipad()->void:
	hole("rooftop",0,0,985,263.1)
	for x in [7.12,10.21,13.39,16.48,19.5]:
		block(Vector3(x,.62,.24),Vector3(.158,1.24,.18),Color("1c2436"))
		block(Vector3(x,1.24,.24),Vector3(.113,.16,.126),Color("fa7271"))
		var l=glow(Vector3(x,1.29,.35),1.12,1.19,Color(1.,.096,.13,.91),-2)
		pings.append([l,x,.62])
		floorlight(Vector3(x,.023,2.12),1.61,4.11,Color(.97,.12,.21,.17))
	for h in [.39,.76,1.03]:
		block(Vector3(13.44,h,.26),Vector3(17.75,.061,.102),Color("2e3450"))
	for i in 8:
		for dir in [-1.,1.]:
			var base=Vector3(20.15+dir*.31,1.+.61*i,.16)
			bar(base,base+Vector3.UP*.63,.082,Color("201e33"))
			bar(base,base+Vector3(-dir*.62,.61,0.),.045,Color("43374f"))
			if i in [3,6]: block(base+Vector3(dir*.14,0.,.1),Vector3(.163,.88,.21),Color("4f5168"))
	cable(Vector3(20.48,5.5,.21),Vector3(23.,2.1,.05),.61,.03,Color("211b29"))
	var signal3=glow(Vector3(20.16,5.82,.33),2.33,2.18,Color(.99,.14,.18,.96),-2)
	pings.append([signal3,.7,.37])

func blocks()->void:
	var id="daybreak" if scene=="return" else "avenue"
	hole(id,717.3,.0,933.,98.2)
	var l=metric(id,718.3,34.2,-.68)
	var r=metric(id,933.2,34.2,-.68)
	bar(l,r,.09,Color("1b2c39"),.36)
	bar(l+Vector3.DOWN*.97,r+Vector3.DOWN*.97,.11,Color("24394a"),.49)
	for i in 9:
		var x=l.lerp(r,float(i)/8)
		bar(x,x+Vector3.DOWN*.99,.045,Color("26384e"))
	if scene=="street":
		hole("arcade",240.,.0,585.,28.4)
		hole("arcade",267.,94.,476.,116.2)

func monitor(id:String,rect:Rect2,depth:float)->void:
	var crt=painting(id,rect,depth,12,Color.WHITE)
	glow(crt.position+Vector3.BACK*.031,crt.mesh.size.x*2.04,crt.mesh.size.y*1.8,Color(.16,1.,.81,.21),1)

func advance(dt:float)->void:
	super.advance(dt)
	skyline.advance(dt)
	stuff.advance(dt)
	for room in rooms:room.advance(dt)
	handles.advance(dt)
	for v in entries.values():v.advance(dt)
	for v in pings:
		v[0].material_override.set_shader_parameter("appear",.22+.78*pow(maxf(0.,cos(time*2.43+v[1]*v[2])),7.))
