extends "res://afterrain/world/relief.gd"
const PIC="laundry"
const PAINT=Color(.89,.79,.69)
const AMBER=Color(.98,.86,.74)
const GOLD=Color("f4945d")
const LACE={
	"Drape":Rect2(150,29,222,467),"Towels":Rect2(553,144,403,291),
	"LuckyCat":Rect2(1135,79,293,379),"Dome":Rect2(69,597,407,328),
	"Seat":Rect2(586,546,353,442),"Receiver":Rect2(1023,647,471,265)
}
func laundry_item(id:String,x:float,y:float,z:float,h:float,tone:=Color.WHITE,mode:=0)->MeshInstance3D:
	return cut(id,"lace",LACE[id],Vector3(x,y,z),h,tone,mode)

func construct()->void:
	section("EveningPlaster",0)
	backfill(PIC,Rect2(224,66,544,234),SAGE,-.47,Color(.84,.77,.71))
	# The high light and the hinged door share the actual evening skyline.
	open(PIC,Rect2(10,92,182,61))
	var transom=effect(Vector3(1.003,4.582,-.097),Vector2(1.839,.633),3,Color(.99,.53,.37,.89),-14,part)
	transom.material_override.set_shader_parameter("wet",.0)
	for px in [.092,1.913]:
		block(Vector3(px,4.585,-.114),Vector3(.072,.679,.316),Color("442c32"))
	for h in [4.275,4.878]:
		block(Vector3(1.004,h,-.122),Vector3(1.888,.054,.324),Color("3f2c33"))
	backfill(PIC,Rect2(272,290,499,303),RIBBED,-.403,Color(.86,.73,.63))
	backfill(PIC,Rect2(771,377,729,216),SAGE,-.44,Color(.71,.71,.61))
	backfill(PIC,Rect2(1494,379,466,218),RIBBED,-.42,PAINT)
	backfill(PIC,Rect2(1572,61,389,330),SAGE,-.56,Color(.85,.82,.73))
	backfill(PIC,Rect2(1790,1,176,95),SAGE,-.31,Color(.72,.71,.64))
	backfill(PIC,Rect2(1544,256,44,123),SAGE,-.212,Color(.82,.79,.71))
	for x in [2.897,4.373,6.486,7.352,16.716,18.979]:
		var pipe=Color("533734")
		bar(Vector3(x,.1,-.19),Vector3(x,5.154,-.19),.036,pipe)
		bar(Vector3(x,5.132,-.19),Vector3(x,5.132,.134),.036,pipe)
		for y in [1.21,3.027,4.689]:
			block(Vector3(x,y,-.194),Vector3(.086,.063,.115),Color("41272b"))
	fenestration()
	machines()
	shelving()
	watching()
	counter()

func fenestration()->void:
	section("Frame",1)
	# The original drawn curtains were opaque. The entire opening behind
	# both drapes now shows the same continuous rail line as the middle.
	solid("joinery",TIMBER,11.69,1.991,8.143,.117,-.329,.166,Color(.91,.81,.76),TIMBER,PAINT)
	for x in [7.627,15.631]:
		solid("joinery",OAK,x,2.023,.137,3.025,-.131,.077,Color(.76,.72,.71),TIMBER,PAINT)
	bar(Vector3(7.394,4.972,.443),Vector3(15.955,4.972,.443),.045,Color("8f572f"))
	for x in [7.435,11.706,15.83]:
		bar(Vector3(x,4.986,.003),Vector3(x,4.986,.476),.055,WOOD)
	section("Lace",3)
	for i in 2:
		var x=8.15+i*6.966
		var drape=laundry_item("Drape",x,1.764,.443,3.28,Color(1.,.91,.89,.805),8)
		drape.scale.x=.816
		drape.material_override.set_shader_parameter("strength",.89)
		drape.material_override.set_shader_parameter("flip",1. if i==0 else -1.)
		bounce(x,3.58,.253,1.32,3.217,Color(1.,.54,.22,.25))

func machines()->void:
	section("ControlBoxes",1)
	backfill(PIC,Rect2(208,286,65,183),SAGE,-.159,PAINT)
	trace(PIC,Rect2(215,296,40,43),.326,Color.WHITE)
	trace(PIC,Rect2(214,362,46,70),.368,Color.WHITE)
	shard(PIC,[225,417,248,417,247,460,225,458],.387)
	bounce(2.31,2.65,.369,.601,.497,Color(.61,1.,.48,.27))
	# Separate drums, cabinet bodies, controls and door glasses.
	for i in 3:
		var x:float=[3.526,5.244,6.92][i]
		var width:float=[1.603,1.741,1.522][i]
		var z:float=[.712,.839,.681][i]
		var src:Rect2=[Rect2(278,294,159,281),Rect2(443,294,172,281),Rect2(623,294,146,281)][i]
		var middle=Vector2([353.,528.8,692.][i],[421.5,419.,422.5][i])
		var radius:float=[53.3,58.2,50.3][i]
		section("Washer%d"%(i+1),2)
		var base=.119
		var height=2.783
		var trim=202. if i==1 else src.size.y
		var top=src
		top.size.y=trim
		var hh=height*trim/src.size.y
		solid(PIC,top,x,base+height-hh,width,hh,-.327,z,Color.WHITE,STEEL,Color(.94,.78,.65))
		if i==0:
			# A clean enamel strip replaces the leaf formerly painted across
			# the left machine at the bottom of the old climbing plant.
			fascia(PIC,Rect2(311,294,38,23),x-width*.5+.175,base+height-.226,.35,.228,z+.004)
			block(Vector3(x-width*.5+.178,2.702,z+.012),Vector3(.143,.038,.016),Color("512b2b"))
		if i==1:
			solid(PIC,Rect2(445,507,71,65),x,base,width,height-hh+.002,-.327,z+.002,Color.WHITE,STEEL,PAINT)
		for side in [-1.,1.]:
			block(Vector3(x+width*.404*side,.054,z*.488),Vector3(.162,.123,z*.948),Color("3f302c"))
		block(Vector3(x,.107,z*.485),Vector3(width-.017,.084,z*.956),Color("423033"))
		block(Vector3(x,2.894,z-.011),Vector3(width,.014,.033),Color("ffca7a"))
		contact(x,.0,z*.73,width*1.773,1.95,.95)
		var center=Vector3(x+width*(middle.x-src.get_center().x)/src.size.x,base+height*(src.end.y-middle.y)/src.size.y,z+.021)
		var unit=radius*2.*height/src.size.y
		section("Porthole%d"%(i+1),3)
		var cell=Rect2((middle-Vector2.ONE*radius)/art.tex(PIC).get_size(),Vector2.ONE*radius*2./art.tex(PIC).get_size())
		var rotor=plate(PIC,center,Vector2.ONE*unit,cell,11,Color(.93,.93,.96),1,part)
		rotor.material_override.set_shader_parameter("strength",[1.26,-1.99,.91][i])
		setpiece.roots.append(rotor)
		var door=effect(center+Vector3.BACK*.069,Vector2.ONE*(unit+.289),22,Color(.94,.81,.73,.97),2,part)
		door.name="ConvexGlass"
		bounce(center.x+.213,center.y+.268,z+.103,.607,.412,Color(1.,.93,.76,.19))
		var lens=bounce(x+.268,2.687,z+.079,.204,.123,Color(1.,.33,.046,.89))
		setpiece.lamps.append([lens,1.92+i,.99+i,.18])
		block(Vector3(x+width*.387,center.y,z+.081),Vector3(.079,.288,.087),Color("573b33"))
		block(Vector3(x+width*.38,center.y,z+.13),Vector3(.061,.26,.024),Color("c28f62"))
		restrict(x,width*.5-.079,z+.284,.139)
	section("LaundrySeat",5)
	var chair=laundry_item("Seat",5.594,-.021,1.262,1.084,Color(.94,.88,.85))
	contact(5.571,.003,1.224,1.46,1.03,.91)
	restrict(5.592,.209,1.538,.334)
	reflect_prop(chair,.215,.16)


func shelving()->void:
	section("WallRacks",1)
	for a in [[3.496,3.477,2.14],[5.819,3.787,3.183],[17.693,3.774,3.79]]:
		var x:float=a[0]
		var y:float=a[1]
		var w:float=a[2]
		solid("joinery",TIMBER,x,y,w,.091,-.397,.473,Color(.98,.86,.81),TIMBER,PAINT)
		block(Vector3(x,y+.086,.482),Vector3(w,.021,.019),GOLD)
		for side in [-1.,1.]:
			var px=x+side*w*.403
			bar(Vector3(px,y,.36),Vector3(px,y-.32,-.231),.036,WOOD)
			block(Vector3(px,y-.207,-.297),Vector3(.098,.433,.157),IRON)
	section("HungLamp",3)
	bar(Vector3(5.277,3.787,.553),Vector3(5.277,3.498,.553),.031,BLACK)
	bar(Vector3(5.277,3.797,.567),Vector3(5.277,3.797,.29),.034,WOOD)
	laundry_item("Dome",5.278,2.982,.614,.652)
	bounce(5.246,3.117,.732,1.992,1.381,Color(1.,.58,.14,.47))
	effect(Vector3(5.271,2.648,.961),Vector2(1.802,1.028),9,Color(1.,.65,.29,.27),2,part)
	section("WarmLinen",3)
	for x in [2.84,6.94,16.078,19.012]:
		ivy(x,3.568 if x<3. else 3.873,.523,1.716 if x<6. or x>18. else 1.526,Color(.95,.86,.65))
	detail("Linen",3.798,3.552,.241,.716,AMBER)
	detail("Linen",4.953,3.862,.262,.878,Color(.91,.85,.73))
	for x in [5.785,6.234,18.288]:
		laundry_item("Towels",x,3.864,.309,.388,AMBER)
	laundry_item("Towels",6.209,4.237,.287,.322,Color(.94,.81,.76))
	var fan=room_prop("Fan",17.227,3.851,.26,1.291,AMBER)
	var p=Vector3(fan.position.x-.006,4.671,.291)
	var fan_blades=effect(p,Vector2.ONE*.767,10,Color(.21,.36,.35,.85),1,part)
	fan_blades.material_override.set_shader_parameter("strength",-7.96)
	effect(p+Vector3.BACK*.022,Vector2.ONE*.848,21,Color(.98,.86,.71,.894),2,part)
	contact(17.227,3.871,.29,.896,.747)
	cable(Vector3(17.32,3.892,.16),Vector3(16.131,3.068,-.249),.401,.019,WOOD)

func watching()->void:
	section("WaitingBench",3)
	var bench=cut("GreenBench","linen",Rect2(787,152,726,289),Vector3(11.227,-.016,.764),1.778,Color(.93,.96,.87))
	bench.scale.x=1.038
	contact(11.26,.003,.684,6.346,1.861,.91)
	for x in [9.179,11.217,13.305]:
		block(Vector3(x,.266,.294),Vector3(.106,.521,.133),Color("493431"))
		bar(Vector3(x,.577,.073),Vector3(x,.577,.715),.099,Color("4f3f30"))
		contact(x,.003,.694,.585,.634)
	restrict(11.243,2.136,1.082,.296)
	section("Scarf",4)
	var scarf=room_prop("Scarf",12.474,.403,.852,.796,Color(1.,.91,.74),8)
	scarf.scale.x=1.255
	scarf.material_override.set_shader_parameter("strength",.104)
	section("Baskets",5)
	for i in 2:
		var x:float=[8.237,14.211][i]
		var z:float=[1.076,1.192][i]
		var h:float=[1.16,1.063][i]
		var basket=detail("Linen",x,.007,z,h,AMBER if i==0 else Color(.96,.81,.72))
		if i==1:basket.material_override.set_shader_parameter("flip",-1.)
		reflect_prop(basket,.162,.18)
		contact(x,.0,z,1.642,.893,.91)
		restrict(x,.266,z+.29,.297)

func counter()->void:
	section("LostAndFound",1)
	solid("plaster",PLASTER,17.628,2.069,1.931,1.423,-.417,.013,Color(.96,.83,.71),TIMBER,PAINT)
	for x in [16.662,18.594]:
		solid("joinery",OAK,x,2.043,.058,1.458,-.078,.056,Color(.93,.83,.7),TIMBER,PAINT)
	for y in [2.054,3.47]:
		block(Vector3(17.627,y,.021),Vector3(1.951,.047,.104),Color("764133"))
	section("Receipts",2)
	for contour in [
		[1687,268,1713,267,1717,317,1689,318],[1737,250,1765,255,1756,298,1728,291],
		[1717,307,1744,303,1748,349,1720,353],[1772,286,1799,294,1784,344,1759,336],
		[1799,257,1826,263,1821,310,1795,307],[1821,280,1850,278,1853,326,1822,328]]:
		shard(PIC,contour,.066+.017*sin(contour[0]))
	trace(PIC,Rect2(1619,285,23,27),.172,Color.WHITE,TIMBER,-.371)
	section("ServiceCounter",3)
	for x in [16.077,18.297]:
		solid("plaster",DRAWERS,x,.137,2.214,1.52,-.382,.567,Color(.93,.88,.81),TIMBER,PAINT)
	solid("joinery",TIMBER,17.282,.018,4.879,.136,-.286,.589,Color(.72,.64,.65),TIMBER,PAINT)
	solid(PIC,Rect2(1515,414,214,17),17.264,1.638,4.919,.167,-.422,.811,Color.WHITE,TIMBER,Color(.96,.79,.71))
	block(Vector3(17.267,1.798,.819),Vector3(4.926,.021,.021),Color("ffd481"))
	contact(17.263,.005,.628,6.141,1.734)
	restrict(17.29,2.319,1.061,.208)
	section("Radio",4)
	laundry_item("Receiver",15.957,1.782,.528,.582)
	contact(15.952,1.802,.526,1.465,.537)
	bar(Vector3(15.721,2.321,.459),Vector3(16.548,2.809,.436),.017,Color("ffc97c"))
	block(Vector3(16.553,2.819,.436),Vector3(.04,.04,.039),Color("ffdb91"))
	var tuner=bounce(15.946,2.194,.573,.621,.241,Color(1.,.71,.22,.49))
	setpiece.lamps.append([tuner,2.177,4.18,.24])
	section("Keepsakes",5)
	shard(PIC,[1682,414,1687,408,1684,402,1690,399,1692,390,1701,385,1704,376,1708,376,1710,385,1719,389,1723,400,1729,408,1726,413],.626,Color.WHITE,Vector3(-.139,.081,0.))
	laundry_item("LuckyCat",18.617,1.789,.398,.743)
	contact(18.61,1.8,.441,.759,.677)
	ivy(17.852,1.833,.875,1.273,Color(.91,.84,.67))
	laundry_item("Towels",19.196,1.771,.506,.343,AMBER)
	room_prop("Coffee",17.187,1.798,.47,.244,AMBER)
