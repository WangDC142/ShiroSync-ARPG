extends "res://afterrain/world/workshop.gd"

const TOWERS=[Rect2(8,16,594,739),Rect2(679,0,480,755),Rect2(1206,38,790,718)]
const LEFT_TRACK=Color("122839")
const EVENING=Color("504057")
var warm:=false
var glints:Array=[]
var signals:Array=[]
var trains:Array=[]
var speeders:Array=[]
var haze:Array=[]
var center:=0.
var express:=Vector4.ZERO
var wheel
var cabins:Array=[]
var seabirds:Array=[]
var ferry
var harbor_origin:=0.

func build(setpiece)->void:
	start(setpiece)
	center=s.stage_width*.5
	warm=scene in ["laundry","return"]
	if scene not in ["home","office","platform","laundry","roof","street","return"]:return
	var focal:float={"home":3.18,"office":3.43,"platform":2.82,"laundry":3.58,"roof":3.13,"street":5.15,"return":5.15}[scene]
	var sky_shift:float={"home":-10.,"office":7.8,"platform":-1.4,"laundry":12.7,"roof":-2.7,"street":-.5,"return":6.1}[scene]
	var distance=-43.
	var sky_y=3.24+(focal-3.24)*(16.-distance)/16.+2.76
	if scene=="laundry":sky_y-=1.91
	var sky_w=79. if scene in ["street","return","roof","platform"] else 65.
	var tone=Color(.89,.96,1.) if not warm else Color(1.,.98,.92)
	if scene=="office":tone=Color(.76,.87,1.)
	if scene=="roof":tone=Color(.85,.84,1.03)
	var backdrop="peach" if warm else ("narrows" if scene in ["office","platform","street"] else "tidal")
	if scene=="office":sky_shift=10.
	if scene=="platform":sky_shift=-7.4
	if scene=="roof":
		# The high roof catches the last strip of violet before sunrise.
		backdrop="rooftop"
		sky_y=4.57
		sky_w=82.
		plate(backdrop,Vector3(center,sky_y,distance),Vector2(sky_w,sky_w*.314),Rect2(.229,.013,.646,.54),1,tone,-115)
	else:
		var vista=plate(backdrop,Vector3(center+sky_shift,sky_y,distance),Vector2(sky_w,sky_w/2.65),Rect2(0,0,1,1),1,tone,-115)
		if backdrop=="tidal":vista.material_override.set_shader_parameter("waterline",.642)
		if backdrop=="peach":vista.material_override.set_shader_parameter("waterline",.674)
		if scene=="laundry":
			# The side door looks farther left than the main panes. Continue
			# the western bank across its full sight line without a second sun.
			var bank=plate(backdrop,Vector3(center+sky_shift-.647*sky_w,sky_y,distance-.012),Vector2(sky_w*.295,sky_w/2.65),Rect2(0.,0.,.295,1.),1,tone,-116)
			bank.name="WesternBank"
			bank.material_override.set_shader_parameter("flip",-1.)
			bank.material_override.set_shader_parameter("waterline",.674)
	var r=RandomNumberGenerator.new()
	r.seed=17963+scene.hash()
	# The far blocks are wide, low-contrast and intentionally irregular.
	var count=15 if scene=="street" else 10
	var start_x=center-(count-1)*4.
	var far_tint=Color(.68,.77,.86) if not warm else Color(.82,.69,.82)
	for i in count:
		var which=r.randi_range(0,2)
		var h=r.randf_range(8.,14.)
		var x=start_x+i*8.+r.randf_range(-1.3,1.3)
		var top=r.randf_range(-2.,1.26) if scene in ["office","home","roof","platform"] else r.randf_range(1.16,5.8)
		if scene in ["laundry","return"]:top-=2.16
		if scene=="roof":top+=.4
		var z=-25.+r.randf_range(-3.1,2.6)
		tower(which,x,top,z,h,far_tint,-107,i%2==1)
		if i%2==0:
			var cloud=effect(Vector3(x,2.14,-21.),Vector2(19.,5.7),5,Color(.93,.59,.52,.45) if warm else Color(.21,.69,.8,.38),-105)
			haze.append([cloud,x,i*.9])
	# A separate express viaduct passes behind the near apartment blocks.
	if scene in ["roof","office","platform","street","return"]:
		var distant_y=2.47 if scene=="office" else 3.34 if scene=="roof" else 2.83 if scene=="platform" else 6.24
		track(0.,distant_y,-18.42,.64,1,6.8,19.2,3.1,5,-103)
	var locations=[]
	match scene:
		"home":locations=[[-2.3,4.18,0,7.1,-9.7],[3.71,2.47,1,6.18,-9.2],[16.61,3.33,2,6.1,-9.71],[20.9,4.35,0,7.1,-6.6]]
		"office":locations=[[-1.4,3.49,2,7.68,-10.4],[3.71,3.31,1,8.3,-8.95],[10.3,.13,0,5.9,-12.6],[18.28,2.93,0,7.9,-12.1],[22.,5.03,1,7.3,-8.8]]
		"laundry":locations=[[.58,4.17,0,6.7,-9.9],[6.66,3.39,1,6.97,-10.7],[12.3,1.26,2,5.5,-12.6],[19.,3.5,0,7.1,-8.67],[23.8,4.9,1,7.12,-10.3]]
		"platform":locations=[[-2.11,5.61,1,7.61,-8.95],[2.61,2.4,0,6.04,-10.9],[9.91,.83,2,5.14,-13.2],[18.7,2.07,1,8.06,-11.27],[23.,4.57,0,8.31,-9.5],[28.,3.9,1,7.9,-10.8]]
		"roof":locations=[[-2.8,2.16,2,8.51,-11.1],[5.06,1.67,0,6.83,-12.6],[12.,.52,1,7.1,-9.7],[19.1,1.97,0,7.6,-10.1],[25.,3.45,1,7.4,-8.4]]
		_:locations=[[14.,5.1,1,7.5,-9.5],[22.,5.74,0,7.5,-9.9],[34.5,5.1,1,6.,-11.]]
	var n=0
	for row in locations:
		var tint=Color(.65,.78,.84) if not warm else Color(1.,.84,.86)
		tower(row[2],row[0],row[1],row[4],row[3],tint,-99,n%2!=0)
		n+=1
	match scene:
		"home":track(1.,1.52,-6.37,1.02,-1,7.85,16.53,2.64,5,-88)
		"laundry":track(2.,1.92,-7.77,.83,1,5.92,19.7,3.19,4,-88)
		"platform":track(3.,.33,-4.37,1.46,-1,10.01,13.7,1.82,6,-88)
		"office":track(4.,.55,-6.39,1.06,-1,7.46,16.8,7.73,5,-88)
		"roof":track(5.,-.12,-6.9,.92,-1,8.1,14.6,1.32,5,-88)
	if not warm:
		effect(Vector3(center,4.02,-3.25),Vector2(70.,14.1),13,Color(.46,.82,.94,.36),-82)
		var fog_color=Color(.09,.47,.64,.22)
		for i in 6:
			var x=center-22.+8.8*i
			var mist=effect(Vector3(x,1.45,-4.15),Vector2(14.,3.51),5,fog_color,-84)
			haze.append([mist,x,i*.88])
	# Distant navigational lights are mounted to their moving vehicles.
	for i in 4:
		var h=r.randf_range(3.3,5.24)
		var group3=group("HarborShuttle",Vector3(0.,h,-16.+r.randf_range(-1.3,1.4)))
		var vehicle=mount("street_taxi",Rect2(Vector2.ZERO,art.tex("street_taxi").get_size()),Vector3.ZERO,.157+r.randf_range(.0,.104),0,Color(.52,.59,.77),-101,group3)
		var dir=1. if i%2==1 else -1.
		vehicle.material_override.set_shader_parameter("flip",dir)
		glow(Vector3(.38*dir,.153,.05),.8,.29,Color(.99,.89,.70,.82),-100,group3)
		glow(Vector3(-.39*dir,.136,.05),.62,.26,Color(.99,.22,.06,.76),-100,group3)
		speeders.append([group3,r.randf_range(2.1,4.8)*dir,i*14.8,h])
	bake()
	if scene=="office":observation_wheel(Vector3(12.95,3.84,-16.71),1.84)
	if scene=="platform":observation_wheel(Vector3(19.57,3.37,-19.91),1.99)
	if scene in ["laundry","return","roof"]:flock()
	if scene=="home":night_boat()

func tower(which:int,x:float,top:float,z:float,h:float,tone:Color,priority:int,mirror:bool)->void:
	var card=mount("islets",TOWERS[which],Vector3(x,top-h,z),h,2,tone,priority)
	if mirror:card.material_override.set_shader_parameter("flip",-1.)
	var w:float=card.mesh.size.x
	if which==1:
		var p=Vector3(x+(.342 if not mirror else -.342)*w,top-.028*h,z+.04)
		signal_lamp(p,.6,Color(.99,.13,.19,.92),priority+1)
	if which!=2 and z> -18.:
		var y=top-(.32 if which==1 else .41)*h
		var at=Vector3(x+(.19 if which==1 else -.24)*w,y,z+.08)
		var flare=glow(at,w*.62,h*.36,Color(.99,.62,.24,.28),priority+1)
		glints.append([flare,x*.71])

func signal_lamp(p:Vector3,scale_v:float,col:Color,rank:int)->void:
	var lens=glow(p,scale_v,scale_v,col,rank)
	signals.append([lens,p.x*1.78+p.y*.31])

func track(id:float,y:float,z:float,h:float,dir:int,speed:float,period:float,offset:float,count:int,rank:int)->void:
	var c=EVENING if warm else LEFT_TRACK
	if z< -14.:c=Color("3e5370") if scene=="roof" else Color("254156")
	var width=97.
	var a=center-width*.5
	var girder=h*.19
	var sy=y-.037
	block(Vector3(center,sy-girder*.5,z),Vector3(width,girder,h*.73),c)
	block(Vector3(center,sy,z+.38*h),Vector3(width,h*.049,.086),Color("756768") if warm else Color("456278"))
	block(Vector3(center,sy-.18*h,z+.4*h),Vector3(width,h*.036,.061),Color("262334") if warm else Color("0b1729"))
	for j in range(12):
		var x=a+j*8.62+id*2.1
		block(Vector3(x,sy-4.,z),Vector3(.46*h,7.77,.42*h),c)
		block(Vector3(x,sy-.29*h,z),Vector3(h*1.6,.23*h,h*.56),c)
		block(Vector3(x-.164*h,sy-3.8,z+.216*h),Vector3(.054*h,7.22,.036),c.lightened(.13))
		block(Vector3(x,sy-.513*h,z),Vector3(.56*h,.126*h,.51*h),c.lightened(.081))
		for panel_index in 4:
			var rx=x+(panel_index-1.5)*2.13
			block(Vector3(rx,sy-.036*h,z+.421*h),Vector3(1.93,.025,.036),c.lightened(.21))
			for m in [-.97,.97]:
				block(Vector3(rx+m,sy+.27*h,z-.25*h),Vector3(.025,.55*h,.033),c)
		if z< -14.:
			bar(Vector3(x-4.29,sy+.537*h,z-.25*h),Vector3(x+4.29,sy+.537*h,z-.25*h),.026,c)
		for side in [-1.,1.]:bar(Vector3(x,sy-1.47*h,z),Vector3(x+side*1.14*h,sy-.14*h,z),.194*h,c)
		for k in 3:
			var p=Vector3(x+k*2.84,sy-.089*h,z+.48*h)
			block(p,Vector3(h*.13,h*.047,.077),Color("ef9c65"))
			if z> -10.:glow(p+Vector3.BACK*.05,h*.63,h*.35,Color(1.,.43,.17,.62),rank+1)
	var train=group("UpLocal" if dir>0 else "AirportExpress",Vector3(center,y,z))
	var pitch=h*3.447
	for j in count:
		var tint=Color(.82,.75,.76) if warm else (Color(.59,.67,.75) if z< -10. else Color(.82,.9,.95))
		var car=mount("local",Rect2(9,71,2153,615),Vector3(-dir*j*pitch,-h*.046,.0),h,2,tint,rank,train)
		car.name="Car%02d"%j
		car.material_override.set_shader_parameter("mist",.45 if z< -14. else .134 if warm else .088)
		if j==0:
			glow(Vector3(dir*pitch*.461,h*.644,.071),1.27*h,.59*h,Color(1.,.78,.43,.61),rank+1,train)
			glow(Vector3(dir*pitch*.46,h*.65,.083),h*.39,h*.3,Color(1.,.89,.73,.92),rank+1,train)
		if j==count-1:glow(Vector3(-dir*(j+.45)*pitch,h*.55,.07),h*.57,h*.29,Color(1.,.13,.05,.73),rank+1,train)
	var extent=21. if s.stage_width<30 else 36.
	trains.append({"rig":train,"dir":dir,"speed":speed,"span":period,"offset":offset,"dist":extent,"z":z,"y":y,"last":-1,"len":count*pitch,"nose":pitch*.46})

func advance(dt:float)->void:
	super.advance(dt)
	update_harbor()
	for arr in haze:arr[0].position.x=arr[1]+sin(time*.088+arr[2])*2.64
	for arr in glints:arr[0].material_override.set_shader_parameter("appear",.71+.26*sin(time*1.4+arr[1]))
	for arr in signals:arr[0].material_override.set_shader_parameter("appear",.19+.8*pow(maxf(0.,cos(time*2.51+arr[1])),7.))
	for unit in trains:
		var absolute:float=time+unit.offset
		var t=fposmod(absolute,unit.span)
		var head:float=-unit.dist+t*unit.speed
		unit.rig.position.x=center+head*unit.dir
		unit.rig.position.y=unit.y+.009*sin(t*17.)
		unit.rig.visible=head<unit.dist+unit.len
		if unit.z> -14.:
			express=Vector4(unit.rig.position.x+unit.dir*unit.nose,unit.len,unit.nose/.46,unit.dir)
		var cycle=floori(absolute/unit.span)
		if head> -12. and head<8. and cycle!=unit.last:
			unit.last=cycle
			var volume=-5. if scene in ["home","office","laundry"] else -.5
			if unit.z> -14.:g.snd("train",volume)
			elif scene in ["street","platform","roof"]:g.snd("tram",volume-2.)
	for unit in speeders:
		unit[0].position.x=center+fposmod(unit[2]+time*unit[1],62.)-31.
		unit[0].position.y=unit[3]+.14*sin(time*.86+unit[2])


func observation_wheel(p:Vector3,radius:float)->void:
	var frame=group("HarborWheel",p)
	var steel=Color("345d75")
	var bronzed=Color("ab866d")
	var trim=Color("c6a690")
	for k in [-1.,1.]:
		bar(Vector3(k*1.32,-3.41,-.07),Vector3(.0,.0,-.07),.118,steel)
		bar(Vector3(k*.87,-3.41,.11),Vector3(.0,.0,.11),.052,Color("6990a0"))
	block(Vector3(0.,-.021,.048),Vector3(.34,.37,.23),steel)
	bake(frame)
	wheel=group("Rim",Vector3.ZERO,frame)
	for i in 48:
		var a=i*TAU/48.
		var b=(i+1)*TAU/48.
		var v=Vector3(cos(a),sin(a),.0)
		var w=Vector3(cos(b),sin(b),.0)
		bar(v*radius,w*radius,.028,trim)
		bar(v*radius*.907,w*radius*.907,.018,bronzed)
		bar(v*radius,w*(radius*.91),.018,steel)
		if i%3==0:
			bar(Vector3.ZERO,v*radius,.019,steel.lightened(.14))
			block(v*radius,Vector3(.088,.088,.084),Color("ffe5b4"))
	bake(wheel)
	for i in 16:
		var angle=TAU*i/16.
		var car=group("Gondola",Vector3(cos(angle),sin(angle),0.)*radius,wheel)
		block(Vector3(0.,-.099,.062),Vector3(.029,.17,.029),steel)
		block(Vector3(0.,-.193,.072),Vector3(.196,.146,.103),Color("785e67"))
		block(Vector3(0.,-.178,.131),Vector3(.145,.058,.026),Color("fec995"))
		bake(car)
		cabins.append(car)
		if i%2==0:glow(Vector3(0.,-.17,.16),.53,.4,Color(1.,.63,.32,.41),-104,car)
	glow(Vector3(0.,.0,.23),.75,.75,Color(1.,.68,.35,.75),-103,frame)

func flock()->void:
	var feather=Color("774559") if warm else Color("364069")
	for j in 5:
		var bird=group("Swift",Vector3.ZERO)
		bar(Vector3(-.058,.0,.0),Vector3(.079,.0,.0),.026,feather)
		bake(bird)
		var wings=[]
		for k in [-1.,1.]:
			var tip=group("Pinion",Vector3(.0,.0,k*.012),bird)
			bar(Vector3.ZERO,Vector3(-.038,.074,k*.118),.026,feather)
			bar(Vector3(-.038,.074,k*.118),Vector3(-.12,.088,k*.221),.016,feather)
			bake(tip)
			wings.append(tip)
		seabirds.append([bird,wings,j*.709])
	harbor_origin=11.56 if scene=="laundry" else 13.55

func night_boat()->void:
	ferry=group("LastFerry",Vector3(center,2.05,-34.))
	var hull=Color("193b4f")
	block(Vector3.ZERO,Vector3(1.56,.12,.32),hull)
	block(Vector3(.13,.115,.0),Vector3(1.01,.141,.31),Color("436175"))
	block(Vector3(-.27,.244,.0),Vector3(.26,.136,.33),hull)
	block(Vector3(-.252,.372,.0),Vector3(.027,.19,.042),hull)
	block(Vector3(-.26,.482,.0),Vector3(.043,.048,.042),Color("f78652"))
	for j in 6:
		block(Vector3(-.27+.163*j,.119,.169),Vector3(.095,.071,.024),Color("ffcb81"))
	bake(ferry)
	glow(Vector3(-.82,.07,.178),.57,.41,Color(1.,.75,.37,.94),-109,ferry)
	glow(Vector3(.19,-.129,.12),1.46,.22,Color(1.,.81,.44,.51),-109,ferry)
	for j in 3:
		var foam=effect(Vector3(.96+j*.57,-.066,.0),Vector2(1.2,.073),5,Color(.58,.89,1.,.72-j*.17),-109,ferry)
		foam.rotation.z=-.014

func update_harbor()->void:
	if wheel:
		wheel.rotation.z=.172+time*.123
		for i in cabins.size():
			cabins[i].rotation.z=-wheel.rotation.z+.046*sin(time*1.69+i*2.34)
	if ferry:
		ferry.position.x=center+12.-fposmod(time*1.062+6.1,29.)
		ferry.position.y=1.94+.021*sin(time*2.48)
		ferry.rotation.z=.012*sin(time*2.42)
	for i in seabirds.size():
		var bird=seabirds[i]
		var loc=bird[2]
		var elapsed=fposmod(time+3.34,19.71)
		var x=harbor_origin-17.31+elapsed*3.41-(i%3)*.97
		var z=-13.1-i*.93+sin(loc+.48*time)*.51
		var y=4.93-.212*absf(i-2.)+.251*sin(.686*time+loc)
		if scene=="return":y+=1.7
		bird[0].position=Vector3(x,y,z)
		bird[0].rotation.z=-.062+.091*sin(time*2.11+loc)
		bird[0].rotation.y=.82+.12*sin(.647*time+loc)
		var stroke=.817*sin(time*(9.44+.27*i)+loc)*(.66+.34*sin(time*2.7+loc))
		bird[1][0].rotation.x=stroke
		bird[1][1].rotation.x=-stroke
