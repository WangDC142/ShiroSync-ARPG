extends "res://afterrain/world/relief.gd"
const PIC="arcade"
const PURPLE=Color(.65,.38,.83)
const LILAC=Color(.82,.77,.94)
const BLUE=Color(.77,.86,.99)

func construct()->void:
	salvage()
	advert()
	vendors()
	parlor()
	promenade()

func salvage()->void:
	section("RepairRecess",0)
	niche(PIC,Rect2(101,340,277,285),.721,SHUTTER,Color(.92,.86,.99),STEEL,Color(.6,.64,.74))
	clean(PIC,Rect2(256,251,99,67),Color(.71,.69,.78))
	clean(PIC,Rect2(308,115,92,68),Color(.72,.69,.811))
	section("Roller",1)
	# Empty slats instead of the silhouette of a TV, behind two rows of stock.
	for x in [25.261,28.526]:
		solid("joinery",STEEL,x,.0,.173,2.946,-.723,.12,Color(.63,.68,.82),STEEL,Color(.86,.72,.66))
		for y in [.263,1.87,2.56]:
			block(Vector3(x,y,.147),Vector3(.203,.094,.092),Color("553948"))
			block(Vector3(x-.041,y,.202),Vector3(.039,.039,.032),BRASS)
	for y in [.089,.748,1.436,2.131]:
		block(Vector3(26.876,y,-.678),Vector3(3.259,.044,.05),Color("354361"))
	section("Canvas",2)
	# Reuse the oxidised fabric but trace the torn lower hem. The old neon
	# reflections on it stay with the folds when the canopy is seen obliquely.
	var ridge=Vector3(25.292,2.952,.026)
	var far=Vector3(28.507,2.952,.026)
	var drop=Vector3(0.,-.468,1.014)
	face(PIC,Rect2(119,348,241,49),ridge,far,far+drop,ridge+drop)
	for a in [ridge,far]:
		bar(a,a+drop,.052,Color("493841"))
		bar(a+Vector3.DOWN*.816,a+drop,.046,Color("594038"))
		bar(a,a+Vector3.DOWN*1.476,.034,IRON)
	bar(ridge+drop,far+drop,.047,Color("453545"))
	for i in 9:
		var p=(ridge+drop).lerp(far+drop,(i+.5)/9.)
		var w=.368
		var hem=.066+.045*(i%3)
		var l=p-Vector3.RIGHT*w*.5
		var r=p+Vector3.RIGHT*w*.5
		face(PIC,Rect2(126+24*i,390,22,10),l,r,r+Vector3.DOWN*hem,l+Vector3.DOWN*(hem+.03),Color(.97,.88,.94))
	for x in [25.632,28.168]:
		bar(Vector3(x,2.828,.627),Vector3(x,2.377,.628),.022,BRASS)
		hang("lantern",x,2.409,.639,.692,.072,1.783,Color(1.,.84,.77))
		bounce(x,1.91,-.586,1.884,2.1,Color(1.,.363,.092,.34))
		pool(x,1.84,1.19,3.34,Color(1.,.34,.05,.31))
	section("Workshop",2)
	solid("joinery",TIMBER,26.225,.735,1.465,.091,-.411,.584,Color(.73,.72,.86),TIMBER,Color(.68,.63,.7))
	for x in [25.571,26.88]:
		bar(Vector3(x,.0,.537),Vector3(x,.774,.537),.062,IRON)
		bar(Vector3(x,.015,-.216),Vector3(x,.769,-.216),.058,EDGE)
	for x in [26.121,26.837,28.171]:
		var w=.46 if x<28. else .543
		solid(PIC,Rect2(333,587,47,32),x,.01,w,.431,-.297,.16,BLUE,STEEL,Color(.77,.7,.76))
		solid(PIC,Rect2(340,566,29,13),x,.45,w*.871,.216,-.084,.167,BLUE,STEEL,Color(.77,.7,.76))
	for x in [25.775,26.506,27.836]:
		cable(Vector3(x,1.28,-.31),Vector3(x+.462,.194,-.23),.371,.029,BLACK)
	section("SalvageTV",3)
	for row in [[25.871,.803,.239,.799],[26.587,.808,.471,.713],[26.313,1.322,.169,.63],[25.937,.01,.673,.784]]:
		var x:float=row[0]
		var y:float=row[1]
		var z:float=row[2]
		var h:float=row[3]
		var tube=street_prop("Tube",x,y,z,h,Color(.86,.86,.94))
		crt("arcadeset",Rect2(182,738,169,151),x-h*.044,y+h*.174,h*.427,h*.386,z+.012)
		solid("joinery",SHUTTER,x,y+.104,h*.713,h*.433,z-.353,z-.043,Color(.82,.73,.88))
		bounce(x,y+h*.34,z+.027,h,h*.781,Color(.04,.61,.98,.18))
		if y<.1:reflect_prop(tube,.273)
	contact(26.181,.0,.576,2.225,1.023)
	var reel=fitting("drum",25.155,.003,.901,.916,Color(.63,.72,.87))
	reflect_prop(reel,.206)
	contact(25.167,.0,.938,1.021,.721)
	restrict(25.958,.738,1.049,.196)
	restrict(25.124,.187,1.119,.25)
	section("ACunits",3)
	vent(27.859,3.271,.528,.733,6.37,Color(.96,.81,.91))
	vent(28.361,4.728,.441,.756,5.23,Color(.87,.78,.93))

func advert()->void:
	section("BillboardWall",0)
	clean(PIC,Rect2(382,230,550,198),Color(.73,.65,.79),STEEL)
	clean(PIC,Rect2(854,429,71,51),Color(.57,.67,.71))
	section("ScreenCase",2)
	solid("joinery",SHUTTER,32.006,2.075,6.666,2.098,.011,.543,Color(.62,.49,.68))
	for x in [28.769,35.269]:
		solid(PIC,Rect2(387,236,9,182),x,2.092,.112,2.143,.131,.653,Color.WHITE)
	for y in [2.127,4.134]:
		block(Vector3(31.992,y,.596),Vector3(6.616,.112,.134),Color("46294c"))
		block(Vector3(31.989,y,.669),Vector3(6.58,.026,.012),Color("8a637a"))
	section("PixelDisplay",3)
	var box=Rect2(394,246,521,169)
	var dim:Vector2=art.tex(PIC).get_size()
	plate(PIC,Vector3(32.006,3.123,.637),Vector2(6.361,1.899),Rect2(box.position/dim,box.size/dim),14,Color(.94,.91,.99),0,part)
	for x in [29.873,32.097,34.09]:
		bar(Vector3(x,4.281,.136),Vector3(x,4.281,.863),.061,BLACK)
		block(Vector3(x,4.255,.803),Vector3(.691,.103,.151),Color("54394c"))
		block(Vector3(x,4.215,.864),Vector3(.621,.063,.089),Color("ffe4a0"))
		bounce(x,4.171,.884,1.376,.578,Color(1.,.52,.12,.41))
	bounce(31.817,2.18,.796,6.488,.739,Color(.99,.15,.31,.207))

func vendors()->void:
	section("ShopBay",0)
	backfill(PIC,Rect2(397,428,533,196),RIBBED,-.326,Color(.91,.83,.94))
	for x in [29.227,30.901,32.561,34.689,35.175]:
		bar(Vector3(x,.113,-.061),Vector3(x,2.139,-.061),.053,Color("39304b"))
	section("Power",1)
	vent(34.869,1.57,.268,.559,-5.43,Color(.89,.79,.91))
	for x in [30.307,31.524,32.72]:
		cable(Vector3(x-.34,1.736,-.142),Vector3(x+.317,2.082,.282),.28,.033,BLACK)
	section("Drinks",3)
	for i in 3:
		var x=30.347+1.177*i
		var z:float=[.687,.854,.724][i]
		var h:float=[1.851,1.867,1.848][i]
		solid("joinery",STEEL,x,.146,1.039,1.648,-.234,z-.036,Color(.99,.83,.96),STEEL,Color(.87,.81,.93))
		var machine=street_prop("Vendor",x,-.016,z,h,Color(.86,.89,.99))
		reflect_prop(machine,.283)
		contact(x,.001,z*.739,1.721,1.393,.911)
		bounce(x,1.304,z+.039,1.31,1.031,Color(.14,.73,1.,.219))
		block(Vector3(x+.449,.959,z+.022),Vector3(.028,.076,.023),Color("ff8336"))
		restrict(x,.474,z+.267,.166)
	for i in 3:
		var x=33.894+.576*i
		var z=.537+.095*(i%2)
		solid("joinery",STEEL,x,.048,.474,1.286,-.056,z-.055,Color(.83,.72,.83),STEEL,Color(.69,.59,.71))
		var eggs=street_prop("Capsule",x,-.013,z,1.37,Color(.96,.81,.91))
		eggs.scale.x=.853
		reflect_prop(eggs,.229)
		contact(x,.005,z,.963,.717)
	restrict(34.473,.79,.912,.18)
	section("StorePlanters",4)
	for x in [29.222,35.971]:
		var plant=fitting("fern",x,.009,.816,1.221,Color(.72,.77,.89),15)
		contact(x,.003,.849,1.317,.893)
		reflect_prop(plant,.195)
		restrict(x,.167,1.033,.252)


func parlor()->void:
	# A continuous lounge behind the shop windows. A separate, existing
	# animated canopy owns the central door and its illuminated passage.
	section("Lounge",0)
	open(PIC,Rect2(987,431,587,192))
	open(PIC,Rect2(956,195,644,233))
	var l=36.092
	var r=43.316
	var rear=-2.188
	fascia("joinery",SHUTTER,39.689,-.07,8.988,2.324,rear,Color(.86,.52,.95))
	face("joinery",STEEL,Vector3(l-.923,.0,rear),Vector3(r+.948,.0,rear),Vector3(r+.12,.0,.073),Vector3(l-.126,.0,.073),PURPLE)
	face("joinery",RIBBON,Vector3(l-.9,2.128,rear),Vector3(r+1.,2.128,rear),Vector3(r+.117,2.126,.068),Vector3(l-.117,2.126,.068),PURPLE)
	for side in [-1.,1.]:
		var x=39.704+side*3.681
		solid("joinery",STEEL,x,.0,.19,2.179,rear,.043,PURPLE,STEEL,PURPLE)
	for y in [.111,.773,1.642,1.983]:
		block(Vector3(39.69,y,-2.131),Vector3(8.951,.048,.061),Color("ab46bf"))
	for j in 13:
		var x=35.816+.654*j
		block(Vector3(x,1.108,-2.11),Vector3(.093,2.174,.133),Color("261332"))
		block(Vector3(x+.041,1.311,-2.039),Vector3(.012,1.054,.02),Color("985dba"))
		for i in 3:
			block(Vector3(x+.241,.817+i*.148,-2.067),Vector3(.216,.049,.038),Color("693587") if (j+i)%3 else Color("f58cd9"))
	for j in 6:
		var x=36.507+1.218*j
		block(Vector3(x,1.973,-.892),Vector3(.812,.028,1.77),Color("663a52"))
		block(Vector3(x,1.948,-.911),Vector3(.12,.022,1.378),Color("ff5bb8"))
		bounce(x,1.821,-1.242,2.142,1.314,Color(.81,.12,1.,.49))
	section("Simulators",1)
	for i in 4:
		var x:float=[36.965,38.102,40.988,42.319][i]
		var z:float=[-1.217,-.627,-.84,-1.238][i]
		var unit=street_prop("Simulator",x,.043,z,1.396,LILAC)
		if i>1:unit.material_override.set_shader_parameter("flip",-1.)
		var spin=setpiece.lamps
		var halo=bounce(x,.813,z+.089,1.881,1.676,Color(.83,.16,1.,.39))
		spin.append([halo,x,2.34+i*.169,.39])
		contact(x,.0,z,1.635,.938)
		bar(Vector3(x,.065,z-.28),Vector3(x,.85,-1.734),.075,Color("241831"))
		cable(Vector3(x,1.176,z-.037),Vector3(x+.253,1.593,-2.01),.203,.041,Color("25162d"))
		block(Vector3(x,.029,z),Vector3(1.024,.061,.793),Color("652758"))
		block(Vector3(x,.038,z+.4),Vector3(.762,.031,.018),Color("fa54fb"))
	section("Glazing",3)
	for pair in [[36.158,38.672],[40.461,43.255]]:
		var a:float=pair[0]
		var b:float=pair[1]
		var middle=(a+b)*.5
		var glass=effect(Vector3(middle,1.059,.038),Vector2(b-a,2.089),3,Color(.77,.54,.94,.812),-1,part)
		glass.material_override.set_shader_parameter("wet",1.)
		for px in [a,middle,b]:
			block(Vector3(px,1.042,.022),Vector3(.083,2.112,.199),Color("19182d"))
			block(Vector3(px+.032,1.052,.136),Vector3(.012,2.097,.019),Color("8670ad"))
		for y in [.073,1.618,2.069]:
			block(Vector3(middle,y,.054),Vector3(b-a,.069,.17),Color("2c203f"))
			block(Vector3(middle,y+.033,.146),Vector3(b-a,.014,.013),Color("aa66b6"))
		pool(middle,2.265,b-a,4.179,Color(.73,.15,.88,.37))
	# Upper floor behind balcony glazing and planting, isolated from sign.
	section("Mezzanine",1)
	fascia(PIC,Rect2(995,267,193,130),37.068,1.966,3.403,1.886,-1.069,LILAC)
	fascia(PIC,Rect2(1408,271,165,122),41.971,1.965,3.105,1.886,-1.069,LILAC)
	fascia(PIC,Rect2(1147,316,260,84),39.69,2.156,3.332,1.582,-1.129,Color(.85,.74,.81))
	for side in [-1.,1.]:
		var return_x=39.696+side*3.827
		solid("joinery",STEEL,return_x,2.061,.339,2.428,-1.297,.11,Color(.52,.41,.66))
		block(Vector3(return_x,2.899,.118),Vector3(.043,1.26,.062),Color("475492"))
	solid("joinery",STEEL,39.69,3.712,7.998,.892,-1.153,.0,Color(.74,.57,.83),STEEL,PURPLE)
	for x in [36.026,36.981,38.067,39.096,40.237,41.537,42.479,43.233]:
		block(Vector3(x,3.093,-.051),Vector3(.056,1.747,.149),Color("261729"))
	for i in 3:
		var x=37.128+2.59*i
		effect(Vector3(x,3.061,-.195),Vector2(2.531,1.73),3,Color(.77,.64,.97,.662),-1,part)
	section("Balcony",2)
	for y in [2.247,3.987]:
		solid(PIC,Rect2(1109,400,274,28),39.664,y-.19,7.792,.314,-.922,.543,Color(.81,.69,.94),STEEL,PURPLE)
		block(Vector3(39.67,y-.116,.562),Vector3(7.719,.036,.025),Color("798efe"))
		bounce(39.672,y-.073,.626,7.63,.467,Color(.41,.11,1.,.213))
	for x in [36.53,37.141,41.934,42.671]:
		ivy(x,2.465,.571,.918+.151*sin(x*4.),Color(.68,.75,.81))
		solid("joinery",STEEL,x,2.37,.672,.131,-.101,.51,Color(.76,.69,.89))
	section("Headset",4)
	# Only emissive tubes, mounted out in front of the projecting beam.
	var dim:Vector2=art.tex(PIC).get_size()
	plate(PIC,Vector3(39.803,3.963,.754),Vector2(2.708,1.451),Rect2(Vector2(1184,184)/dim,Vector2(216,135)/dim),23,Color.WHITE,1,part)
	bounce(39.842,3.963,.787,3.488,1.982,Color(.94,.13,.98,.29))

const RIBBON=Rect2(7,942,1235,295)
func promenade()->void:
	section("UpperBridge",0)
	open(PIC,Rect2(482,61,666,101))
	clean(PIC,Rect2(1655,191,72,56),Color(.71,.64,.72))
	clean(PIC,Rect2(1737,278,118,112),Color(.77,.69,.78))
	section("Truss",2)
	var a=29.911
	var b=38.043
	for y in [4.946,6.028]:
		solid("joinery",STEEL,(a+b)*.5,y,b-a,.086,-.541,.185,BLUE,STEEL,BLUE)
	for i in 9:
		var x=lerpf(a,b,i/8.)
		bar(Vector3(x,4.981,.154),Vector3(x,6.03,.154),.073,Color("20314e"))
		if i<8:
			var off=.0 if i%2==0 else 1.0
			bar(Vector3(x,4.991+off,.134),Vector3(x+1.015,5.991-off,.134),.074,Color("293c55"))
		if i%2==0:
			block(Vector3(x,5.861,-.184),Vector3(.671,.042,.13),Color("ffce89"))
			bounce(x,5.816,-.161,1.492,.683,Color(1.,.67,.34,.38))
	effect(Vector3((a+b)*.5,5.498,-.053),Vector2(b-a,1.088),3,Color(.37,.68,.83,.721),-1,part)
	section("Metro07",3)
	vent(44.805,4.033,.346,.624,-4.73,LILAC)
	# Enamel panel backs a prominent round street number.
	var dim:Vector2=art.tex(PIC).get_size()
	var disk=plate(PIC,Vector3(45.985,3.035,.534),Vector2(1.347,1.227),Rect2(Vector2(1740,282)/dim,Vector2(108,106)/dim),24,Color.WHITE,1,part)
	disk.name="Ring07"
	bounce(45.985,3.033,.559,2.457,1.978,Color(.97,.07,.18,.33))
	for x in [45.561,46.412]:
		block(Vector3(x,3.042,.21),Vector3(.08,.132,.58),IRON)
