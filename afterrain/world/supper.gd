extends "res://afterrain/world/relief.gd"

var dawn:=false
var pic:="avenue"
const UMBER=Color(.69,.63,.65)
const WARM=Color(.97,.90,.84)

func construct()->void:
	dawn=scene=="return"
	pic="daybreak" if dawn else "avenue"
	rear()
	hardware()
	bar_top()
	shelter()
	service()
	sidewalk()
	frontage()

func rear()->void:
	section("Kitchen",0)
	# Nothing from the original stall remains on the wall or street.
	niche(pic,Rect2(398,317,394,295),1.24,TILE,Color(.93,.85,.76) if dawn else Color(.85,.74,.72),TIMBER,Color(.78,.61,.53))
	clean(pic,Rect2(360,505,51,106),Color(.82,.87,.94))
	clean(pic,Rect2(431,240,89,74),Color(.69,.69,.76))
	clean(pic,Rect2(539,161,183,160),Color(.82,.55,.61) if not dawn else Color(1.,.81,.74))
	# Upper air-conditioning units against a finished service chase.
	for cell in [Rect2(348,137,84,59),Rect2(1092,131,93,67),Rect2(1198,124,86,77)]:clean(pic,cell,Color(.7,.73,.83),SHUTTER)
	for x in [5.02,9.56]:
		solid("joinery",OAK,x,.02,.128,2.81,-1.23,-.69,Color(.81,.74,.68),TIMBER,UMBER)
		bar(Vector3(x,2.58,-1.11),Vector3(x,2.58,.13),.105,WOOD)
	# A backsplash, stove and a ledge behind the actual working counter.
	solid("joinery",SHUTTER,7.28,.05,4.43,.98,-1.21,-.625,Color(.71,.65,.67))
	solid("joinery",TIMBER,7.28,1.03,4.43,.086,-1.22,-.57,Color(.85,.74,.67),TIMBER,UMBER)
	block(Vector3(7.25,1.112,-.563),Vector3(4.44,.017,.021),Color("c27b49"))
	for x in [5.91,8.63]:
		block(Vector3(x,1.77,-.84),Vector3(1.25,.046,.43),WOOD)
		block(Vector3(x,1.795,-.61),Vector3(1.28,.027,.038),Color("a6572c"))
		for side in [-1.,1.]:
			bar(Vector3(x+side*.43,1.77,-.667),Vector3(x+side*.43,1.49,-1.18),.029,IRON)
		block(Vector3(x,1.736,-.74),Vector3(1.14,.022,.027),Color("ffb563"))
		bounce(x,1.572,-.61,1.78,.56,Color(1.,.42,.11,.29))
	contact(7.33,.003,.32,5.91,1.68,.84)
	section("Pantry",1)
	# Separate rear shelf and hanging utensils. Their silhouettes travel
	# behind the cloth and cooking pots when looking diagonally into the shop.
	for x in [5.65,5.86,8.34,8.54,8.75,8.99]:
		var key="China" if x<6. or x>8.6 else "Chopsticks"
		detail(key,x,1.796,-.78,.263+.039*sin(x*9.),Color(.87,.67,.54))
	detail("Caddy",6.24,1.8,-.653,.236,Color(.75,.57,.43))
	detail("Ladles",6.72,1.573,-.994,.57,Color(.81,.68,.64))
	detail("Ladles",7.81,1.548,-1.013,.594,Color(.85,.76,.68)).material_override.set_shader_parameter("flip",-1.)
	bar(Vector3(6.44,2.13,-1.038),Vector3(8.07,2.13,-1.038),.031,BRASS)
	detail("Caddy",8.61,1.108,-.68,.219,Color(.72,.56,.49))
	detail("China",5.83,1.11,-.72,.36,Color(.84,.63,.52))
	detail("Brass",7.49,1.105,-.69,.281,Color(.82,.67,.54))
	for x in [6.81,7.09]:
		bar(Vector3(x,1.159,-.951),Vector3(x,1.61,-.954),.038,Color("73482c"))
		bar(Vector3(x,1.61,-.954),Vector3(x+.14,1.61,-.955),.04,Color("935f3d"))
	bounce(7.31,1.62,-.49,3.56,1.91,Color(1.,.39,.12,.19))

func hardware()->void:
	section("Neon",1)
	for x in [6.98,8.42]:
		block(Vector3(x,3.95,.076),Vector3(.036,1.43,.22),IRON)
		for y in [3.37,4.16]:
			block(Vector3(x,y,.206),Vector3(.087,.081,.29),EDGE)
	for y in [3.37,4.16]:
		block(Vector3(7.69,y,.19),Vector3(1.83,.035,.071),Color("3e2431"))
	cable(Vector3(8.41,3.56,.27),Vector3(9.03,4.07,.14),.19,.026,BLACK)
	var neon=cut("Bowl",pic,Rect2(549,165,174,165),Vector3(7.755,3.062,.387),1.798,Color.WHITE,20,1)
	neon.scale.x=1.067
	bounce(7.65,3.66,.256,3.34,2.13,Color(1.,.13,.04,.38))
	bounce(7.66,4.23,.312,1.87,1.71,Color(1.,.066,.034,.22))
	section("Condensers",2)
	var sun=Color(1.,.83,.68) if dawn else Color(.81,.88,.98)
	vent(5.885,3.244,.544,.811,4.2,Color(1.,.79,.67) if dawn else Color(.99,.82,.79))
	vent(4.824,4.461,.407,.693,4.69,sun)
	vent(14.02,4.473,.48,.741,6.14,sun)
	vent(15.243,4.443,.428,.797,-5.4,sun)
	cable(Vector3(5.68,3.39,.043),Vector3(5.14,3.91,.061),.154,.026,BLACK)
	for x in [5.071,9.411]:
		block(Vector3(x,3.649,.048),Vector3(.072,1.011,.127),IRON)

func bar_top()->void:
	section("Counter",2)
	solid("joinery",TIMBER,7.385,.027,4.076,.977,-.181,.442,Color(.87,.81,.84),TIMBER,UMBER)
	solid("joinery",TIMBER,7.385,1.004,4.28,.107,-.323,.583,Color(1.,.91,.84),TIMBER,Color(1.,.84,.71))
	block(Vector3(7.385,1.098,.59),Vector3(4.279,.022,.021),Color("e09a5f"))
	block(Vector3(7.385,.992,.475),Vector3(4.091,.042,.092),Color("34131a"))
	for x in [5.55,7.38,9.215]:
		solid("joinery",OAK,x,.041,.113,.956,.425,.488,Color(.88,.78,.74),TIMBER,UMBER)
		for y in [.146,.879]:
			block(Vector3(x,y,.499),Vector3(.026,.025,.014),BRASS)
	for x in [5.72,6.67,7.84,8.99]:
		bar(Vector3(x,.194,.536),Vector3(x,.194,.821),.037,Color("452a2a"))
	bar(Vector3(5.7,.194,.764),Vector3(9.,.194,.764),.05,Color("906141"))
	bar(Vector3(5.7,.211,.777),Vector3(9.,.211,.777),.014,Color("cf8751"))
	restrict(7.344,2.199,.939,.21)


func shelter()->void:
	section("Eaves",3)
	# The corrugated canopy slopes from the building to the street. A true
	# underside, end caps and knee braces remain visible at the camera limits.
	var a=Vector3(4.917,3.165,-.012)
	var b=Vector3(9.72,3.165,-.012)
	var reach=Vector3(0.,-.327,1.275)
	face(pic,Rect2(404,328,383,30),a,b,b+reach,a+reach)
	var eave=Color(.83,.66,.68)
	solid("joinery",TIMBER,7.31,2.732,4.79,.112,-.119,1.267,eave,TIMBER,UMBER)
	solid("joinery",SHUTTER,7.31,3.138,4.762,.07,-.017,.094,Color(.77,.66,.74))
	for side in [a,b]:
		bar(side,side+reach,.055,Color("293043"),.079)
		bar(side+Vector3.DOWN*.028,side+reach+Vector3.DOWN*.029,.029,Color("b46341"))
	for j in 9:
		var x=5.156+j*.54
		block(Vector3(x,2.702,.47),Vector3(.078,.135,1.604),Color("653522"))
		block(Vector3(x,2.722,1.283),Vector3(.093,.077,.043),Color("3a2023"))
		block(Vector3(x,2.746,1.301),Vector3(.082,.014,.018),BRASS)
	for x in [5.19,9.43]:
		solid("joinery",OAK,x,.019,.154,2.684,.642,.862,WARM,TIMBER,UMBER)
		solid("joinery",TIMBER,x,.0,.185,.184,.624,.889,Color(.55,.55,.61))
		block(Vector3(x,2.616,.754),Vector3(.199,.106,.287),Color("612d24"))
		block(Vector3(x,2.565,.757),Vector3(.196,.026,.297),BRASS)
		bar(Vector3(x,2.141,.815),Vector3(x,2.695,1.218),.09,Color("5e3025"),.092)
		bar(Vector3(x,2.015,.667),Vector3(x,2.695,.041),.069,Color("4f2921"))
		block(Vector3(x+.056,1.44,.864),Vector3(.012,2.24,.015),Color("d57846"))
		contact(x,0.,.744,.72,.71)
	for x in [5.99,7.33,8.67]:
		block(Vector3(x,2.683,.51),Vector3(1.01,.06,.19),IRON)
		block(Vector3(x,2.642,.516),Vector3(.941,.027,.168),Color("ffce71"))
		bounce(x,2.536,.61,1.83,.681,Color(1.,.54,.17,.46))
		effect(Vector3(x,1.888,.507),Vector2(1.56,1.5),9,Color(1.,.53,.19,.12),0,part)
	section("Noren",4)
	bar(Vector3(5.247,2.419,.473),Vector3(9.4,2.419,.473),.039,BRASS)
	for x in [5.311,9.299]:
		bar(Vector3(x,2.455,.475),Vector3(x,2.743,.475),.034,IRON)
	for i in 9:
		var x=5.573+i*.4324
		var curtain=hang("cloth",x,2.508,.51,.677+.022*sin(i*3.71),.024,1.39,Color(.95,.76,.68))
		curtain.scale.x=1.067
	section("Lanterns",5)
	for i in 5:
		var x=5.658+i*.845
		var z=1.131+.049*sin(i*1.46)
		var top=2.767-.032*absf(i-2.)
		block(Vector3(x,2.752,z),Vector3(.048,.125,.058),BRASS)
		hang("lantern",x,top,z,.798,.068,1.67+i*.076,Color(1.,.98,.94))
		pool(x,2.58,1.12,4.13,Color(1.,.37,.061,.243))

func service()->void:
	section("Service",3)
	for entry in [
		["China",5.53,.09,.403],["Chopsticks",5.897,.178,.482],["Caddy",6.269,.36,.281],
		["China",6.58,.082,.289],["Soup",7.093,.017,.44],["Brass",7.836,.095,.384],
		["Teapot",8.249,.09,.322],["Caddy",8.546,.386,.26],["China",8.92,.07,.452],
		["Chopsticks",9.197,.226,.36],["Noodles",7.515,.441,.205],["Noodles",8.968,.434,.172]]:
		var x:float=entry[1]
		var z:float=entry[2]
		var h:float=entry[3]
		var tint=Color(1.,.92,.81) if dawn else Color(1.,.83,.69)
		var obj=detail(entry[0],x,1.094,z,h,tint)
		contact(x,1.107,z,obj.mesh.size.x*1.29,.36,.83)
	for x in [7.093,7.836]:
		bounce(x,1.349,.401,1.031,.874,Color(1.,.39,.11,.12))
	d.steam.append(Vector3(7.094,1.469,.04))
	d.steam.append(Vector3(7.519,1.279,.452))

func sidewalk()->void:
	var tint=Color(1.,.91,.79) if dawn else Color(.87,.89,.97)
	section("Curb",4)
	# A discarded can and a crate no longer share the painted backdrop.
	var beer=fitting("crate",4.656,.002,.642,1.099,tint)
	contact(4.63,.001,.648,1.23,.91)
	reflect_prop(beer,.25)
	var pail=detail("Can",5.523,.0,.893,.715,tint)
	contact(5.52,.002,.91,.936,.589)
	reflect_prop(pail,.32)
	restrict(4.63,.26,.956,.22)
	restrict(5.512,.186,1.231,.224)
	for i in 3:
		section("Stool%d"%(i+1),5)
		var x:float=[6.202,6.979,8.713][i]
		var z:float=[1.151,.999,1.271][i]
		var stool=detail("Stool",x,-.004,z,.791,tint)
		contact(x,.0,z,.906,.548,.97)
		contact(x-.043,.002,z+.052,.515,.25,.95)
		reflect_prop(stool,.45)
		restrict(x,.112,z+.297,.311)
		# Soft displaced occlusion on the timber directly behind the seat.
		bounce(x+.057,.577,.455,.801,.799,Color(.05,.011,.043,.57))

func frontage()->void:
	# Street entrance, planters and the readers stand off the masonry.
	section("CivicWall",0)
	# Finish the masonry and the drain chase behind both trees. Nothing
	# on these surfaces follows the separately animated foliage.
	clean(pic,Rect2(875,436,64,175),Color(.83,.79,.77),STEEL)
	for area in [Rect2(936,436,188,175),Rect2(1673,488,79,124)]:
		open(pic,area)
		var top=coord(pic,area.position.x,area.position.y)
		var end=coord(pic,area.end.x,area.end.y)
		var middle=(top.x+end.x)*.5
		var width=end.x-top.x
		fascia("plaster",RIBBED,middle,-.05,width+.09,top.y+.11,-.018,Color(1.38,1.47,1.6) if dawn else Color(1.24,1.34,1.44))
		block(Vector3(middle,top.y,.03),Vector3(width+.063,.059,.13),Color("29343d"))
		block(Vector3(middle,top.y+.024,.099),Vector3(width+.061,.018,.023),Color("637077"))
		block(Vector3(middle,.123,.043),Vector3(width+.072,.247,.184),IRON)
		for sign3 in [-1.,1.]:
			block(Vector3(middle+sign3*width*.49,top.y*.5,.022),Vector3(.039,top.y,.114),Color("2b3442"))
	for x in [11.121,11.365]:
		pipe(Vector3(x,.077,.089),Vector3(x,3.913,.089),.068,Color("1b1c2b"),Color("657484"))
		pipe(Vector3(x,.082,.088),Vector3(x,.082,-.091),.073,Color("27212a"),Color("ac7354"),false)
	solid(pic,Rect2(893,402,29,48),11.122,1.688,.353,.539,-.02,.209,Color(.91,.93,.97))
	clean(pic,Rect2(1214,454,40,157),Color(.74,.88,.84),STEEL)
	clean(pic,Rect2(1553,454,35,157),Color(.74,.88,.84),STEEL)
	clean(pic,Rect2(1234,267,335,92),Color(.54,.64,.72),SHUTTER)
	clean(pic,Rect2(0,499,107,114),Color(.79,.71,.71),STEEL)
	section("CivicSign",2)
	solid(pic,Rect2(1239,269,325,87),17.168,2.731,4.019,.963,-.02,.531,Color.WHITE,STEEL,Color(.58,.73,.77))
	block(Vector3(17.168,3.611,.567),Vector3(2.649,.031,.082),Color("9effe3"))
	bounce(17.168,3.554,.618,4.841,.914,Color(.07,.98,.76,.33))
	for side in [-1.,1.]:
		var px=17.164+side*1.79
		bar(Vector3(px,2.449,.032),Vector3(px,2.762,.451),.089,IRON)
	section("Gardens",3)
	var bright=Color(1.,.91,.82) if dawn else Color(.78,.82,.9)
	var shrub=street_prop("Planter",12.346,-.013,.47,1.808,bright,15)
	shrub.material_override.set_shader_parameter("strength",.45)
	contact(12.35,.003,.51,3.039,1.097)
	reflect_prop(shrub,.196)
	var fern=fitting("fern",13.713,.014,.571,1.026,bright,15)
	contact(13.727,.001,.611,1.61,.848)
	reflect_prop(fern,.175)
	var pot=street_prop("Planter",20.98,.003,.584,1.322,bright,15)
	pot.scale.x=.823
	pot.material_override.set_shader_parameter("strength",.427)
	contact(20.976,.0,.56,1.745,.924)
	reflect_prop(pot,.207)
	restrict(12.372,.867,.847,.21)
	restrict(20.97,.427,.857,.25)
	section("AccessReaders",4)
	for side in [-1.,1.]:
		var x=17.162+side*1.894
		var terminal=street_prop("Reader",x,-.012,.755,1.651,bright)
		if side>0.:terminal.material_override.set_shader_parameter("flip",-1.)
		solid("joinery",STEEL,x,.074,.439,1.323,.061,.71,Color(.63,.78,.83),STEEL,Color(.62,.76,.84))
		bounce(x,1.298,.791,1.02,1.063,Color(.06,.92,.87,.34))
		contact(x,.003,.693,1.294,1.027)
		reflect_prop(terminal,.253)
		restrict(x,.166,1.043,.217)
	section("Produce",3)
	for i in 3:
		var box=Rect2(13,574,64,32) if i==0 else Rect2(10,505,44,34)
		var w=.879 if i==0 else .627
		solid(pic,box,.492,.008+i*.355,w,.35,-.012,.524-i*.081,Color.WHITE,STEEL,Color(.86,.65,.49))
	solid(pic,Rect2(74,541,27,61),1.091,.003,.41,.652,-.038,.341,Color.WHITE,STEEL,Color(.8,.74,.68))
	contact(.752,.0,.51,1.86,.843)
