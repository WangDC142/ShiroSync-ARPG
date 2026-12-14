extends "res://afterrain/world/relief.gd"
const PIC="dispatch"
const NIGHT=Color(.81,.86,.93)
const METAL=Color(.58,.63,.73)
const DUSK=Color(.84,.76,.69)

func construct()->void:
	section("Walls",0)
	backfill(PIC,Rect2(200,173,352,388),RIBBED,-.48,Color(.96,.88,.87))
	backfill(PIC,Rect2(546,422,875,140),RIBBED,-.36,Color(.56,.64,.72))
	backfill(PIC,Rect2(201,118,339,67),PLASTER,-.298,Color(.62,.65,.72))
	backfill(PIC,Rect2(1431,55,537,509),RIBBED,-.89,Color(.91,.86,.88))
	# Real backing inside the supply cubby, not the original projection.
	solid("joinery",STEEL,15.624,0.,.267,4.681,-.928,.019,Color(.72,.74,.81))
	for x in [2.219,5.93,15.387]:
		block(Vector3(x,2.34,.107),Vector3(.053,4.69,.167),Color("1a2935"))
		block(Vector3(x+.031,2.33,.161),Vector3(.017,4.63,.038),Color("784f38"))
	noticeboard()
	workstations()
	mapping()
	lockers()

func noticeboard()->void:
	section("CorkBoard",1)
	# Use clean inlaid cork for the frame. Clip the group of pinned notices
	# above the desk monitors, so moving them never reveals a duplicate.
	solid("plaster",PLASTER,4.105,1.968,3.479,2.061,-.43,-.135,Color(.89,.76,.66),TIMBER,DUSK)
	for y in [1.955,4.019]:
		solid("joinery",TIMBER,4.097,y,3.547,.069,-.21,-.056,Color(.91,.83,.79),TIMBER,DUSK)
	for x in [2.34,5.855]:
		solid("joinery",OAK,x,1.944,.076,2.128,-.214,-.052,Color(.98,.86,.77),TIMBER,DUSK)
	section("PinnedMaps",2)
	# Individual paper edges follow the pins and torn corners.
	for item in [
		[-.072,[330,209,437,209,437,269,410,269,410,286,345,286,345,260,330,260]],
		[-.061,[302,274,413,273,413,318,302,321]],
		[-.049,[317,217,354,217,354,264,317,264]],
		[-.052,[442,191,475,191,475,224,442,224]],
		[-.043,[450,231,478,230,478,262,450,262]],
		[-.048,[514,209,538,209,538,241,514,241]],
		[-.038,[486,255,525,254,526,299,486,299]],
		[-.027,[421,254,463,249,464,287,421,291]],
		[-.038,[447,287,477,286,477,317,447,317]],
		[-.021,[284,247,305,246,305,273,283,274]],
		[-.031,[268,313,292,312,292,342,268,343]],
		[-.013,[395,311,430,310,430,337,395,339]]]:
		shard(PIC,item[1],item[0])
	for p in [[3.58,3.754],[4.24,3.775],[4.98,3.581],[5.615,3.776],[4.401,2.704],[3.794,3.087]]:
		block(Vector3(p[0],p[1],-.003),Vector3(.026,.029,.024),Color("b0784c"))
	section("BoardLight",3)
	solid(PIC,Rect2(298,135,202,24),4.165,4.274,2.231,.23,.046,.528,Color.WHITE,STEEL,METAL)
	for x in [3.433,4.975]:
		bar(Vector3(x,4.493,.341),Vector3(x,5.701,.213),.031,IRON)
		block(Vector3(x,4.506,.338),Vector3(.084,.079,.084),BRASS)
	block(Vector3(4.147,4.274,.436),Vector3(2.069,.029,.216),Color("ffe1a2"))
	bounce(4.116,4.188,.498,3.246,1.041,Color(1.,.6,.26,.25))
	effect(Vector3(4.116,3.413,.03),Vector2(3.661,1.731),9,Color(1.,.61,.23,.199),0,part)
	ivy(2.629,3.518,.006,1.532,Color(.84,.91,.69))
	block(Vector3(2.646,3.522,-.122),Vector3(.44,.041,.51),WOOD)

func workstations()->void:
	section("OfficeFurniture",2)
	solid("joinery",TIMBER,4.257,1.192,4.572,.129,-.386,.776,Color(.8,.76,.8),TIMBER,DUSK)
	block(Vector3(4.261,1.313,.781),Vector3(4.562,.021,.016),Color("cd875d"))
	for x in [2.727,6.139]:
		solid(PIC,Rect2(225,452,70,102),x,.036,.742,1.149,-.326,.633,NIGHT,STEEL,METAL)
		contact(x,.001,.508,1.714,.926)
		block(Vector3(x,.073,.188),Vector3(.753,.135,.853),BLACK)
	contact(4.17,.002,.353,5.518,1.662)
	solid(PIC,Rect2(628,485,64,67),7.026,.016,.628,.781,-.215,.491,NIGHT,STEEL,METAL)
	solid(PIC,Rect2(647,467,40,15),7.047,.791,.49,.151,.12,.429,NIGHT,STEEL,METAL)
	solid(PIC,Rect2(1371,485,45,66),14.721,.024,.718,.761,-.211,.529,NIGHT,STEEL,METAL)
	for x in [3.519,5.271]:
		cable(Vector3(x,1.256,.028),Vector3(x+(-.56 if x<4. else .476),.459,-.13),.266,.034,BLACK)
	restrict(4.251,2.194,1.062,.18)
	section("NightShift",3)
	for i in 2:
		var x=3.769+1.618*i
		var z=.296+.064*i
		var cell=Rect2(318,344,75,65) if i==0 else Rect2(472,344,66,66)
		solid(PIC,cell,x,1.463,.834,.738,-.21,z,Color.WHITE,STEEL,Color(.83,.766,.69))
		block(Vector3(x,1.394,z-.124),Vector3(.511,.153,.233),Color("775c4c"))
		block(Vector3(x,1.35,z-.082),Vector3(.616,.049,.359),Color("ba8854"))
		crt(PIC,Rect2(327 if i==0 else 478,351,52,47),x,1.549,.642,.548,z+.011)
		face(PIC,Rect2(338,423,57,11),Vector3(x-.379,1.366,.469),Vector3(x+.379,1.366,.469),Vector3(x+.392,1.348,.754),Vector3(x-.393,1.348,.754))
		block(Vector3(x,1.334,.756),Vector3(.789,.026,.031),Color("af8c67"))
		contact(x,1.319,.339,1.131,.892)
	room_prop("Pens",6.131,1.297,.413,.416,NIGHT)
	room_prop("Books",6.386,1.307,.131,.312,DUSK)
	solid(PIC,Rect2(219,364,55,74),2.567,1.297,.583,.806,-.099,.277,NIGHT,STEEL,METAL)
	room_prop("Coffee",3.019,1.315,.632,.285,Color(1.,.92,.83))
	room_prop("Books",2.396,1.307,.609,.247,NIGHT)
	room_prop("Books",5.387,.016,.371,.361,Color(.81,.68,.63))
	section("NightOperator",5)
	var chair=room_prop("Chair",4.188,-.006,1.139,1.569,Color(.91,.88,.89))
	chair.material_override.set_shader_parameter("flip",-1.)
	contact(4.211,.0,1.151,1.803,.95,.94)
	var cloth=room_prop("Scarf",4.436,.528,1.18,1.161,Color(.92,.76,.54),8)
	cloth.material_override.set_shader_parameter("strength",.069)
	cloth.scale.x=.713
	restrict(4.194,.308,1.471,.273)
	reflect_prop(chair,.118,.22)

func mapping()->void:
	section("WindowConsole",1)
	solid("joinery",TIMBER,10.678,1.27,8.741,.128,-.261,.376,Color(.76,.71,.69),TIMBER,DUSK)
	for x in [7.12,8.055,12.71,14.642]:
		block(Vector3(x,.624,.168),Vector3(.083,1.314,.135),IRON)
		contact(x,.002,.19,.89,.816)
	for x in [6.868,8.931,13.278,14.76]:
		room_prop("Books",x,1.384,.183,.32,Color(.71,.81,.85))
	for x in [8.42,13.649]:
		room_prop("Coffee",x,1.389,.3,.246,Color(.97,.86,.79))
	section("Holograph",3)
	# Keep the animated city model on the emitting glass rather than printing
	# part of the city a second time onto the cabinet.
	solid(PIC,Rect2(829,467,369,84),10.823,.072,4.007,1.035,-.18,.718,Color.WHITE,STEEL,METAL)
	solid(PIC,Rect2(808,443,416,15),10.823,1.107,4.652,.185,-.215,.902,Color.WHITE,STEEL,Color(.8,.86,.91))
	block(Vector3(10.823,.058,.241),Vector3(4.128,.114,.987),IRON)
	for x in [9.526,12.12]:
		block(Vector3(x,1.09,.791),Vector3(.576,.036,.164),Color("97ffea"))
		bounce(x,1.079,.893,1.063,.291,Color(.09,.95,.87,.37))
	block(Vector3(10.823,1.308,.393),Vector3(3.914,.031,.913),Color("175258"))
	block(Vector3(10.823,1.326,.845),Vector3(3.62,.012,.023),Color("88ffec"))
	contact(10.831,.004,.504,6.531,1.671)
	restrict(10.823,2.214,1.169,.216)
	outer.append([setpiece.table_model,3])
	outer.append([setpiece.bill,3])
	section("AnalystChairs",4)
	for x in [7.916,13.636]:
		var chair=room_prop("Chair",x,.002,.835,1.577,NIGHT)
		if x>10.:chair.material_override.set_shader_parameter("flip",-1.)
		contact(x,.003,.843,1.616,.927)
		restrict(x,.188,1.159,.327)


func lockers()->void:
	section("Intake",1)
	for y in [1.31,1.961,2.724]:
		solid(PIC,Rect2(1745,298,211,11),19.862,y,2.331,.091,-.839,-.262,Color(.84,.76,.69),STEEL,METAL)
	for x in [18.646,20.821]:
		block(Vector3(x,2.106,-.463),Vector3(.077,1.719,.609),Color("4e3730"))
	# Individual locker doors and a shadowed row of equipment cases.
	for i in 4:
		var x=16.62+i*.49
		solid(PIC,Rect2(1540+45*i,235,43,112),x,2.27,.485,1.229,-.83,-.354+.022*(i%2),DUSK,STEEL,METAL)
		solid(PIC,Rect2(1540+45*i,235,43,112),x,1.028,.485,1.218,-.83,-.34+.031*(i%2),DUSK,STEEL,METAL)
	section("Equipment",2)
	for i in 2:
		var y=2.791-.755*i
		shard(PIC,[1755,296,1759,255,1767,244,1801,243,1806,234,1830,234,1832,243,1874,244,1884,253,1888,296],-.31+.078*i,NIGHT,Vector3(.065*i,y-coord(PIC,1755,296).y,0.))
	for row in [[Rect2(1907,239,52,55),20.57,2.788,.61],[Rect2(1907,331,41,42),20.48,2.047,.519],[Rect2(1755,400,77,28),19.267,1.351,.33],[Rect2(1844,395,43,30),19.967,1.35,.385]]:
		solid(PIC,row[0],row[1],row[2],row[3],row[3]*row[0].size.y/row[0].size.x,-.696,-.272,NIGHT,STEEL,METAL)
	section("Quartermaster",3)
	solid(PIC,Rect2(1496,455,465,108),18.545,.026,4.985,1.087,-.156,.512,Color.WHITE,STEEL,METAL)
	solid(PIC,Rect2(1482,434,471,18),18.51,1.111,5.14,.212,-.36,.659,Color.WHITE,TIMBER,Color(.77,.6,.58))
	block(Vector3(18.514,1.318,.553),Vector3(5.144,.026,.253),Color("dc8c51"))
	contact(18.594,.0,.53,6.547,1.61)
	restrict(18.507,2.498,.941,.193)
	section("Bell",4)
	solid(PIC,Rect2(1518,379,75,49),16.513,1.318,.831,.555,-.15,.313,Color.WHITE,STEEL,METAL)
	shard(PIC,[1617,432,1619,423,1622,421,1626,413,1631,410,1633,407,1640,407,1642,411,1650,416,1654,423,1657,431],.516,Color.WHITE,Vector3(.016,-.019,0.))
	contact(16.504,1.32,.256,1.139,.891)
	contact(17.543,1.325,.497,.566,.31)
	bounce(17.547,1.521,.536,.551,.58,Color(1.,.6,.14,.23))
	room_prop("Pens",19.74,1.319,.281,.411,NIGHT)
	room_prop("Books",20.33,1.31,.482,.289,NIGHT)
	section("Cross",4)
	solid(PIC,Rect2(1498,96,230,80),17.667,4.087,3.22,.915,-.681,.899,Color.WHITE,STEEL,METAL)
	solid(PIC,Rect2(1886,96,74,80),20.389,4.087,1.508,.915,-.681,.899,Color.WHITE,STEEL,METAL)
	solid(PIC,Rect2(1735,58,151,123),19.41,4.025,1.582,1.316,.887,1.089,Color.WHITE,STEEL,METAL)
	for x in [16.884,18.497,20.11]:
		block(Vector3(x,3.996,.403),Vector3(1.278,.137,.515),Color("41212a"))
		block(Vector3(x,3.933,.611),Vector3(1.088,.044,.197),Color("ffce85"))
		bounce(x,3.875,.709,2.014,.59,Color(1.,.451,.116,.39))
		effect(Vector3(x,2.738,.424),Vector2(2.016,2.462),9,Color(1.,.41,.16,.139),0,part)
		bar(Vector3(x,4.061,.677),Vector3(x,3.443,-.519),.059,IRON)
	bounce(19.422,4.655,1.109,2.52,2.148,Color(1.,.44,.12,.31))
	room_prop("Lamp",15.989,2.849,.436,.743,Color(1.,.86,.72))
	bar(Vector3(15.98,3.56,.445),Vector3(15.98,4.141,.445),.028,BLACK)
	bounce(15.99,3.21,.512,1.304,1.62,Color(1.,.37,.09,.43))
