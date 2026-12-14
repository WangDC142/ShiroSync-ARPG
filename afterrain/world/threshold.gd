extends "res://afterrain/world/workshop.gd"
# All coordinates below describe real door sockets on the elevations.
# A socket is cut out even while the door is shut. The leaves always move in 3D.
var key:=""
var style:=""
var span:=1.6
var height_m:=2.7
var phase:=0.
var pass_id:=0
var freestanding:=false
var travel_dir:=1.
var mouth:=Vector3.ZERO
var leaves:Array=[]
var bloom:Array=[]
var edge_lamps:Array=[]
var cue:=""
var perron:Node3D
var sensor:MeshInstance3D
var illum:Color
var lift_car:Node3D
var canopy_panel:MeshInstance3D
var cradle:Node3D
var fore:Node3D
var base_image:=""
var rect0:=Rect2()
var scene_tone:=Color.WHITE
var did_open:=false
var did_close:=false
const SHADES=[Color("ffb875"),Color("60f8df"),Color("74d9df"),Color("de9cff")]
const METAL=Color("27364a")
const DARK=Color("101523")

static func sockets(room:String)->Array:
	# id, image, pixel rectangle on the layout sheet, operation, interior, sound,
	# optional free position and actual dimensions.
	match room:
		"home":return [["exit","apartment",Rect2(859,85,85,212),"slide",0,"door"]]
		"street":return [
			["lift","avenue",Rect2(52.6,173,70.6,130.7),"bifold",0,"lift"],
			["office","avenue",Rect2(659,200,93,102.5),"glass",1,"glass"],
			["dream","arcade",Rect2(607.3,228.5,59.8,81.4),"canopy",1,"pod"],
			["train","arcade",Rect2(850,223.2,105.,87.4),"ticket",2,"turnstile"]]
		"office":return [["door","dispatch",Rect2(4,93,76.5,184.5),"slide",1,"door"]]
		"laundry":return [["leave","laundry",Rect2(9.6,88.4,82.2,199.4),"hinge",0,"glass"]]
		"platform":return [
			["west","concourse",Rect2(.3,153.5,92.,150.3),"roller",2,"shutter"],
			["hatch","concourse",Rect2(911.7,161.,54.1,141.3),"lift",0,"lift"]]
		"market":return [
			["lower","market",Rect2(24.,268.,111.,98.),"roller",0,"shutter"],
			["relay","market",Rect2(846.,266.,112.,100.),"roller",3,"shutter"]]
		"shaft":return [
			["service","concourse",Rect2(911.7,161.,54.1,141.3),"lift",3,"lift",Vector3(2.96,0.,1.91),Vector2(1.69,2.7)],
			["gate","concourse",Rect2(911.7,161.,54.1,141.3),"iris",3,"hatch",Vector3(33.86,0.,1.91),Vector2(2.08,3.17)]]
		"core":return [
			["entry","concourse",Rect2(911.7,161.,54.1,141.3),"iris",3,"hatch",Vector3(3.31,0.,.26),Vector2(1.8,2.87)],
			["out","reservoir",Rect2(840.,177.,78.,112.),"lift",3,"lift"]]
		"return":return [["office","daybreak",Rect2(659,200,93,102.5),"glass",1,"glass"]]
		_:return []

func install(host,def:Array)->void:
	start(host.d)
	key=def[0]
	name="Door_"+key
	style=def[3]
	pass_id=def[4]
	cue=def[5]
	rect0=def[2]
	base_image=def[1]
	var rect:Rect2=rect0
	freestanding=def.size()>6
	if freestanding:
		mouth=def[6]
		span=def[7].x
		height_m=def[7].y
		if scene=="core":
			host.hole("reservoir",112.,159.,199.,287.)
	else:
		var a=metric(base_image,rect.position.x,rect.position.y)
		var b=metric(base_image,rect.end.x,rect.end.y)
		mouth=Vector3((a.x+b.x)*.5,.0,.01)
		span=b.x-a.x
		height_m=a.y
		if style in ["canopy","ticket"]:height_m=maxf(2.21,height_m)
		var top=rect.position.y
		if style=="canopy":top=207.1
		if style=="ticket":top=206.5
		var sidelight=29. if style=="glass" else 0.
		host.hole(base_image,rect.position.x-sidelight,top,rect.end.x+sidelight,404.)
	position=mouth
	illum=SHADES[pass_id]
	if scene=="market":scene_tone=Color(.74,.76,.85)
	if style=="canopy":illum=Color("ec91ff")
	if scene=="laundry":illum=Color("ffd697")
	if scene=="core" and key=="out":
		base_image="concourse"
		rect0=Rect2(911.7,161.,54.1,141.3)
		scene_tone=Color(.74,.65,.91)
	if key=="west":rect0=Rect2(8.,154.5,79.,84.)
	if key=="lower":rect0=Rect2(26.,269.,99.,57.)
	if key=="relay":rect0=Rect2(849.,271.,107.,89.)
	if key=="door":travel_dir=1.
	elif key=="exit":travel_dir=-1.
	well()
	hardware()
	leaves_and_shutter()
	set_open(0.,true)

func well()->void:
	var z=-1.77
	var depth=-z+.05
	var base=Vector3(0.,height_m*.5,z)
	var opening=span*(151./93.) if style=="glass" else span
	perron=group("Recess",Vector3.ZERO)
	lift_car=group("Interior",Vector3.ZERO,perron)
	# Parallax, illuminated reveals, threshold, jamb and lintel.
	var wall_color=Color("2f2430") if pass_id==0 else Color("171f31")
	if style=="canopy":wall_color=Color("251539")
	for sign3 in [-1.,1.]:
		var x=sign3*(opening*.5+.044)
		block(Vector3(x,height_m*.5,z*.49),Vector3(.125,height_m+.08,depth),wall_color)
		for j in 3:
			block(Vector3(x-sign3*.063,height_m*.5,-.22-j*.49),Vector3(.042,height_m*.98,.047),Color("535164"))
		block(Vector3(x-sign3*.065,height_m*.5,-.41),Vector3(.018,height_m*.78,.057),illum.darkened(.29))
		block(Vector3(x-sign3*.084,height_m*.27,-.93),Vector3(.082,.048,1.4),illum.darkened(.46))
	block(Vector3(0.,height_m+.049,z*.5),Vector3(opening+.16,.136,depth),DARK)
	block(Vector3(0.,-.048,z*.49),Vector3(opening+.15,.102,depth+.12),wall_color)
	for j in 5:
		block(Vector3(0.,.007,-.23-.335*j),Vector3(opening,.01,.018),Color("626071"))
	for sign3 in [-1.,1.]:
		block(Vector3(sign3*span*.38,.015,-.88),Vector3(.033,.023,1.66),illum.darkened(.28))
	bake(perron)
	var sample=Rect2(.006+.5*(pass_id%2),.006+.5*floori(pass_id/2.),.487,.488)
	var wide=maxf(opening+.14,height_m*1.12)
	var high=height_m+.23
	if freestanding:
		# Clip the distant plate to the actual rear wall. Otherwise the
		# camera can see the corridor from outside a freestanding cabinet.
		var cropped=Vector2(span+.028,height_m+.028)
		var inset=sample.size*(Vector2.ONE-cropped/Vector2(wide,high))*.5
		sample=Rect2(sample.position+inset,sample.size-2.*inset)
		wide=cropped.x
		high=cropped.y
	if style=="hinge":sunset_landing()
	var hallway=plate("passages",base+Vector3(0.,.0 if freestanding else .06,.0),Vector2(wide,high),sample,0,Color(.87,.91,.92),-46,lift_car)
	hallway.name="Beyond"
	hallway.visible=style!="hinge"
	if style=="glass":foyer(opening)
	var lantern=glow(Vector3(0.,height_m*.85,-.74),span*1.52,height_m*.8,Color(illum,.41),-33,perron)
	bloom.append(lantern)
	var path=floorlight(Vector3(0.,.037,1.44),span*2.07,3.39,Color(illum,.55))
	bloom.append(path)
	bloom.append(glow(Vector3(0.,.13,.11),span*1.53,.73,Color(illum,.33),0))
	bloom.append(effect(Vector3(0.,height_m*.49,.056),Vector2(span*.99,height_m*.99),9,Color(illum,.15),-14))
	if freestanding or key=="out":
		block(Vector3(0.,height_m*.5,z-.04),Vector3(span+.12,height_m,.061),DARK)
		bake(perron)

func hardware()->void:
	var splay=freestanding or key in ["out","west","dream","train"]
	var casing=.175 if splay else .065
	for sign3 in [-1.,1.]:
		var x=sign3*(span*.5+casing*.47)
		block(Vector3(x,height_m*.5,.032),Vector3(casing,height_m+.12,.235),DARK)
		block(Vector3(x,height_m*.5,.151),Vector3(casing*.69,height_m-.04,.042),METAL if pass_id!=0 else Color("584139"))
		block(Vector3(x-sign3*casing*.47,height_m*.5,.162),Vector3(.018,height_m,.035),Color("66737b"))
		block(Vector3(x,.12,.124),Vector3(casing+.064,.24,.25),Color("19202b"))
		if splay:
			for j in 4:
				block(Vector3(x,.37+height_m*.195*j,.187),Vector3(casing*.91,.091,.09),Color("101d28"))
				block(Vector3(x-sign3*.02,.37+height_m*.195*j,.235),Vector3(.03,.031,.016),Color("ab915e"))
			block(Vector3(x,height_m*.825,.171),Vector3(casing*.71,.39,.061),Color("101320"))
			block(Vector3(x,height_m*.825,.208),Vector3(casing*.37,.33,.041),illum)
			if style=="iris":
				for j in 5:
					block(Vector3(x,.38+j*.205,.21),Vector3(.154,.079,.061),Color("dc924d"),Basis(Vector3.BACK,sign3*.53))
		if splay:
			var light=glow(Vector3(x,height_m*.832,.28),.56,.91,Color(illum,.56),1)
			edge_lamps.append(light)
	block(Vector3(0.,height_m+.026,.061),Vector3(span+casing*2.+.024,.123,.273),DARK)
	block(Vector3(0.,height_m+.059,.206),Vector3(span+casing*1.87,.034,.034),METAL.lightened(.17))
	block(Vector3(0.,height_m+.012,.21),Vector3(span*.55,.03,.034),illum.darkened(.14))
	block(Vector3(0.,.019,.094),Vector3(span+.18,.034,.35),Color("31303a"))
	block(Vector3(0.,.042,.24),Vector3(span+.17,.022,.053),Color("b48359") if pass_id==0 else Color("6b8594"))
	glow(Vector3(.0,height_m+.016,.24),span,.36,Color(illum,.54),0)
	sensor=glow(Vector3(span*.48,1.39,.217),.38,.39,Color(illum,.62),1)
	bake()
	if key in ["hatch","lower","gate","service","out","entry"]:
		var number="L-07" if key in ["hatch","service","lower"] else "E-7"
		block(Vector3(.0,height_m+.18,.078),Vector3(.82,.249,.12),Color("101622"))
		bake()
		d.signboard(number,Vector3(0.,height_m+.177,.151),.174,"#ffddaa" if pass_id==0 else "#96eded",false,self)

func leaf(parent:Node3D,center:Vector3,w:float,h:float,uv:Rect2,mode:int=0)->MeshInstance3D:
	var obj=plate(base_image,center,Vector2(w,h),uv,mode,scene_tone,-9,parent)
	obj.name="Panel"
	leaves.append([obj,center,uv])
	return obj

func leaves_and_shutter()->void:
	var uv=Rect2(rect0.position/GRID,rect0.size/GRID)
	var w=span+.035
	var h=height_m+.046
	fore=group("Shuttle",Vector3.ZERO)
	if style=="hinge":
		fore.position=Vector3(span*.5,0.,-.012)
		var glass=effect(Vector3(-w*.5,h*.5,-.021),Vector2(w,h),3,Color(1.,.59,.403,.87),-9,fore)
		glass.name="BalconyGlass"
		glass.material_override.set_shader_parameter("wet",.0)
		leaves.append([glass,glass.position,uv])
		for x in [-w+.042,-.041]:
			block(Vector3(x,h*.5,-.025),Vector3(.089,h,.107),Color("372831"))
			block(Vector3(x+.023,h*.5,.029),Vector3(.013,h,.017),Color("956347"))
		for y in [.186,h-.064,1.875]:
			var thickness=.268 if y<.5 else .114
			block(Vector3(-w*.5,y,-.021),Vector3(w,thickness,.114),Color("3a2930"))
			block(Vector3(-w*.5,y+thickness*.48,.047),Vector3(w,.016,.023),Color("b47c54"))
		var grip=-w+.144
		for y in [1.363,2.199]:
			bar(Vector3(grip,y,.007),Vector3(grip,y,.158),.051,Color("bd7a45"))
			block(Vector3(grip,y,.061),Vector3(.092,.09,.052),Color("593632"))
		door_pull(grip,1.356,2.207)
		bake(fore)
	elif style=="ticket":
		# The last barrier opens in depth. The overhead shutter goes up first.
		var shutter_uv=Rect2(Vector2(849.,191.8)/GRID,Vector2(107.,28.)/GRID)
		leaf(fore,Vector3(0.,h*.868,-.03),w,h*.29,shutter_uv)
		for sign3 in [-1.,1.]:
			var column=group("Validator",Vector3(sign3*span*.343,0.,.18))
			block(Vector3(0.,.46,0.),Vector3(.224,.92,.43),Color("202a36"))
			block(Vector3(0.,.48,.221),Vector3(.177,.831,.023),Color("545266"))
			block(Vector3(0.,.89,.25),Vector3(.126,.084,.039),Color("6cfbd2"))
			block(Vector3(0.,.93,0.),Vector3(.225,.04,.431),Color("95a2aa"))
			bake(column)
			var hinge=group("Swing",Vector3(0.,.66,.12),column)
			block(Vector3(-sign3*span*.153,0.,.0),Vector3(span*.298,.077,.055),Color("b7a786"))
			block(Vector3(-sign3*span*.28,0.,.0),Vector3(span*.04,.082,.073),Color("e69c42"))
			bake(hinge)
			edge_lamps.append(glow(Vector3(.0,.89,.33),.46,.37,Color(.07,.94,.65,.55),2,column))
			fixtures_bar.append([hinge,sign3])
	elif style in ["roller","canopy","slide"]:
		if style!="canopy":
			leaf(fore,Vector3(0.,h*.5,-.042),w,h,uv,18 if style=="roller" else 0)
		if style=="canopy":
			# The seat stays on its floor-mounted track when the glazed cover
			# retracts into the lintel. No upholstered seat is painted on glass.
			cradle=group("SeatCarriage",Vector3(0.,.028,-.744),perron)
			var chair=mount("arcadeset",Rect2(100,47,358,447),Vector3(0.,.027,.0),1.587,0,Color(.97,.89,1.),-19,cradle)
			chair.name="EmptyChair"
			glow(Vector3(.0,.762,.062),1.686,2.067,Color(.73,.16,1.,.27),-17,cradle)
			block(Vector3(0.,.031,-.15),Vector3(1.183,.067,.654),Color("3e2249"))
			block(Vector3(0.,.046,.188),Vector3(1.061,.024,.033),Color("ee6aff"))
			bake(cradle)
			canopy_panel=effect(Vector3(0.,h*.5,-.042),Vector2(w,h),25,Color(.66,.24,1.,.77),-8,fore)
			canopy_panel.name="TintedGlass"
			leaves.append([canopy_panel,canopy_panel.position,uv])
			block(Vector3(0.,.064,.011),Vector3(w,.102,.097),Color("482045"))
			block(Vector3(0.,.11,.077),Vector3(w*.92,.034,.057),Color("e55afa"))
			bake(fore)
	else:
		for n in 2:
			var half=Rect2(uv.position+Vector2(n*uv.size.x*.5,0.),uv.size*Vector2(.5,1.))
			var pane=leaf(fore,Vector3((n*2.-1.)*w*.25,h*.5,-.035),w*.5+.008,h,half,26 if style=="glass" else 0)
			if style=="glass":
				pane.name="LeftGlass" if n==0 else "RightGlass"
				pane.material_override.set_shader_parameter("flip",n*2.-1.)
	if style=="iris":
		for sign3 in [-1.,1.]:
			var piston=group("Deadbolt",Vector3(sign3*.263,1.46,.011))
			block(Vector3.ZERO,Vector3(.531,.149,.118),Color("293243"))
			block(Vector3(0.,0.,.074),Vector3(.39,.045,.047),Color("eea953"))
			bake(piston)
			bolts.append([piston,sign3])

var fixtures_bar:Array=[]
var bolts:Array=[]
func set_open(value:float,silent:=false)->void:
	var old=phase
	phase=clampf(value,0.,1.)
	var k=phase
	if style=="iris":
		for unit in bolts:
			unit[0].position.x=unit[1]*(.263+smoothstep(0.,.28,k)*(span*.5-.52))
			unit[0].position.y=1.46+unit[1]*smoothstep(.02,.25,k)*.39
		k=smoothstep(.19,.99,k)
	var w=span+.035
	var h=height_m+.046
	match style:
		"hinge":fore.rotation.y=-k*1.454
		"ticket","roller","canopy":
			var t=k if style!="ticket" else smoothstep(0.,.82,k)
			fore.position.y=(height_m+.081)*t*(.295 if style=="ticket" else 1.)
			for bar_set in fixtures_bar:bar_set[0].rotation.y=-bar_set[1]*smoothstep(.17,.95,k)*1.57
			if style=="canopy":
				var clear=maxf(.003,h*(1.-t))
				canopy_panel.mesh.size.y=clear
				canopy_panel.position.y=clear*.5
				canopy_panel.visible=t<.998
				canopy_panel.material_override.set_shader_parameter("trim",1.-t)
				cradle.position.z=-.744-.528*smoothstep(.05,.87,k)
				fore.position.z=-.065*sin(k*PI)
				fore.rotation.x=-.137*sin(k*PI)
				var lower=fore.get_node_or_null("SolidMillwork")
				if lower:lower.visible=k<.93
		"slide":fore.position.x=travel_dir*(span+.184)*k
		_:
			for j in 2:
				var leaf_obj:MeshInstance3D=leaves[j][0]
				var sign3=j*2.-1.
				var base:Vector3=leaves[j][1]
				var end=1.-k
				var uv:Rect2=leaves[j][2]
				leaf_obj.visible=end>.002
				if style=="glass":leaf_obj.material_override.set_shader_parameter("trim",end)
				# Side pockets on a freestanding lift have no background wall.
				# Trim the hidden strip as the corresponding leaf slides inside.
				leaf_obj.mesh.size.x=maxf(.003,(w*.5+.008)*end)
				leaf_obj.position.x=base.x+sign3*w*.25*k
				leaf_obj.material_override.set_shader_parameter("crop",Vector4(uv.position.x+(uv.size.x*k if j==0 else 0.),uv.position.y,maxf(.0001,uv.size.x*end),uv.size.y))
	for l in bloom:l.material_override.set_shader_parameter("appear",k)
	for l in edge_lamps:l.material_override.set_shader_parameter("appear",.34+.66*k)
	if silent:return
	if old<=.001 and phase>.001:
		g.snd(cue,-.6)
		did_open=true
		if style in ["lift","iris","canopy"]:g.snd("hiss",-3.)
	if style=="ticket" and ((old<.34 and phase>=.34) or (old>.51 and phase<=.51)):
		g.snd("bar",-2.8 if phase>old else -4.4)
	if old>=.995 and phase<.995:
		g.snd("shutter" if style=="roller" else ("glass" if style=="hinge" else "door"),-4.)
	if old<.999 and phase>=.999:g.snd("catch",-2.6)
	if old>.001 and phase<=.001:
		did_close=true
		g.snd("lockbig" if style in ["iris","roller","lift"] else "lock")
		if style=="ticket":g.snd("chime",-3.8)

func advance(dt:float)->void:
	super.advance(dt)
	sensor.material_override.set_shader_parameter("appear",(.46+.24*sin(time*3.88)) if phase<.04 else 1.)


func foyer(opening:float)->void:
	# Fixed glass returns, kiosks and wall screens belong to the vestibule.
	# The central clear lane leads all the way to the recessed corridor.
	var vestibule=group("Reception",Vector3.ZERO,perron)
	var wing=(opening-span)*.5
	for side in [-1.,1.]:
		var x=side*(span+wing)*.5
		var light=effect(Vector3(x,height_m*.5,-.069),Vector2(wing+.01,height_m+.01),26,Color.WHITE,-10,vestibule)
		light.material_override.set_shader_parameter("flip",side)
		light.name="FixedWest" if side<0. else "FixedEast"
		block(Vector3(side*opening*.5,height_m*.5,.008),Vector3(.082,height_m,.176),Color("19303d"))
		block(Vector3(x,.059,.061),Vector3(wing,.106,.118),Color("27454a"))
		block(Vector3(x,height_m-.023,.038),Vector3(wing,.087,.145),DARK)
		var desk=side*(opening*.5-.45)
		block(Vector3(desk,.496,-1.027),Vector3(.659,.962,.508),Color("17333b"))
		block(Vector3(desk,.519,-.757),Vector3(.566,.751,.046),Color("0c232d"))
		block(Vector3(desk,.98,-1.018),Vector3(.747,.065,.644),Color("3b6965"))
		block(Vector3(desk,.935,-.701),Vector3(.647,.025,.038),Color("66cdaf"))
		block(Vector3(desk,1.164,-1.023),Vector3(.076,.319,.094),METAL)
		block(Vector3(desk,1.401,-1.021),Vector3(.661,.459,.113),DARK)
		var region=Rect2(1429.,448.,30.,23.) if side<0. else Rect2(1308.,436.,39.,22.)
		var dims:Vector2=art.tex(base_image).get_size()
		var screen=plate(base_image,Vector3(desk,1.401,-.959),Vector2(.583,.379),Rect2(region.position/dims,region.size/dims),12,Color(.87,.98,1.),-25,vestibule)
		screen.name="WestScreen" if side<0. else "EastScreen"
		glow(Vector3(desk,1.41,-.864),1.183,.832,Color(.07,.86,.89,.325),-23,vestibule)
		for j in 3:
			block(Vector3(desk,.165+.109*j,-.723),Vector3(.41,.02,.025),Color("203f43"))
		block(Vector3(desk,height_m-.077,-.747),Vector3(.73,.057,.24),Color("abffee"))
	block(Vector3(0.,height_m-.055,-.18),Vector3(opening*.92,.032,.073),Color("52d5be"))
	bake(vestibule)


func sunset_landing()->void:
	# Keep the exterior view and balcony rail stationary when the door swings.
	# The balcony floor extends a little beyond the swept volume of the leaf.
	var sunset=group("Balcony",Vector3.ZERO,perron)
	block(Vector3(.0,-.063,-1.942),Vector3(span+.21,.119,.494),Color("4b353b"))
	for x in [-.794,-.307,.304,.791]:
		block(Vector3(x,.576,-2.063),Vector3(.051,1.186,.081),Color("533038"))
		block(Vector3(x-.017,.58,-2.011),Vector3(.012,1.153,.018),Color("b67355"))
	for h in [.217,.819,1.183]:
		block(Vector3(0.,h,-2.063),Vector3(span+1.89,.062,.086),Color("3c2431"))
		block(Vector3(0.,h+.031,-2.052),Vector3(span+1.91,.019,.096),Color("ffb460"))
	glow(Vector3(.0,2.821,-2.526),3.184,4.524,Color(1.,.39,.18,.33),-51,sunset)
	bake(sunset)

func door_pull(x:float,low:float,high:float)->void:
	bar(Vector3(x,low,.163),Vector3(x,high,.163),.064,Color("784932"))
	bar(Vector3(x-.019,low,.199),Vector3(x-.019,high,.199),.013,Color("f7c480"))
