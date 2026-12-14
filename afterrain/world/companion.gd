extends "res://afterrain/world/joints.gd"

# Shiro banks on a spring. Both rotors self-level and the aerial has its own
# hinge. The display blinks, scans and follows a nearby speaker independently.
var stage
var bank:=0.
var speed:=0.
var spring:=0.
var waggle:=0.
var glancing:=0.
var startle:=0.
var previous_scan:=false
var wink:=0.
var iris_height:=0.
var nozzle:=[Vector3.ZERO,Vector3.ZERO]

func mount(s)->void:
	stage=s
	name="Hover"
	attach(s.shiro,s.art.tex("residents"),.47/312.,312.)
	tile=Vector2(823.,784.)
	origin_x=173.
	piece("aerial",Vector2(180,114),Vector2(192,48),[167,115,177,100,182,35,207,35,193,107,195,116])
	piece("shell",Vector2(181,194),Vector2(181,110),[83,167,94,119,137,104,165,108,172,115,193,115,197,106,244,120,264,168,265,235,232,289,152,293,88,249,83,226,104,221,111,195,102,178,83,177])
	piece("left_ear",Vector2(113,135),Vector2(95,97),[83,91,112,91,146,118,112,156,89,159])
	piece("right_ear",Vector2(235,132),Vector2(258,96),[207,116,244,89,274,89,257,157,249,158])
	piece("rotor0",Vector2(98,202),Vector2(45,202),[15,166,79,166,85,175,105,177,111,202,103,222,91,225,84,231,35,233,13,215])
	piece("rotor1",Vector2(260,199),Vector2(303,199),[262,173,281,164,330,176,326,218,301,234,274,232,257,223])
	panel("jet0",Vector2(59,230),Vector2(59,265),37,229,85,277)
	panel("jet1",Vector2(285,230),Vector2(285,265),263,229,308,277)
	# Opaque black glass behind the two movable pixels, sampled between them.
	for i in 2:
		var x=181.+i*45.
		panel("glass"+str(i),Vector2(202,175),Vector2(202,217),192,174,212,218)
		panel("eye"+str(i),Vector2(x,179),Vector2(x,214),x-9,176,x+9,216)
	animate(.0,.0)

func at(x:float,y:float,z:=.0)->Vector3:
	var p=Vector2(x-181.,y-194.).rotated(bank)+Vector2(181.,194.)
	return Vector3(p.x,p.y,z)

func animate(dt:float,lag:float)->void:
	var t:float=stage.sim
	var scanning=stage.pulse_time>.0
	var talking:bool=stage.g.mode=="dialogue" and stage.g.line<stage.g.story.size() and stage.g.story[stage.g.line][0]=="小白"
	var note=sin(t*15.7)*.5+.5 if talking else 0.
	if scanning and not previous_scan:startle=1.
	previous_scan=scanning
	startle=maxf(0.,startle-dt*1.9)
	var aim=clampf(lag*.21,-.34,.34)+sin(t*2.34+.14)*.026+.068*note+.11*startle
	speed+=((aim-bank)*148.-16.*speed)*dt
	bank+=speed*dt
	spring+=((-speed*.14-waggle)*96.-9.1*spring)*dt
	waggle=clampf(waggle+dt*spring,-.54,.54)
	var want=stage.data.face*3.58+lag*1.31
	if scanning:want=8.5*sin(t*8.7)
	glancing=lerpf(glancing,clampf(want,-8.,8.),1.-exp(-15.*dt))
	var cycle=fposmod(t+1.11,5.23)
	var closing=1.-smoothstep(.012,.089,absf(cycle-1.98))
	if not scanning:closing=maxf(closing,1.-smoothstep(.014,.081,absf(cycle-4.65)))
	wink=closing
	var base=at(180.,114.,-1.)
	var pole=Vector2(12.,-66.).rotated(bank+waggle+.047*sin(t*5.81)+note*.165)
	joint("aerial",base,base+Vector3(pole.x,pole.y,.0))
	joint("shell",at(181,194),at(181,110))
	for i in 2:
		var k=-1.+2.*i
		var ear_root=at(113 if i==0 else 235,135 if i==0 else 132,1.)
		var flick=sin(t*3.11+i*.54)*.045+startle*.369+.16*note+.21*maxf(0.,cos(t*1.277+i))**32
		var end=Vector2(19.*k,-37.).rotated(bank-k*flick)
		joint("left_ear" if i==0 else "right_ear",ear_root,ear_root+Vector3(end.x,end.y,0.))
		var hub=at(98 if i==0 else 260,202 if i==0 else 199,2.)
		var cant=bank*.39-waggle*.15+sin(t*10.8+i)*.027
		var beam=Vector2((-53. if i==0 else 43.),0.).rotated(cant)
		joint("rotor"+str(i),hub,hub+Vector3(beam.x,beam.y,.0))
		var jet=hub+Vector3(38.*k if i==0 else 25.,28.+cant*k*36.,-.5)
		var thrust=28.+4.1*sin(t*42.+i)+4.*cos(t*2.82)+clampf(absf(lag)*14.,0.,22.)+3.5*note+11.*startle
		var tip=jet+Vector3(-thrust*bank*.54,thrust,.0)
		joint("jet"+str(i),jet,tip)
		nozzle[i]=world_at(tip)
		var x=181.+45.*i
		joint("glass"+str(i),at(x,174,2.5),at(x,219,2.5),1.32)
		iris_height=lerpf(16.5+note*3.+1.42*sin(t*2.85),1.84,closing)
		var y=196.-1.44*sin(t*2.82)+lag*.97
		joint("eye"+str(i),at(x+glancing,y-iris_height,3.3),at(x+glancing,y+iris_height,3.3),1.05+closing*.37)
	finish()
