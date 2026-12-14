extends "res://afterrain/world/joints.gd"
# Shared body plan for street, traversal and combat. Pivots are in pose
# units. UVs stay in the two native atlases (1 pose unit = 5.24 mm).
const UNIT=2.36/450.
const DISTANT=Color(.68,.74,.87)
const CALF=81.5
const THIGH=76.5
const ARM=45.
const FORE=49.
const REACH=ARM+FORE
const BACKWARD=Vector3(-.98,.56,.04)
var uniformed:=false
var pony_yaw:=.24
var pony_end:=.20
var pony_speed:=.0
var hair_set:=false
var socket:=Vector3.ZERO
var pony_anchor:=Vector3.ZERO

func panel_scale(id:String,a:Vector2,b:Vector2,l:float,top:float,r:float,bottom:float,w:float,c:=Color.WHITE)->void:
	panel(id,a,b,l,top,r,bottom,c)
	rescale(id,w)

func rescale(id:String,w:float)->void:
	var band:Vector2i=bones[id]
	for j in range(band.x,band.y):bind[j].y*=w

func bodice(id:String,a:Vector2,b:Vector2,points:Array,w:float,c:=Color.WHITE)->void:
	piece(id,a,b,points,c)
	rescale(id,w)

func bind_side(kit:bool,blades:bool)->void:
	uniformed=kit
	tile=Vector2.ZERO
	rig_mat.set_shader_parameter("rim",Color("8ccaf9").lightened(.08))
	bind_hair()
	for j in 2:
		var k=str(j)
		var c=DISTANT if j==0 else Color.WHITE
		if kit:
			panel_scale("boot"+k,Vector2(738,822),Vector2(864,822),682,790,887,928,.31,c)
			panel_scale("shin"+k,Vector2(499,672),Vector2(483,899),432,638,560,930,.254,c)
			panel_scale("leg"+k,Vector2(183,712),Vector2(197,898),107,651,269,933,.265,c)
		else:
			panel_scale("boot"+k,Vector2(823,827),Vector2(953,827),766,792,983,934,.313,c)
			panel_scale("shin"+k,Vector2(560,675),Vector2(533,896),474,636,618,925,.235,c)
			if j==0:panel_scale("leg"+k,Vector2(1361,710),Vector2(1374,896),1273,643,1455,932,.239,c)
			else:panel_scale("leg"+k,Vector2(190,710),Vector2(207,896),106,644,286,930,.247,c)
		if j==0:bind_arm(k,kit,blades,c)
	if kit:
		bind_turns()
		panel_scale("belt",Vector2(1385,289),Vector2(1388,197),1282,159,1485,366,.27)
		panel_scale("head",Vector2(264,262),Vector2(261,93),125,40,399,293,.242)
	else:
		bind_turns()
		panel_scale("belt",Vector2(1384,287),Vector2(1392,191),1278,156,1494,363,.262)
		panel_scale("head",Vector2(281,261),Vector2(278,92),141,28,420,294,.235)
	bind_arm("1",kit,blades,Color.WHITE)

func bind_arm(k:String,kit:bool,blades:bool,c:Color)->void:
	if kit:
		panel_scale("upper"+k,Vector2(259,438),Vector2(246,595),194,376,320,627,.247,c)
		panel_scale("fore"+k,Vector2(622,441),Vector2(635,596),578,409,675,628,.257,c)
		panel_scale("palm"+k,Vector2(1383,444),Vector2(1401,589),1342,412,1449,620,.199,c)
		if blades:
			var y=739. if k=="0" else 851.
			var tip=1591. if k=="0" else 1620.
			panel_scale("blade"+k,Vector2(1093,y),Vector2(tip,y-8.),1008,y-43.,tip+9.,y+42.,.263,Color("cdfaff") if k=="0" else Color.WHITE)
			panel_scale("fist"+k,Vector2(963,522),Vector2(1040,518),936,459,1104,577,.215,c)
	else:
		panel_scale("upper"+k,Vector2(250,430),Vector2(239,592),182,370,323,627,.25,c)
		panel_scale("fore"+k,Vector2(628,436),Vector2(642,597),573,400,687,627,.251,c)
		panel_scale("palm"+k,Vector2(1394,443),Vector2(1416,590),1349,401,1458,620,.183,c)

# The ponytail is a subdivided ribbon. The last third inherits a delayed
# tangent, allowing the tips to settle independently of the head.
func bind_hair()->void:
	var a=Vector2(754.,44.) if uniformed else Vector2(765.,45.)
	var b=Vector2(545.,371.) if uniformed else Vector2(551.,363.)
	var axis=a.direction_to(b)
	var normal=Vector2(-axis.y,axis.x)
	var start=coords.size()
	for y in 12:
		for x in 8:
			var pt=Vector2(461.+x*48.,2.+y*36.6)
			coords_uv.push_back(pt/tex_size)
			coords.push_back(Vector3.ZERO)
			bind.push_back(Vector2((pt-a).dot(axis)/a.distance_to(b),(pt-a).dot(normal)*.292))
			hues.push_back(Color(.91,.95,1.))
			if x>0 and y>0:
				var i=coords.size()-1
				faces.append_array(PackedInt32Array([i-9,i-8,i,i-9,i,i-1]))
	bones["hair"]=Vector2i(start,coords.size())

func hair_motion(knot:Vector3,angle:float,curl:float,dt:float)->void:
	pony_anchor=knot
	if not hair_set or dt<=.0 or dt>.085:
		pony_yaw=angle
		pony_speed=.0
		pony_end=angle+curl
		hair_set=true
	else:
		pony_speed+=((angle-pony_yaw)*357.-pony_speed*26.3)*dt
		pony_yaw+=pony_speed*dt
		pony_end=lerpf(pony_end,angle+curl-pony_speed*.054,1.-exp(-dt*9.4))
	var band:Vector2i=bones["hair"]
	var start=Vector3(-sin(pony_yaw),cos(pony_yaw),0.)
	var tail=Vector3(-sin(pony_end),cos(pony_end),0.)
	for i in range(band.x,band.y):
		var u=bind[i].x
		var rail=start.lerp(tail,clampf(u*.62,0.,.76)).normalized()
		var transverse=start.lerp(tail,clampf(u,.0,1.)).normalized()
		var p=knot+rail*(120.*u)+Vector3(-transverse.y,transverse.x,0.)*bind[i].y
		coords[i]=Vector3((p.x-origin_x)*side,sole_y-p.y,p.z)*scale_unit

func spine(hips:Vector3,neck:Vector3,face_angle:float,lean:float,yaw:float,hair_angle:float,curl:float,dt:float)->void:
	var up=Vector3(sin(face_angle),-cos(face_angle),0.)
	var axis=Vector3(cos(face_angle),sin(face_angle),0.)
	var head=neck+Vector3(1.,.8,5.)
	var knot=head+up*37.-axis*14.+Vector3(0.,0.,-28.)
	hair_motion(knot,hair_angle,curl,dt)
	var waist=hips+Vector3(13.*sin(lean),-18.,.3)
	var mid=neck+Vector3(0.,2.4,.5)
	var view=0 if absf(yaw)<.54 else (1 if yaw<.0 else 2)
	var right_axis=Vector3(cos(lean),sin(lean),0.)
	var shoulder_offset=[-9.,-19.,15.][view] if uniformed else [-5.,-17.,14.][view]
	socket=waist.lerp(mid,.747 if uniformed else .772)+right_axis*shoulder_offset
	for j in 3:
		if view==j:joint("torso"+str(j),waist,mid,1.+.09*absf(yaw))
		else:joint("torso"+str(j),waist,waist,.0)
	joint("belt",hips+Vector3(0.,.0,2.),hips+Vector3(1.+lean*13.,-24.,2.),1.+.12*absf(yaw))
	joint("head",head,head+up*41.5)

func shoes(k:String,hip:Vector3,knee:Vector3,ankle:Vector3,roll:float)->void:
	joint("leg"+k,hip,knee)
	joint("shin"+k,knee,ankle)
	joint("boot"+k,ankle,ankle+Vector3(35.7*cos(roll),35.7*sin(roll),.0))

func sleeve(k:String,shoulder:Vector3,elbow:Vector3,wrist:Vector3,fingers:Vector3)->void:
	joint("upper"+k,shoulder,elbow)
	joint("fore"+k,elbow,wrist)
	joint("palm"+k,wrist,fingers)

func orbit(base:Vector3,length:float,angle:float)->Vector3:
	return base+Vector3(sin(angle)*length,cos(angle)*length,0.)


func bind_depth(back:bool)->void:
	tile=Vector2(815. if back else 273.,0.)
	var full=1. if uniformed else 1.04
	for j in 2:
		var k=str(j)
		var sign_x=-1. if j==0 else 1.
		var hip=sign_x*30.
		var knee=sign_x*40.
		var foot=sign_x*54.
		bodice("leg"+k,Vector2(hip,328),Vector2(knee,470),symmetric([1,309,53,294,69,335,75,377,78,423,64,494,19,496,4,436,1,365],sign_x),.496)
		bodice("shin"+k,Vector2(knee,470),Vector2(foot,646),symmetric([14,451,69,450,85,536,78,584,74,658,32,663,24,594,14,523],sign_x),.495)
		panel_scale("boot"+k,Vector2(foot,646),Vector2(foot+sign_x*6.,707.),foot-40.,621.,foot+40.,719.,.5)
		var shoulder=sign_x*53.
		var elbow=sign_x*74.
		var wrist=sign_x*96.
		bodice("upper"+k,Vector2(shoulder,164),Vector2(elbow,247),symmetric([36,140,61,137,74,154,85,192,99,244,100,262,59,270,49,228,42,192],sign_x),.506*full)
		bodice("fore"+k,Vector2(elbow,247),Vector2(wrist,353),symmetric([55,230,88,225,114,308,126,385,106,416,84,409,79,351,84,322,66,284,54,255],sign_x),.49*full)
	var outline=[-80,-1,80,-1,87,81,66,122,57,141,47,168,43,205,41,241,51,280,61,309,67,341,42,351,-42,351,-67,341,-61,309,-51,280,-41,241,-43,205,-47,168,-57,141,-66,122,-87,81]
	if not uniformed:outline=[-60,.0,60,.0,63,110,68,137,57,151,49,171,46,208,48,259,55,277,68,334,34,354,-34,354,-68,334,-55,277,-48,259,-46,208,-49,171,-57,151,-68,137,-63,110]
	bodice("body",Vector2(0,331),Vector2(0,128),outline,.50)
	tile=Vector2.ZERO

func symmetric(outline:Array,sign_x:float)->Array:
	var mirrored=outline.duplicate()
	for i in range(0,outline.size(),2):mirrored[i]*=sign_x
	return mirrored

func leg_depth(k:String,hip:Vector3,knee:Vector3,ankle:Vector3,toe:Vector3)->void:
	joint("leg"+k,hip,knee)
	joint("shin"+k,knee,ankle)
	joint("boot"+k,ankle,toe)

func arm_depth(k:String,shoulder:Vector3,elbow:Vector3,wrist:Vector3)->void:
	joint("upper"+k,shoulder,elbow)
	joint("fore"+k,elbow,wrist)


func bind_turns()->void:
	# Disjoint UV ranges let the jacket turn while keeping the body,
	# its reflection, the floor shadow and dash echoes in the same pose.
	var kit:Texture2D=actor.art.tex("rotation")
	rig_mat.set_shader_parameter("tailoring",kit)
	if mirror_skin:mirror_skin.set_shader_parameter("tailoring",kit)
	var saved=tex_size
	tex_size=kit.get_size()
	tile=Vector2(2.*tex_size.x,.0)
	if uniformed:
		panel_scale("torso0",Vector2(224,365),Vector2(214,69),132,21,320,405,.288)
		panel_scale("torso1",Vector2(633,365),Vector2(625,69),509,20,753,404,.257)
		panel_scale("torso2",Vector2(1059,365),Vector2(1043,69),931,16,1172,405,.259)
	else:
		panel_scale("torso0",Vector2(228,784),Vector2(212,475),90,428,326,816,.263)
		panel_scale("torso1",Vector2(644,784),Vector2(627,475),494,432,777,817,.255)
		panel_scale("torso2",Vector2(1056,783),Vector2(1040,475),924,431,1172,818,.269)
	tile=Vector2.ZERO
	tex_size=saved
