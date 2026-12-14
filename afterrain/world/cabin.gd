extends "res://afterrain/world/relief.gd"
const PIC="apartment"
const CREAM=Color(.93,.88,.83)
const COOL=Color(.82,.86,.95)
const CASE=Color(.64,.61,.72)

func construct()->void:
	section("Recess",0)
	backfill(PIC,Rect2(21,111,470,489),PLASTER,-.44,Color(.87,.83,.86))
	backfill(PIC,Rect2(508,469,994,131),RIBBED,-.32,Color(.61,.67,.75))
	backfill(PIC,Rect2(1486,145,200,455),RIBBED,-.227,Color(.76,.74,.81))
	# The painted desk protruded just beyond the old pane on the right.
	backfill(PIC,Rect2(1452,340,46,139),RIBBED,-.12,Color(.51,.56,.73))
	# Erase the last leaves outside the glass. The window jamb is rebuilt.
	backfill(PIC,Rect2(509,368,30,106),RIBBED,-.13,Color(.46,.58,.66))
	for x in [4.657,13.438]:
		block(Vector3(x,2.72,.036),Vector3(.123,3.46,.131),IRON)
		block(Vector3(x-.042,2.74,.104),Vector3(.013,3.42,.021),EDGE)
	section("Postcards",1)
	for contour in [
		[168,329,218,325,224,382,171,387],
		[232,345,275,348,272,397,230,394],
		[276,320,345,319,347,359,315,356,312,379,278,380],
		[317,358,365,364,359,420,308,412]]:
		shard(PIC,contour,-.374)
	for a in [[1.78,2.522],[2.319,2.34],[2.846,2.58],[3.14,2.197]]:
		block(Vector3(a[0],a[1],-.356),Vector3(.046,.049,.024),BRASS)
	loft()
	bunk()
	sill()
	desk()
	locker()

func loft()->void:
	section("UpperLockers",2)
	solid(PIC,Rect2(31,117,451,118),2.353,3.366,4.168,1.081,-.328,.339,Color.WHITE,STEEL,CASE)
	solid("joinery",TIMBER,2.084,2.686,2.831,.074,-.409,.242,Color(.75,.71,.74),TIMBER,Color(.69,.64,.64))
	for x in [.871,3.29]:
		bar(Vector3(x,2.651,.124),Vector3(x,2.412,-.373),.049,IRON)
	block(Vector3(4.016,3.345,.197),Vector3(.549,.072,.094),WOOD)
	var hook=room_prop("Coat",4.03,1.677,.264,1.703,Color(.96,.83,.78),8)
	hook.material_override.set_shader_parameter("strength",.147)
	section("ShelfBooks",3)
	cut("Library","linen",Rect2(775,663,732,186),2.593*Vector3.RIGHT+Vector3(0.,2.686,.261),.492,CREAM)
	ivy(1.015,2.739,.303,1.238,Color(.87,.82,.67))
	bounce(2.31,3.33,.291,3.12,.42,Color(1.,.43,.09,.19))
	for x in [.967,2.562,3.31]:
		block(Vector3(x,3.341,.203),Vector3(.445,.031,.072),Color("d48441"))

func bunk()->void:
	section("Bedframe",2)
	solid(PIC,Rect2(48,545,434,49),2.449,.026,4.019,.544,-.24,.885,COOL,STEEL,CASE)
	block(Vector3(2.449,.594,.447),Vector3(4.085,.089,1.161),Color("472f39"))
	block(Vector3(2.449,.583,1.031),Vector3(4.085,.031,.018),Color("90514b"))
	solid("joinery",TIMBER,.672,.027,.889,1.032,-.316,.884,Color(.74,.69,.71),TIMBER,CASE)
	solid(PIC,Rect2(28,474,93,15),.673,1.059,.961,.108,-.339,.998,Color.WHITE,TIMBER,Color(.92,.74,.64))
	contact(2.503,.004,.68,6.11,1.795,.93)
	section("Bedding",3)
	var sheet=cut("Quilt","linen",Rect2(16,201,741,244),Vector3(2.792,.337,1.051),1.243,Color(.86,.89,.97))
	sheet.scale.x=.917
	# Shallow top visible behind the drape, with the cat resting on it.
	block(Vector3(2.72,.85,.332),Vector3(3.37,.46,1.348),Color("2c2d48"))
	section("ReadingLamp",4)
	room_prop("Lamp",.681,1.151,.654,.836,Color(1.,.86,.71))
	contact(.68,1.161,.66,.848,.68)
	bounce(.681,1.561,.766,1.732,1.951,Color(1.,.45,.13,.46))
	bounce(.771,1.861,-.126,2.714,2.409,Color(1.,.46,.14,.44))
	pool(.76,1.64,1.46,3.68,Color(1.,.38,.064,.16))
	section("Matuan",5)
	setpiece.cat=cut("Matuan","matuan",Rect2(31,179,488,429),Vector3(2.163,1.033,1.087),.738,Color(.98,.92,.91),0,2)
	var shadow=bounce(2.171,1.122,1.068,1.281,.259,Color(.022,.016,.031,.76))
	shadow.material_override.render_priority=0
	restrict(2.453,1.955,1.361,.208)

func sill()->void:
	section("WindowSeat",2)
	for i in 3:
		var x=5.469+1.478*i
		solid(PIC,Rect2(793,499,189,81),x,.053,1.468,.978,-.241,.371,Color(.9,.91,.98),STEEL,CASE)
	solid("joinery",TIMBER,6.951,1.031,4.54,.136,-.263,.537,Color(.88,.81,.84),TIMBER,Color(.83,.71,.68))
	block(Vector3(6.95,1.165,.542),Vector3(4.532,.023,.017),Color("b57851"))
	contact(6.924,0.,.399,5.679,1.027,.82)
	section("WindowGarden",3)
	var fern=fitting("fern",5.741,1.143,.283,1.291,Color(.78,.99,.8),15)
	fern.material_override.set_shader_parameter("strength",.49)
	ivy(6.889,1.162,.582,1.49,Color(.92,.96,.72))
	contact(5.75,1.166,.34,1.29,.62,.81)
	contact(6.831,1.166,.41,.87,.54,.93)
	section("Kettle",4)
	# Preserve the distinctive stainless electric kettle and its water gauge.
	shard(PIC,[879,412,898,410,902,405,911,404,911,401,920,401,922,405,934,407,939,414,950,414,955,418,958,445,950,449,944,449,946,443,951,442,948,421,936,421,940,470,885,470,889,424],.364,Color.WHITE,Vector3(0.,-.012,0.))
	contact(8.369,1.167,.293,.859,.533,.87)
	room_prop("Coffee",7.825,1.151,.445,.214,Color(.85,.91,.97))
	cable(Vector3(8.56,1.21,.244),Vector3(9.38,1.224,.17),.033,.024,BLACK)
	restrict(6.952,2.19,.838)

func desk()->void:
	section("WritingDesk",2)
	var x=11.478
	solid("joinery",TIMBER,x,1.274,4.717,.173,-.214,.764,Color(.91,.8,.72),TIMBER,Color(.85,.74,.76))
	block(Vector3(x,1.426,.776),Vector3(4.697,.028,.024),Color("d39466"))
	for k in [9.32,13.65]:
		solid("joinery",OAK,k,.027,.118,1.246,.023,.722,Color(.68,.64,.71),STEEL,CASE)
	contact(x,.002,.537,5.903,1.741)
	for k in [10.507,12.547]:
		cable(Vector3(k,1.35,.016),Vector3(k+.45,.721,-.277),.381,.028,IRON)
	cable(Vector3(11.161,1.253,.075),Vector3(13.13,.761,.046),.65,.048,BLACK)
	section("DeskDrawers",3)
	solid(PIC,Rect2(1031,473,98,118),9.932,.036,.886,1.193,-.111,.603,Color.WHITE,STEEL,CASE)
	solid(PIC,Rect2(1413,469,80,122),13.223,.021,.789,1.218,-.094,.681,Color.WHITE,STEEL,CASE)
	bounce(13.232,1.069,.694,.7,.32,Color(1.,.42,.093,.36))
	section("DualCRT",3)
	monitor(11.278,1.432,.315,1.139,false)
	monitor(12.363,1.432,.275,.951,true)
	section("PersonalEffects",4)
	room_prop("Books",9.557,1.419,.436,.323)
	room_prop("Pens",9.992,1.426,.217,.45)
	room_prop("Cans",10.455,1.423,.547,.614,Color(.93,.93,1.))
	room_prop("Books",12.997,1.43,.189,.263,Color(.91,.92,1.))
	room_prop("Pens",13.41,1.426,.439,.399,Color(.88,.9,.98))
	room_prop("Coffee",11.936,1.422,.634,.202,Color(.96,.94,.97))
	for i in 2:
		solid(PIC,Rect2(1112+24*i,441,20,23),10.361+.215*i,1.224-.054*i,.189,.216,.772,.782,CREAM)
	block(Vector3(11.193,1.46,.636),Vector3(.864,.046,.23),Color("2d3945"))
	for i in 12:
		block(Vector3(10.812+.068*i,1.486,.659),Vector3(.054,.013,.151),Color("857575"))
	for k in [9.56,10.37,11.34,12.45,13.37]:contact(k,1.447,.409,.88,.541)
	section("DeskChair",5)
	var chair=room_prop("Claret",11.793,.0,1.201,1.57,Color(.94,.85,.92))
	contact(11.793,.001,1.197,1.729,1.021,.92)
	reflect_prop(chair,.168,.17)
	restrict(x,2.309,1.09,.24)
	restrict(11.793,.269,1.534,.32)

func monitor(x:float,y:float,z:float,h:float,small:bool)->void:
	var box=Rect2(420,639,293,267) if small else Rect2(54,590,366,316)
	var frame=cut("Terminal","linen",box,Vector3(x,y,z),h,Color(.93,.96,.96))
	var screen=Rect2(460,682,155,127) if small else Rect2(151,634,218,173)
	var scale3=h/box.size.y
	var pos=Vector3(x+(screen.get_center().x-box.get_center().x)*scale3,y+(box.end.y-screen.end.y)*scale3,z+.014)
	var w=screen.size.x*scale3
	crt("linen",screen,pos.x,pos.y,w,screen.size.y*scale3,pos.z)
	block(Vector3(x,y+h*.535,z-.181),Vector3(frame.mesh.size.x*.796,h*.676,.328),Color("4b4550"))
	bounce(pos.x,pos.y+h*.26,z+.07,w*1.58,h*1.22,Color(.14,1.,.89,.129))

func locker()->void:
	section("Locker",2)
	solid(PIC,Rect2(1508,196,116,345),14.322,.019,1.143,3.676,-.156,.57,Color(.93,.93,.99),STEEL,CASE)
	solid("joinery",SHUTTER,14.315,.029,1.107,.137,.569,.586,Color(.82,.77,.76))
	solid(PIC,Rect2(1520,156,90,37),14.319,3.696,.957,.392,-.126,.35,Color(.95,.94,.99))
	contact(14.325,.005,.57,1.626,.855)
	shard(PIC,[1638,293,1661,293,1661,304,1681,307,1680,368,1660,367,1660,344,1639,343],.242)
	cable(Vector3(15.165,4.46,.173),Vector3(15.126,2.894,.215),.206,.021,BLACK)
	section("HighTops",5)
	room_prop("Shoes",14.849,.002,.907,.444,Color(.9,.85,.87))
	contact(14.87,.001,.904,1.287,.636)
	restrict(14.455,.66,1.109,.23)
