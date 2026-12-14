extends "res://afterrain/world/joints.gd"
# Division 07. Pivots use atlas coordinates, so the feet meet the same floor
# in the hall, on the return street and during a support call.
const CAST={
	"ema":["绘茉",Vector2(269,416),Vector2(257,191),Vector2(261,358),Vector2(360,280)],
	"haruka":["悠",Vector2(808,417),Vector2(788,182),Vector2(718,218),Vector2(671,139)],
	"luna":["露娜",Vector2(1263,495),Vector2(1265,230),Vector2(1349,984),Vector2(1415,322)],
	"leo":["雷欧",Vector2(344,511),Vector2(319,177),Vector2(472,438),Vector2(456,282)],
	"officer":["军需官",Vector2(954,509),Vector2(906,223),Vector2(1057,433),Vector2(1108,272)]
}
var style:=""
var who:=""
var clock:=.0
var accord:=.0
var answer:=.0
var glance:=.0
var phase:=.0
var nod:=.0
var waist:=Vector2.ZERO
var neck:=Vector2.ZERO
var root_prop:=Vector2.ZERO
var grip_prop:=Vector2.ZERO
var toe:=Vector2.ZERO
var head_end:=Vector2.ZERO
var gaze:=Vector3.ZERO
var grip:=Vector3.ZERO
var home:=Vector3.ZERO

func fit(f,texture:Texture2D,region:Rect2)->void:
	style=f.picture
	name="OnWatch"
	var row=CAST[style]
	who=row[0]
	waist=row[1]
	neck=row[2]
	root_prop=row[3]
	grip_prop=row[4]
	var sole=region.position.y+f.feet*region.size.y
	attach(f,texture,f.height/(sole-region.position.y),sole)
	origin_x={"ema":262.,"haruka":767.,"luna":1254.,"leo":318.,"officer":937.}[style]
	toe=Vector2(origin_x,sole)
	phase=fposmod(f.position.x*5.7,TAU)
	home=f.position
	head_end=neck+Vector2.UP*140.
	# The silhouettes follow lapels, the edge of a palm or a cuff. Overlap
	# on the dark seam closes the joint at the extremes of a gesture.
	var chin:Array
	var work:Array
	var left:float=region.position.x
	var right:float=region.end.x
	var body_cut:Array
	match style:
		"ema":
			chin=[35,187,160,187,202,168,228,170,256,198,289,197,298,171,351,166,360,186,452,186]
			work=[190,347,217,320,261,319,298,283,339,214,431,206,444,319,389,341,349,322,315,328,276,371,232,395,207,379]
			body_cut=[35,429,178,432,280,421,322,436,362,430,452,426]
		"haruka":
			chin=[510,112,610,113,692,115,733,94,734,125,750,167,769,184,806,184,823,169,894,164,970,164]
			work=[558,221,641,142,667,124,753,79,746,104,693,147,663,207,717,192,728,222,698,240,658,251,592,248,557,240]
			body_cut=[510,423,695,423,789,399,863,417,970,417]
		"luna":
			chin=[1063,237,1168,234,1229,222,1278,237,1322,223,1363,201,1372,131,1493,131]
			work=[1343,376,1379,338,1380,300,1395,241,1364,209,1373,137,1493,125,1493,250,1444,319,1414,402,1366,1009,1330,1009,1388,412,1368,424]
			body_cut=[1063,524,1164,520,1288,494,1378,492,1493,495]
		"leo":
			chin=[54,156,227,151,290,154,317,185,351,181,367,169,425,180,599,175]
			work=[422,305,408,268,467,247,507,269,532,360,507,401,481,431,433,416,419,387]
			body_cut=[54,546,239,546,326,493,442,487,599,495]
		"officer":
			chin=[687,222,810,222,860,214,901,233,939,232,958,210,1006,213,1014,191,1176,191]
			work=[1016,304,1061,198,1176,190,1176,361,1113,411,1069,464,1050,445,1039,394,1023,385]
			body_cut=[687,491,818,494,889,517,1010,499,1176,492]
	var crown=[left,region.position.y,right,region.position.y]
	var trunk=chin.duplicate()
	var legs=body_cut.duplicate()
	for j in range(chin.size()-2,-1,-2):crown.append_array([chin[j],chin[j+1]+10.])
	for j in range(body_cut.size()-2,-1,-2):trunk.append_array([body_cut[j],body_cut[j+1]+12.])
	legs.append_array([right,region.end.y,left,region.end.y])
	if style=="luna":
		# The staff pivots around its ferrule and is independent of the sleeve.
		legs=[left,521,1165,516,1291,491,1366,487,1353,637,1336,836,1337,1009,left,1009]
		trunk=[1063,231,1168,227,1229,215,1278,229,1322,215,1360,204,1373,262,1388,295,1406,357,1401,405,1376,445,1378,501,1288,503,1164,531,left,534]
	elif style=="officer":
		trunk=chin.duplicate()
		trunk.append_array([1176,194,1051,206,1015,308,1025,390,1053,404,1055,440,1086,442,1123,494,1124,517,1008,510,895,527,809,503,687,494])
	elif style=="leo":
		trunk=chin.duplicate()
		trunk.append_array([599,237,452,244,422,277,427,386,459,414,505,374,542,411,526,484,521,509,445,496,326,503,239,558,54,558])
	elif style=="ema":
		trunk=chin.duplicate()
		trunk.append_array([452,201,374,215,332,287,310,316,328,327,352,306,399,328,436,319,452,435,369,440,321,449,272,430,174,440,35,438])
	piece("feet",toe,waist,legs)
	piece("bodice",waist,neck,trunk)
	piece("look",neck,head_end,crown)
	piece("prop",root_prop,grip_prop,work)
	pose(0.)

func perform(d,dt:float,speaker:String)->void:
	var delta:Vector3=d.stage.hero.position-actor.position
	var dist=delta.length()
	clock+=dt
	var near=1.-smoothstep(1.5,4.,dist)
	accord=lerpf(accord,near,1.-exp(-6.*dt))
	answer=move_toward(answer,1. if speaker==who and dist<4.9 else .0,dt*5.5)
	glance=lerpf(glance,clampf(delta.x*side,-1.,1.)*near,1.-exp(-4.1*dt))
	pose(.0)

func assist(elapsed:float)->void:
	clock=elapsed
	var come=1.-smoothstep(.0,.21,elapsed)
	var leave=smoothstep(.39,.73,elapsed)
	var flash=sin(PI*clampf(elapsed/.47,.0,1.))
	actor.position=home+Vector3(side*(leave*.35-.41*come),sin(PI*elapsed/.71)*.115+.11*leave,.0)
	answer=flash
	accord=1.
	pose(flash)
	actor.light(Color("84fff1"),clampf(come+.67*leave,0.,.91))

func v(p:Vector2,z:=.0)->Vector3:return Vector3(p.x,p.y,z)

func pose(power:float)->void:
	side=-1. if actor.mirror else 1.
	var t=clock*(2.08+.32*sin(phase))+phase
	var breath=sin(t)
	var peek=pow(maxf(0.,cos(t*.46+.4)),12.)
	var conversation=answer*(.57*sin(clock*8.)+.43*cos(clock*12.7))
	var scale_px=sole_y*.001
	var weight=sin(t*.57+.8)
	var seat=waist+Vector2(weight*4.1+power*7.,-1.75*breath-4.5*power)*scale_px
	var neck_p=neck+Vector2(4.3*weight+6.*glance+5.8*answer+15.*power,-5.36*breath-2.6*accord+3.25*conversation)*scale_px
	var torso_angle=(neck_p-seat).angle()-(neck-waist).angle()
	nod=.017*breath+.023*peek-.027*glance+.035*conversation
	if style=="ema":nod+=.034-.11*accord
	if style=="luna":nod+=.06*peek-.056*answer
	if style=="leo":nod+=.036-.06*accord
	var top=neck_p+(head_end-neck).rotated(nod)
	joint("feet",v(toe),v(seat))
	joint("bodice",v(seat,4.),v(neck_p,4.))
	joint("look",v(neck_p,8.),v(top,8.))
	var anchor=seat+(root_prop-waist).rotated(torso_angle)
	var mod=clampf((root_prop.y-waist.y)/(neck.y-waist.y),.0,1.)
	anchor.y+=mod*((neck_p-neck).y-(seat-waist).y)
	var angle=torso_angle
	match style:
		"ema":angle+=.017*cos(t*1.15)+.065*accord-.137*power
		"haruka":angle+=.023*breath-.034*conversation-.08*power
		"leo":angle+=.018*breath-.097*peek-.058*answer
		"officer":angle+=.025*breath+.045*peek+.037*conversation
		"luna":
			anchor=root_prop
			angle=.006*breath+.005*weight+.008*glance+.051*power
	var end=anchor+(grip_prop-root_prop).rotated(angle)
	joint("prop",v(anchor,12.),v(end,12.))
	gaze=world_at(v(top,8.))
	grip=world_at(v(end,12.))
	finish()