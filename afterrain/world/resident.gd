extends "res://afterrain/world/joints.gd"

# Native pixels of the supplied figure, or the local region of residents.png.
# The neck cuts follow collars and hats. Boots stay on the floor while the
# actor shifts weight, looks up from work and acknowledges a line of dialogue.
const CAST={
	"yu":["余姨",115.,304.,118.,149.,[0,139,73,138,94,132,111,141,136,148,156,142,179,96,254,96]],
	"zhou":["周伯",119.,279.,113.,128.,[0,122,84,122,97,113,114,121,134,125,160,136,190,125,302,125]]
}
var style:=""
var who:=""
var height_px:=0.
var hips:=Vector2.ZERO
var neck:=Vector2.ZERO
var prop_a:=Vector2.ZERO
var prop_b:=Vector2.ZERO
var item:=false
var behind:=false
var item_outline:Array=[]
var clock:=.0
var answer:=.0
var engaged:=.0
var nod:=.0
var turn:=.0
var phase:=.0
var fact:=1.
var shoulder:=Vector3.ZERO
var gaze:=Vector3.ZERO
var grip:=Vector3.ZERO

func fit(figure,texture:Texture2D,region:Rect2)->void:
	name="AtWork"
	style=figure.picture
	var spec=CAST[style]
	who=spec[0]
	tile=region.position
	height_px=region.size.y
	var w=region.size.x
	fact=height_px*.01
	attach(figure,texture,figure.height/height_px,height_px)
	origin_x=w*.5
	hips=Vector2(spec[1],spec[2])
	neck=Vector2(spec[3],spec[4])
	side=-1. if figure.mirror else 1.
	phase=fposmod(figure.position.x*7.83,TAU)
	var cut:Array=spec[5]
	var head:Array=[0.,0.,w,0.]
	for i in range(cut.size()-2,-1,-2):
		head.append_array([cut[i],cut[i+1]+fact*.59])
	var torso=cut.duplicate()
	torso.append_array([w,hips.y+.87*fact,0.,hips.y+.87*fact])
	var belt=hips.y-.91*fact
	var lower=[0.,belt,w,belt,w,height_px,0.,height_px]
	# Parts carried in front of the jacket have their own elbow pivots.
	match style:
		"yu":
			torso=[0,139,73,138,94,132,111,141,136,148,156,142,184,178,191,196,154,215,153,238,171,262,178,278,196,290,205,311,0,311]
			work(Vector2(65,272),Vector2(205,233),[38,256,65,241,91,246,116,246,137,241,153,234,152,209,180,197,190,184,190,90,254,90,254,265,198,293,174,280,152,276,118,276,82,290,57,291,45,281])
		"zhou":
			lower=[0,273,202,273,195,332,178,364,182,443,302,444,302,619,0,619]
			work(Vector2(205,323),Vector2(220,437),[187,314,226,302,245,321,247,346,298,347,298,444,175,448,169,355,187,353])
	if item and behind:piece("work",prop_a,prop_b,item_outline)
	piece("lower",Vector2(hips.x,height_px),hips,lower)
	piece("torso",hips,neck,torso)
	piece("head",neck,neck+Vector2.UP*13.*fact,head)
	if item and not behind:piece("work",prop_a,prop_b,item_outline)

func work(p:Vector2,q:Vector2,outline:Array,back:=false)->void:
	item=true
	prop_a=p
	prop_b=q
	behind=back
	item_outline=outline

func perform(d,dt:float,speaker:String)->void:
	side=-1. if actor.mirror else 1.
	var hero=d.stage.hero
	var delta:Vector3=hero.position-actor.position
	var distance=delta.length()
	var in_range=1.-smoothstep(1.21,3.56,distance)
	var talk:bool=speaker==who and distance<4.7
	clock+=dt
	engaged=lerpf(engaged,in_range,1.-exp(-5.2*dt))
	answer=move_toward(answer,1. if talk else 0.,dt*(4.9 if talk else 2.88))
	turn=move_toward(turn,clampf(delta.x,-1.,1.)*in_range*side,dt*3.5)
	var beat=clock*(2.01+.22*cos(phase))+phase
	var breath=sin(beat)
	var weight=sin(beat*.53)+.24*sin(beat*1.27+phase)
	var dip=.068*sin(clock*9.44+phase)+.057*cos(clock*5.42+phase)
	var greet=pow(maxf(0.,cos(beat*.59+phase)),10.)
	nod=lerpf(nod,.015*breath+.036*greet+.019*turn-answer*(.061+dip),1.-exp(-14.*dt))
	var waist=hips+Vector2(.41*weight,-.26*breath)*fact
	var shift=.58*weight+.7*turn+answer*.75
	var upper=neck+Vector2(shift,-.69*breath-.3*engaged+.91*answer*sin(clock*5.42+phase)*.42)*fact
	var tilt=(upper-waist).angle()-(neck-hips).angle()
	var z=.41*fact
	var top=upper+Vector2.UP.rotated(nod)*13.*fact
	joint("lower",Vector3(hips.x,height_px,0),Vector3(waist.x,waist.y,0))
	joint("torso",Vector3(waist.x,waist.y,z),Vector3(upper.x,upper.y,z))
	joint("head",Vector3(upper.x,upper.y,z*2.),Vector3(top.x,top.y,z*2.))
	shoulder=world_at(Vector3(upper.x,upper.y,z))
	gaze=world_at(Vector3(top.x,top.y,z*2.))
	if item:
		var base=waist+(prop_a-hips).rotated(tilt)
		base.y+=lerpf((upper-neck).y-(waist-hips).y,0.,clampf((prop_a.y-neck.y)/(hips.y-neck.y),0.,1.))
		var angle=tilt
		match style:
			"yu":angle+=.009*breath-.031*answer-.014*engaged
			"zhou":
				base=prop_a+waist-hips
				angle=.024*sin(beat+.6)-.017*weight
		var end=base+(prop_b-prop_a).rotated(angle)
		var plane=z*(-2. if behind else 3.)
		joint("work",Vector3(base.x,base.y,plane),Vector3(end.x,end.y,plane))
		grip=world_at(Vector3(end.x,end.y,plane))
	finish()
