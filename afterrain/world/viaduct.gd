extends "res://afterrain/world/relief.gd"
const STATION="concourse"
const SKY="rooftop"
const DEEP=Color(.57,.71,.82)
const DAWN=Color(.76,.77,.96)
const GRAPHITE=Color("172236")
const IVORY=Color("e4ce92")

func construct()->void:
	if scene=="roof":terrace()
	else:station()

func station()->void:
	section("Pier",0)
	backfill(STATION,Rect2(189,469,140,139),RIBBED,-.351,Color(.68,.86,.89))
	# Remove the old truss and its painted lamps, wires and horns above
	# the cabling. Keep the shutter and elevator sockets intact.
	open(STATION,Rect2(307,0,1456,150))
	open(STATION,Rect2(327,83,1398,84))
	clean(STATION,Rect2(204,199,26,275),Color(.81,.77,.67))
	clean(STATION,Rect2(238,314,74,89),Color(.68,.74,.73))
	clean(STATION,Rect2(1842,224,60,56),Color(.69,.73,.76))
	for x in [4.091,22.318]:
		solid("joinery",STEEL,x,.0,.186,5.978,-.643,.213,DEEP,STEEL,DEEP)
	section("UpperTrack",1)
	for x in [4.18,8.386,12.613,16.829,21.05]:
		var h=5.119
		solid("joinery",STEEL,x,h,.347,1.476,-1.08,-.39,Color(.65,.75,.82))
		pipe(Vector3(x-.082,5.456,-.411),Vector3(x+.072,4.648,-.359),.048,GRAPHITE,EDGE)
	for i in 12:
		var x=4.021+1.527*i
		var w=1.478
		solid(STATION,Rect2(129,6,139,66),x,5.44,w+.062,.871,-1.19,.193,Color(.74,.89,.93),STEEL,DEEP)
		block(Vector3(x,5.432,.192),Vector3(w+.061,.068,.09),Color("263d48"))
		block(Vector3(x,5.394,.251),Vector3(w+.047,.019,.021),Color("4a656a"))
	for j in 4:
		var x=5.85+j*4.81
		cable(Vector3(x-1.483,5.468,-.573),Vector3(x+1.485,5.453,-.631),.386,.044,Color("1b3441"))
	section("SignalGear",2)
	for j in 4:
		var x=5.273+j*4.597
		var h=4.912+sin(j)*.065
		for f in [-1.,1.]:
			bar(Vector3(x+f*.504,h+.076,.797),Vector3(x+f*.504,5.473,.237),.035,GRAPHITE)
		solid(STATION,Rect2(594,87,124,26),x,h-.144,1.437,.317,.415,.917,Color.WHITE,STEEL,DEEP)
		bounce(x,h-.016,.968,2.182,.797,Color(1.,.62,.21,.37))
		effect(Vector3(x,2.807,.851),Vector2(2.938,4.208),9,Color(1.,.57,.23,.109),-2,part)
	for i in 2:
		var x=4.578 if i==0 else 21.628
		var horn=industrial("Horn",x,4.123,.581,.615,Color(.74,.69,.79))
		if i:horn.material_override.set_shader_parameter("flip",-1.)
		block(Vector3(x+(.313 if i else -.313),4.435,.342),Vector3(.143,.318,.445),GRAPHITE)
	section("PierClock",3)
	pipe(Vector3(2.75,.077,.281),Vector3(2.75,4.694,.281),.066,Color("23131e"),Color("b1684b"))
	industrial("Cutoff",2.795,1.451,.398,.665,DEEP)
	solid(STATION,Rect2(232,314,81,81),3.487,2.196,1.0,.999,.039,.316,Color.WHITE,STEEL,DEEP)
	for x in [3.018,3.965]:
		for y in [2.249,3.141]:block(Vector3(x,y,.329),Vector3(.04,.034,.022),Color("a79572"))
	# Station ID, network line diagram and arrow hang on two rods.
	var sign_x=8.531
	for x in [sign_x-1.026,sign_x+1.026]:
		pipe(Vector3(x,4.141,1.175),Vector3(x,5.546,1.175),.025,GRAPHITE,EDGE)
		bar(Vector3(x,5.459,.063),Vector3(x,5.459,1.197),.055,IRON)
	solid("joinery",STEEL,sign_x,3.548,2.668,.603,.971,1.18,Color(.49,.61,.73))
	solid(STATION,Rect2(233,316,78,77),sign_x-.953,3.612,.473,.468,1.184,1.221,Color(1.,.97,.86))
	block(Vector3(sign_x+.147,3.865,1.196),Vector3(1.451,.026,.023),Color("74bfc5"))
	for j in 5:
		var x=sign_x-.528+j*.288
		block(Vector3(x,3.865,1.227),Vector3(.078,.083,.058),IVORY if j==1 else Color("73979e"))
		block(Vector3(x,3.733,1.21),Vector3(.126 if j%2==0 else .078,.024,.04),EDGE)
	for k in [-1.,1.]:
		bar(Vector3(sign_x+.848,3.865+.11*k,1.236),Vector3(sign_x+.979,3.865,1.236),.034,IVORY)
	block(Vector3(sign_x,4.128,1.213),Vector3(2.605,.022,.038),Color("e99452"))
	solid(STATION,Rect2(1848,229,47,47),23.86,3.081,.638,.589,.061,.407,Color.WHITE,STEEL,DEEP)
	section("WaitingBay",4)
	var seats=fitting("seats",3.858,-.014,.722,1.253,Color(.81,.88,.95))
	contact(3.781,.001,.784,3.655,1.211)
	for x in [2.947,4.745]:
		block(Vector3(x,.204,.427),Vector3(.101,.389,.151),IRON)
		bar(Vector3(x,.391,.213),Vector3(x,.391,.682),.123,EDGE)
		contact(x,.005,.697,.724,.441)
	var case=industrial("Luggage",5.472,.0,.956,.576,Color(.77,.81,.91))
	contact(5.467,.002,.954,.972,.638)
	reflect_prop(case,.321)
	reflect_prop(seats,.21)
	restrict(3.972,1.082,1.042,.206)
	restrict(5.478,.171,1.233,.24)
	section("HotlinePlinth",4)
	solid("joinery",SHUTTER,10.884,0.,.692,.09,.454,1.004,DEEP)
	pipe(Vector3(10.792,.072,.638),Vector3(10.792,2.081,.637),.064,IRON,EDGE)
	cable(Vector3(10.754,1.277,.642),Vector3(10.45,.179,.268),.35,.028,BLACK)
	section("ServiceBay",5)
	var spool=industrial("Spool",20.823,.008,.716,.829,Color(.69,.77,.91))
	reflect_prop(spool,.29)
	contact(20.828,.001,.783,1.41,.857)
	industrial("Cutoff",22.361,1.003,.538,.721,BLUE_SAFE)
	pipe(Vector3(22.367,1.569,.386),Vector3(22.367,4.238,.386),.053,IRON,EDGE)
	restrict(20.817,.261,.979,.196)

const BLUE_SAFE=Color(.66,.82,.92)


func terrace()->void:
	section("RoofDeck",0)
	# Remove the old painted building, windsock, radio tower and sky around
	# their silhouettes. Leave only the deck edge below the screen rail.
	open(SKY,Rect2(0,499,433,50))
	open(SKY,Rect2(1738,445,141,104))
	solid("joinery",SHUTTER,2.054,-.088,5.162,3.361,-1.774,-.514,Color(.59,.61,.81),STEEL,DEEP)
	face("joinery",STEEL,Vector3(-.21,0.,-1.833),Vector3(4.63,0.,-1.833),Vector3(4.63,0.,.039),Vector3(-.21,0.,.039),DEEP)
	solid("joinery",STEEL,2.28,3.054,4.66,.256,-1.803,.138,DAWN,STEEL,DEEP)
	for i in 2:
		solid(SKY,Rect2(43,169,49,81),.689+i*1.31,3.303,.676,.942,-1.382,-.126,DAWN,STEEL,DEEP)
		pipe(Vector3(.421+i*1.31,3.327,-.351),Vector3(.421+i*1.31,4.416,-.358),.047,IRON,EDGE)
		block(Vector3(.421+i*1.31,4.433,-.353),Vector3(.052,.094,.056),Color("fe7069"))
	pipe(Vector3(3.67,3.108,.15),Vector3(3.67,3.653,.15),.046,GRAPHITE,EDGE)
	block(Vector3(3.67,3.235,.15),Vector3(.192,.123,.191),EDGE)
	section("ServiceHut",1)
	for i in 2:
		var x=2.157+1.021*i
		solid(SKY,Rect2(201+55*i,393,51,150),x+.213*(1.-2.*i),.033,.587,1.681,-.48,-.186,DAWN,STEEL,DEEP)
	for x in [1.881,3.429]:
		solid("joinery",STEEL,x,.019,.199,1.877,-.517,.046,DAWN,STEEL,DEEP)
	solid(SKY,Rect2(188,370,139,25),2.659,1.751,1.717,.281,-.458,.092,DAWN,STEEL,DEEP)
	bounce(2.662,1.921,.161,1.731,.828,Color(1.,.53,.16,.35))
	section("ServicePipes",2)
	for y in [.0,.183]:
		pipe(Vector3(-.141,1.491+y,-.237),Vector3(1.01+y,1.491+y,-.237),.041,Color("4e182c"),Color("ca4141"))
		pipe(Vector3(1.01+y,1.491+y,-.237),Vector3(1.01+y,2.608,-.237),.044,Color("4e182c"),Color("c54547"))
	pipe(Vector3(1.405,.0,.052),Vector3(1.405,2.702,.052),.036,IRON,EDGE)
	industrial("Cutoff",1.301,.464,.234,.902,DAWN)
	section("Gantry",3)
	for x in [.367,4.251]:
		solid(SKY,Rect2(30,309,19,232),x,.003,.268,2.701,-.406,.667,DAWN,STEEL,DEEP)
		block(Vector3(x,.053,.231),Vector3(.392,.122,1.097),GRAPHITE)
		for dir in [-1.,1.]:
			bar(Vector3(x,2.187,.501),Vector3(x+dir*.607,2.693,.504),.073,EDGE)
		contact(x,.005,.468,.921,1.288)
	solid(SKY,Rect2(12,257,368,53),2.241,2.611,4.862,.594,-.63,.664,DAWN,STEEL,DEEP)
	for x in [1.501,3.286]:
		solid(SKY,Rect2(102,314,75,9),x,2.49,1.062,.111,.371,.708,Color.WHITE)
		bounce(x,2.431,.739,1.87,.472,Color(1.,.58,.21,.4))
	for i in 7:
		var x=.158+.679*i
		bar(Vector3(x,3.12,.532),Vector3(x,3.746,.532),.038,Color("996b35"))
	for h in [3.403,3.716]:
		bar(Vector3(.012,h,.538),Vector3(4.308,h,.538),.038,Color("bb8240"))
	restrict(2.2,2.148,.928,.209)
	section("Broadcast",3)
	solid(SKY,Rect2(1762,458,98,79),20.145,.014,1.132,.985,-.639,.56,DAWN,STEEL,DEEP)
	cable(Vector3(19.86,3.286,.097),Vector3(19.343,.88,.039),.582,.034,GRAPHITE)
	for side in [-1.,1.]:
		var x=20.14+side*.408
		solid(SKY,Rect2(1754,160,18,46),x,3.66+.28*side,.213,.825,-.209,.317,DAWN,STEEL,DEEP)
		pipe(Vector3(x,3.711,.283),Vector3(20.129,3.362,.168),.027,IRON,EDGE)
	contact(20.145,.001,.229,2.101,1.802)
	restrict(20.14,.516,.875,.221)
	section("EdgeLights",4)
	for x in [5.35,8.65,11.778,14.937,18.085,21.456]:
		solid("joinery",STEEL,x,.016,.243,.603,-.245,.293,DAWN)
		block(Vector3(x,.637,.144),Vector3(.199,.061,.354),Color("77404e"))
	for x in [7.111,10.225,13.385,16.484,19.487]:
		solid(SKY,Rect2(576,456,20,27),x,1.145,.189,.27,.308,.433,Color.WHITE)
		pipe(Vector3(x,.176,.191),Vector3(x,1.137,.181),.057,GRAPHITE,EDGE)
