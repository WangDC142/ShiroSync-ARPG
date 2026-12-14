extends "res://afterrain/world/relief.gd"

# The three industrial sets share a language of copper pipe runs, equipment
# feet and grouped cable trays. The combat lane is always kept clear.
const MART="market"
const LAB="reservoir"
const WELL="spillway"
const GREEN=Color("395756")
const RUST=Color("915137")
const DEEP=Color("121a2a")
const RAIN=Color(.66,.75,.83)
const PURPLE=Color(.71,.67,.86)
const DARK=Color(.54,.56,.69)
var suspension:=[]
var pump_lights:=[]
var jets:Array=[]
var bubbles:Array=[]

func construct()->void:
	match scene:
		"market":arcade_pumps()
		"shaft":turbines()
		"core":vat()

func arcade_pumps()->void:
	section("PumpingHall",0)
	# Original elevation uses its own 960 x 540 paint coordinates.
	niche(MART,Rect2(211,251,500,243),1.876,STEEL,Color(.64,.51,.63),STEEL,Color(.6,.56,.61))
	clean(MART,Rect2(300,170,377,71),Color(.85,.66,.68),SHUTTER)
	clean(MART,Rect2(142,318,64,166),Color(.71,.61,.68))
	clean(MART,Rect2(730,314,66,152),Color(.79,.65,.69))
	for i in 8:
		var x=5.765+1.646*i
		pipe(Vector3(x,.117,-1.627),Vector3(x,4.176,-1.627),.054 if i%2 else .123,DEEP,GREEN if i%3 else RUST)
	for h in [.826,2.987,3.454]:
		pipe(Vector3(5.435,h,-1.376),Vector3(17.59,h,-1.376),.043,DEEP,RUST)
	section("ThreeFeeders",1)
	for i in 3:
		var x=9.012+3.131*i
		var z=-.713+.24*(i%2)
		for side in [-1.,1.]:
			var px=x+.638*side
			pipe(Vector3(px,.12,z-.478),Vector3(px,3.314,z-.478),.061,DEEP,RUST)
			pipe(Vector3(px,3.314,z-.478),Vector3(x,3.314,z-.478),.061,DEEP,RUST)
		pipe(Vector3(x+.294,1.686,z-.407),Vector3(x+.294,4.381,z-.407),.251,DEEP,Color("507467"))
		solid("joinery",STEEL,x,.101,2.011,.44,-1.54,z+.075,Color(.7,.68,.72))
		# A deep cast body and a flange carry the painted face of each pump.
		# The pressure line bends back to a common rail behind all three.
		pipe(Vector3(x,1.466,-1.517),Vector3(x,1.466,z-.089),.778,Color("152330"),Color("4b6e5d"))
		for h in [3.044,3.878]:
			pipe(Vector3(x+.295,h-.047,z-.407),Vector3(x+.295,h+.047,z-.407),.278,DEEP,RUST,false)
		var enamel:Color=[Color(.84,.73,.68),Color(.91,.71,.65),Color(.78,.73,.77)][i]
		industrial("Pump",x,.49,z,2.463,enamel)
		if i!=1:
			pipe(Vector3(x-.442,2.084,z-.156),Vector3(x-.442,2.605,z-.156),.039,DEEP,RUST)
			gauge(Vector3(x-.442,2.697,z-.119),.167,(-.574 if i==0 else .698))
		else:
			for step in 3:
				var px=x-1.18+.138*step
				cable(Vector3(px,3.944,-.869),Vector3(x+.273,3.933,-.864),.513+.282*step,.027,Color("161927"))
				bar(Vector3(px,3.955,-.862),Vector3(px,4.238,-.862),.033,EDGE)
		# Hub follows the cast boss on the front face of the pump.
		var valve=industrial("HandWheel",x+.02,1.018,z+.098,.649,Color(.91,.67,.57))
		rotation_nodes.append([valve,(-1. if i==1 else 1.)*(.18+i*.043)])
		pipe(Vector3(x+.025,1.325,z-.27),Vector3(x+.025,1.325,z+.163),.064,DEEP,RUST)
		bounce(x,1.737,z+.091,2.86,2.47,Color(1.,.33,.053,.18))
		contact(x,.003,z,3.71,1.53,.89)
		lamp(x+.349,3.327,z+.036,.687)
		bar(Vector3(x+.351,3.875,z),Vector3(x+.351,4.261,z),.027,IRON)
		for k in 2:
			var y=1.531+.61*k
			pipe(Vector3(x-1.409,y,-.946),Vector3(x-.474,y,-.946),.076,DEEP,RUST)
			pipe(Vector3(x-1.422,y-.074,-.946),Vector3(x-1.422,y+.074,-.946),.119,DEEP,Color("ae794d"),false)
			pipe(Vector3(x-.912,y,-.946),Vector3(x-.826,y,-.946),.099,DEEP,Color("955c40"),false)
	section("MonitorBank",2)
	# Backboards, worn casings, independent diagnostic glass and LEDs.
	for i in 3:
		var x=9.176+3.038*i
		var z=.238+.136*(i%2)
		var src=Rect2(312+i*123,182,108,45)
		solid("joinery",SHUTTER,x,4.424,3.014,1.053,-.184,z,Color(.74,.63,.72),STEEL,DARK)
		var panel=crt(MART,src,x,4.526,2.723,.84,z+.016)
		panel.material_override.set_shader_parameter("ink",Color(.92,.83,.93))
		for k in 3:
			block(Vector3(x+.931+k*.128,4.486,z+.016),Vector3(.076,.022,.016),Color("db704b") if i==1 else Color("62c3cb"))
		bounce(x,4.987,z+.066,3.245,1.449,Color(.08,.89,.89,.14) if i!=1 else Color(1.,.14,.083,.15))
	section("PosterPiers",3)
	for x in [5.282,17.727]:
		solid("joinery",STEEL,x,.0,.373,4.396,-.233,.391,RAIN,STEEL,RAIN)
		for h in [.182,1.709,3.194,4.102]:
			block(Vector3(x,h,.214),Vector3(.484,.129,.552),Color("31323c"))
			for side in [-1.,1.]:block(Vector3(x+side*.155,h,.511),Vector3(.04,.04,.037),Color("97623e"))
		industrial("Cutoff",x,1.625,.59,.732,Color(.79,.67,.74))
		contact(x,.001,.4,1.415,.851)
	for rect in [Rect2(144,327,23,39),Rect2(147,371,19,28),Rect2(168,350,29,53),Rect2(144,401,50,36),Rect2(737,332,53,46),Rect2(737,396,22,36),Rect2(767,379,21,33)]:
		trace(MART,rect,.098+.016*sin(rect.position.x),Color(.91,.82,.84),TIMBER,-.025)
	for x in [7.61,10.724,13.881]:
		pipe(Vector3(x,.065,-.946),Vector3(x,3.211,-.946),.096,DEEP,RUST)
		pipe(Vector3(x,3.17,-.946),Vector3(x,3.17,-1.896),.105,DEEP,RUST)
		for h in [.314,2.784]:
			block(Vector3(x,h,-1.34),Vector3(.125,.103,.761),IRON)
			pipe(Vector3(x,h-.041,-.946),Vector3(x,h+.041,-.946),.123,DEEP,EDGE,false)
	for x in [6.971,16.393]:
		pipe(Vector3(x,.127,.064),Vector3(x,2.676,.064),.077,DEEP,RUST)
		pipe(Vector3(x,2.676,.064),Vector3(x,2.676,-1.421),.076,DEEP,RUST)
		pipe(Vector3(x,2.676,-1.421),Vector3(x,3.451,-1.421),.079,DEEP,RUST)
		pipe(Vector3(x,1.611,.064),Vector3(x,1.715,.064),.124,DEEP,RUST,false)
		pipe(Vector3(x,1.884,.023),Vector3(x,1.884,.258),.049,DEEP,Color("99543e"))
		industrial("HandWheel",x,1.653,.232,.467,Color(.91,.76,.69))
	for x in [4.366,5.882,17.136,19.17]:
		var y=3.943 if x<13. else 3.823
		bar(Vector3(x,y+.648,.816),Vector3(x,y-.03,.816),.022,IRON)
		hang("lantern",x,y,.817,.882,.077,1.73+.06*x,Color(.91,.85,.78))
	section("SafetyRail",4)
	solid("joinery",STEEL,11.76,.027,10.492,.371,-.072,.602,Color(.71,.67,.77))
	for j in 14:
		var x=6.72+j*.778
		pipe(Vector3(x,.357,.621),Vector3(x,1.332,.621),.021,DEEP,Color("b57749"),false)
		if j%3==0:block(Vector3(x,.389,.611),Vector3(.095,.126,.141),Color("77584a"))
	for h in [.809,1.313]:
		pipe(Vector3(6.699,h,.621),Vector3(16.946,h,.621),.044,Color("2e2028"),Color("ad7346"))
	section("SalvageLine",5)
	for x in [6.136,11.465,16.836]:
		var crate=fitting("crate",x,.012,1.056,.983,Color(.63,.64,.71))
		contact(x,.0,1.071,1.473,.761)
		reflect_prop(crate,.212)
	var drum=industrial("Spool",13.771,-.004,1.312,.862,Color(.76,.72,.81))
	contact(13.79,0.,1.338,1.45,.852)
	reflect_prop(drum,.271)
	industrial("Luggage",6.884,.0,1.25,.531,Color(.82,.72,.72))
	contact(6.873,.0,1.258,.931,.589)


func turbines()->void:
	# Gallery background sits deeper than normal rooms. Coordinates use its
	# own baseline and transfer the two painted rotors to separate shafts.
	section("Pit",0)
	for cell in [Rect2(344,246,380,334),Rect2(1395,244,360,336),Rect2(919,410,391,387),Rect2(730,245,192,531),Rect2(253,129,1487,93),Rect2(1323,139,54,383)]:
		open(WELL,cell)
	var aft=-6.95
	fascia("joinery",STEEL,18.,-8.364,46.,18.,aft,Color(.48,.67,.73))
	for i in 21:
		var x=-1.811+2.021*i
		var rad=.05 if i%3 else .268
		pipe(Vector3(x,-6.68,-6.093),Vector3(x,6.958,-6.093),rad,Color("081e2c"),Color("18424b"))
		for k in 2:
			block(Vector3(x,.09+k*3.29,-6.113),Vector3(.461,.153,.532),Color("173746"))
	for y in [-2.6,-.188,1.171,3.651]:
		pipe(Vector3(-1.91,y,-5.644),Vector3(39.652,y,-5.644),.061,DEEP,Color("386464"))
	section("TurbineCases",1)
	for i in 2:
		var x:float=[8.281,31.003][i]
		var z:float=[-3.729,-3.143][i]
		var px=538. if i==0 else 1574.
		var r=173. if i==0 else 161.
		var y=1.594
		var diameter=6.372 if i==0 else 6.129
		var scale_xy=1.074
		var casing=rotary("Volute",WELL,Rect2(px-r,415.-r,2.*r,2.*r),Vector3(x,y,z),diameter,.0,Color(.67,.78,.87))
		casing.scale.x=scale_xy
		var rs=r*.798
		var rotor=rotary("Impeller",WELL,Rect2(px-rs,416.-rs,2.*rs,2.*rs),Vector3(x,y,z+.112),diameter*.809,.746 if i==0 else -.635,Color(.74,.79,.88))
		var boss=rotary("Axle",WELL,Rect2(px-30.,386.,60.,60.),Vector3(x,y,z+.278),diameter*.179,.0,Color(.73,.8,.91))
		# Static rings and long projecting tie rods. No rotation of the brickwork.
		for j in 28:
			var q=TAU*j/28.
			var angle2=TAU*(j+1)/28.
			var a=Vector3(cos(q)*diameter*.495*scale_xy,sin(q)*diameter*.495,.124)
			var b=Vector3(cos(angle2)*diameter*.495*scale_xy,sin(angle2)*diameter*.495,.124)
			var c=Vector3(x,y,z)
			bar(c+a,c+b,.113,Color("273c43"),.246)
			if j%2==0:
				block(c+a+Vector3.BACK*.188,Vector3(.099,.099,.194),Color("80583d"))
				bar(c+a,c+a+Vector3.FORWARD*1.419,.174,Color("1a3341"))
		for side in [-1.,1.]:
			var post=x+side*3.55
			pipe(Vector3(post,-4.,z-.234),Vector3(post,4.992,z-.234),.139,DEEP,GREEN)
		glow(Vector3(x,y,z+.311),5.142,4.599,Color(.98,.43,.12,.119),1,part)
		pipe(Vector3(x,-.226,z+.115),Vector3(x,1.571,z+.115),.019,DEEP,GREEN,false)
	section("Outflow",2)
	var mouth=Vector3(22.976,.163,-2.298)
	pipe(Vector3(15.981,.161,-3.694),Vector3(22.963,.161,-3.697),.972,Color("092333"),Color("207474"))
	pipe(Vector3(22.963,.161,-3.697),mouth,1.181,Color("11353a"),GREEN)
	var opening=rotary("Outlet",WELL,Rect2(1129,426,141,146),mouth+Vector3.BACK*.01,2.64,.0,Color(.8,.92,.98))
	for i in 4:
		var x=mouth.x-.72+.514*i
		var center=Vector3(x,-2.456,mouth.z+.133+.102*i)
		var water=effect(center,Vector2(1.087,5.673),7,Color(.29,.83,.854,.76),-5+i,part)
		water.rotation.z=-.064+.023*i
		jets.append(water)
	for i in 13:
		var p=Vector3(mouth.x+.831*sin(i*4.79),-.147,mouth.z+.564)
		var q=glow(p,.053+.066*sin(i)*sin(i),.14,Color(.61,1.,1.,.66),1,part)
		suspension.append([q,p,i])
	for i in 3:
		var fog=effect(Vector3(mouth.x,-1.034-i*1.234,-1.248),Vector2(3.871+i,1.821),5,Color(.41,.84,.91,.23),0,part)
		setpiece.verticals.append([fog,mouth.x,fog.position.y,i*147.])
	section("UpperGallery",2)
	for i in 2:
		var a=1.923 if i==0 else 26.506
		var b=25.656 if i==0 else 34.827
		var span=b-a
		var center=(a+b)*.5
		solid("joinery",STEEL,center,5.388,span,.239,-4.733,-2.748,Color(.52,.68,.77))
		var fences=ceili(span/1.368)
		for j in range(fences+1):
			var x=lerpf(a,b,float(j)/fences)
			bar(Vector3(x,5.618,-2.758),Vector3(x,6.653,-2.758),.049,Color("764838"))
			block(Vector3(x,5.654,-2.729),Vector3(.12,.133,.141),Color("5b453b"))
		for y in [5.841,6.27,6.617]:
			bar(Vector3(a,y,-2.728),Vector3(b,y,-2.728),.046,Color("a76741"))
	for x in [25.79,26.411]:
		pipe(Vector3(x,-1.223,-2.579),Vector3(x,6.644,-2.579),.042,DEEP,RUST)
	for j in 20:
		bar(Vector3(25.799,6.583-j*.39,-2.571),Vector3(26.411,6.583-j*.39,-2.571),.04,Color("906641"))
	section("Maintenance",3)
	solid(WELL,Rect2(746,265,171,147),14.758,1.684,3.224,2.677,-3.814,-2.049,Color(.67,.76,.87),STEEL,DARK)
	for x in [13.149,16.345]:
		pipe(Vector3(x,-5.638,-2.024),Vector3(x,5.467,-2.024),.128,DEEP,GREEN)
	for j in 3:
		var y=1.782-j*2.978
		for k in [-1.,1.]:
			bar(Vector3(14.741+k*1.513,y,-2.188),Vector3(14.741-k*1.513,y-2.924,-2.188),.218,Color("19424c"),.151)
	for x in [4.334,10.571,17.772,26.416,31.081]:
		bar(Vector3(x,5.531,-1.961),Vector3(x,4.81,-1.961),.048,DEEP)
		lamp(x,4.044,-1.927,.895)
		cable(Vector3(x-1.174,5.349,-2.267),Vector3(x+2.442,5.41,-2.318),.817,.061,Color("0c1a2a"))
	for x in [5.197,12.083,19.37,29.19]:
		pipe(Vector3(x,-5.052,-.713),Vector3(x,4.676,-.713),.084,DEEP,Color("335660"))
		industrial("Cutoff",x,-.196,-.566,.934,RAIN)
		industrial("HandWheel",x,2.577,-.461,.451,Color(.77,.55,.51))


func vat()->void:
	section("TankHall",0)
	for rect in [Rect2(419,269,354,306),Rect2(1185,268,416,310)]:
		niche(LAB,rect,2.416,STEEL,Color(.56,.52,.68),STEEL,DARK)
	# Original light channel is a narrow element far inside the glass.
	niche(LAB,Rect2(778,157,411,420),1.86,SHUTTER,Color(.89,.46,.95),STEEL,Color(.62,.38,.79))
	fascia(LAB,Rect2(846,167,262,335),10.49,.328,4.521,4.822,-1.797,Color(.89,.85,.97))
	for i in 8:
		var x:float=[4.902,5.732,6.58,7.426,13.546,14.436,15.296,16.19][i]
		var z=-1.901+.157*(i%2)
		pipe(Vector3(x,.137,z),Vector3(x,3.412,z),.082,DEEP,Color("306268"))
		industrial("GlassTube",x,.757,z+.197,1.984,Color(.47,.61,.69))
	section("Coolant",1)
	for i in 8:
		var x:float=[5.136,6.019,6.918,7.732,13.216,14.113,14.968,15.88][i]
		var z=-.694+.213*(i%2)
		pipe(Vector3(x,2.993,z-.037),Vector3(x,3.603,z-.121),.113,DEEP,Color("416677"))
		pipe(Vector3(x,.011,z-.237),Vector3(x,1.089,z-.237),.154,DEEP,Color("475171"))
		pipe(Vector3(x,3.107,z-.054),Vector3(x,3.18,z-.054),.147,DEEP,Color("517073"),false)
		for side in [-1.,1.]:
			var px=x+side*.282
			pipe(Vector3(px,.941,z-.183),Vector3(px,1.47,z-.183),.026,DEEP,Color("4d8d80"),false)
			pipe(Vector3(px,1.455,z-.183),Vector3(px,1.455,z-.626),.026,DEEP,Color("578378"),false)
		solid("joinery",STEEL,x,.066,.816,.916,z-.776,z+.048,Color(.69,.67,.77),STEEL,DARK)
		industrial("GlassTube",x,.913,z,2.175,Color(.72,.83,.91))
		var aura=bounce(x,1.993,z+.042,1.117,2.917,Color(.06,.93,.95,.201))
		pump_lights.append([aura,.31*i])
		for k in 3:
			var p=Vector3(x+.073*sin(k*2.82),1.378,z+.055)
			var bubble=glow(p,.036+.037*k,.083+.041*k,Color(.49,1.,.99,.81),1,part)
			bubbles.append([bubble,p,i*.28+k*.365])
		setpiece.scatter(x,Color("80d5ef"),.133,1.21)
	for x in [6.362,14.773]:
		solid(LAB,Rect2(1428,144,362,45),x,3.382,4.134,.268,-1.36,.107,Color(.83,.74,.91),STEEL,DARK)
		for j in 4:
			var cx=x+(j-1.5)*.861
			block(Vector3(cx,3.398,-.096),Vector3(.478,.066,.413),Color("302c48"))
			block(Vector3(cx,3.351,-.177),Vector3(.33,.019,.113),Color("478f9e"))
			bounce(cx,3.219,-.066,.932,.581,Color(.13,1.,.91,.214))
	section("Fittings",1)
	for x in [8.402,12.58]:
		pipe(Vector3(x,.14,-.924),Vector3(x,5.242,-.904),.122,Color("181023"),Color("765776"))
		for y in [.756,2.616,4.492]:
			block(Vector3(x,y,-.645),Vector3(.277,.091,.591),Color("342342"))
	# Far skeleton, glowing line and the cracked close glass are three
	# different depths. The old rectangular tank no longer sits on the wall.
	section("SuspensionGlass",2)
	for i in 10:
		var x=8.567+i*.428
		var t=(x-10.49)/2.02
		var shade_c=Color(.36,.111,.52,.131+.144*t*t)
		var z=.147-.746*t*t
		effect(Vector3(x,3.124,z),Vector2(.47,4.481),17,shade_c,-1,part)
		if i in [0,1,8,9]:
			block(Vector3(x,3.127,z-.033),Vector3(.019,4.003,.021),Color("754778"))
	for contour in [
		[785,158,845,135,882,135,906,128,913,154,899,173,904,188,893,198,889,213,879,233,855,206,863,192,850,182,838,187,821,165,804,176],
		[898,126,980,121,970,149,966,169,944,161,935,153,923,171,915,157],
		[1049,268,1066,236,1079,233,1088,218,1115,204,1110,179,1120,153,1112,134,1173,147,1182,193,1161,222,1138,259,1118,241,1104,218,1083,273,1075,263]]:
		shard(LAB,contour,.663,Color(.91,.82,.99))
	section("TankFoot",3)
	solid(LAB,Rect2(864,515,236,55),10.52,.03,4.726,.551,-.781,.772,Color.WHITE,STEEL,DARK)
	for x in [8.846,12.174]:
		solid(LAB,Rect2(818,477,48,93),x,.034,.591,1.034,-.337,.879,Color.WHITE,STEEL,PURPLE)
		pipe(Vector3(x,.287,.574),Vector3(x+(1. if x>10. else -1.)*.839,.313,.564),.098,DEEP,Color("74477e"))
	contact(10.408,.004,.451,6.924,1.791)
	section("DataRacks",3)
	for x in [4.83,7.545,13.392,16.399]:
		solid("joinery",SHUTTER,x,.068,.544,1.491,-.446,.163,Color(.62,.67,.78),STEEL,DARK)
		industrial("Rack",x,.015,.291,1.593,PURPLE)
		lamp(x,.913,.347,.338,Color(1.,.46,.17,.19))
		contact(x,.003,.226,1.347,.962)
	section("IncidentDesks",4)
	for x in [6.12,14.779]:
		var console=fitting("console",x,.012,.761,1.24,Color(.79,.84,.95))
		solid("joinery",STEEL,x,.091,2.189,.578,-.179,.731,Color(.63,.72,.78))
		bounce(x,1.047,.814,2.33,1.12,Color(.0,.89,1.,.171))
		contact(x,.002,.748,3.521,1.448)
		reflect_prop(console,.21,.37)
		setpiece.add_mist(x+1.182,.479,.868,3.341,1.682,Color(.54,.36,.64,.321))
		restrict(x,1.142,1.027,.193)
		for pos in [x-.744,x+.812]:
			cable(Vector3(pos,.695,.167),Vector3(pos+.346,.042,.394),.273,.031,BLACK)
	for i in 2:
		var x=8.152 if i==0 else 12.842
		for dx in [-.384,.384]:
			pipe(Vector3(x+dx,.013,.928),Vector3(x+dx,.381,.928),.043,DEEP,RUST)
		pipe(Vector3(x-.393,.391,.928),Vector3(x+.398,.391,.928),.042,DEEP,Color("c97844"))
		restrict(x,.292,1.198,.207)
	restrict(10.507,1.721,1.166,.203)

func advance(dt:float)->void:
	super.advance(dt)
	for row in suspension:
		var k=fposmod(time*1.344+row[2]*.348,1.)
		row[0].position=row[1]+Vector3(.194*sin(row[2]*41.+k),-k*k*4.876,.383*k)
		row[0].material_override.set_shader_parameter("appear",sin(PI*k))
	if scene=="core":
		var active=not g.flag("mantis")
		var pressure=1. if s.battle!=null and s.battle.phase else (.64 if active else .16)
		for row in pump_lights:
			row[0].material_override.set_shader_parameter("appear",pressure*(.8+.2*sin(time*1.7+row[1])))
		for v in bubbles:
			var k=fposmod(time*.29+v[2],1.)
			v[0].position=v[1]+Vector3(.041*sin(time*3.+k),1.162*k,0.)
			v[0].material_override.set_shader_parameter("appear",pressure*sin(PI*k))


func gauge(p:Vector3,r:float,reading:float)->void:
	# Analogue pressure dial. Its housing sits behind the needle and scale.
	pipe(p+Vector3.FORWARD*.114,p,r,Color("192731"),Color("705846"),false)
	for i in 24:
		var u=Vector3(sin(TAU*i/24.),cos(TAU*i/24.),0.)
		var v=Vector3(sin(TAU*(i+1)/24.),cos(TAU*(i+1)/24.),0.)
		var off=verts.size()
		for point in [p,p+u*r,p+v*r]:
			verts.append(point)
			colors.append(Color("b8a485"))
		for j in [0,1,2]:indices.append(off+j)
		bar(p+u*r,p+v*r,.024,Color("614634"))
		if i%2==0 and (i<10 or i>14):
			var front=p+Vector3.BACK*.008
			bar(front+u*r*.68,front+u*r*.873,.012,Color("482834") if i<6 else Color("943420"))
	var needle=p+Vector3.BACK*.013
	bar(needle,needle+Vector3(sin(reading),cos(reading),0.)*r*.73,.016,Color("712838"))
	block(needle,Vector3(.033,.033,.017),Color("2c2532"))
