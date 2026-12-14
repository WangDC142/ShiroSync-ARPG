extends SubViewport
# A private, silent stage for the field guide. The demo samples the same
# 60 Hz joint curves as play. It owns no foes, gameplay clocks or input.
const Figure=preload("res://afterrain/world/figure.gd")
const Duelist=preload("res://afterrain/world/duelist.gd")
const Clash=preload("res://afterrain/world/clash.gd")
const Ink=preload("res://afterrain/ui/ink_trail.gd")
const IMPACT=Clash.IMPACT
const AREA=Rect2(560.,88.,640.,360.)
const ZOOM=[3.27,4.19,4.66,3.06,3.26,3.27,4.77]
const FOCUS=[42,18,36,20,19,32,35]
const LENGTH=[86,76,71,66,59,86,88]
const COLORS=[Color("71f5e2"),Color("baafff"),Color("ffb36d")]
var data={"face":1,"fight":"guide"}
var art
var hero
var rig
var cam:Camera3D
var crew:Array=[]
var part:=-1
var clock:=0.
var elapsed:=0.
var span:=.0
var time_stop:=0.
var takeoff_time:=.0
var grounded:=true
var landing_load:=0.
var vertical:=.0
var action:="idle"
var combo:=0
var cursor:=-1
var fraction:=.0
var frozen:=false
var scale_m:=1.
var floor_y:=AREA.end.y-29.
var center_x:=AREA.get_center().x
var focus:=-1
var moving:=false
var active:=false
var scrubbing:=false
var flare:=0.
var opacity:=1.
var speed_scale:=.68
var pulse_tip:=Vector2.ZERO
var pulse_origin:=Vector2.ZERO

func setup(bank)->void:
	name="MoveDemonstration"
	art=bank
	own_world_3d=true
	transparent_bg=true
	handle_input_locally=false
	gui_disable_input=true
	size=Vector2i(960,540)
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.current=true
	hero=Figure.new(art,false,.0,4)
	add_child(hero)
	rig=Duelist.new()
	rig.mount(self)
	hero.set_tint(Color(1.15,1.16,1.23))
	for j in 3:
		var friend=Figure.new(art,false,.0,j)
		add_child(friend)
		friend.show_frame(["ema","haruka","luna"][j],1.73,j==2)
		friend.hide()
		crew.append(friend)

func sleep_stage()->void:
	if not active:return
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	active=false
	scrubbing=false
	part=-1
	fraction=.0

func floor_at(_x:float,_y:float)->float:return 0.

func project(pos:Vector3)->Vector2:
	return Vector2(center_x+pos.x*scale_m,floor_y-pos.y*scale_m)

func toggle()->void:
	if active:
		frozen=not frozen

func seek_pointer(x:float)->void:
	if not active:return
	var fraction_x=clampf((x-center_x+158.)/263.,0.,1.)
	var to=roundi((LENGTH[part]-1)*fraction_x)
	frozen=true
	fraction=.0
	if to<cursor:cursor=-1
	while cursor<to:step_frame()
	render_target_update_mode=SubViewport.UPDATE_ONCE

func advance(index:int,motion:bool,dt:float)->void:
	var restart=part!=index or moving!=motion
	if restart:
		part=index
		scrubbing=false
		frozen=not motion
		active=true
		moving=motion
		speed_scale=.59 if part in [0,1,2,3] else .72
		cam.size=ZOOM[part]
		scale_m=AREA.size.y/cam.size
		cam.position=Vector3(.0,(floor_y-AREA.get_center().y)/scale_m,6.)
		data.fight="" if part==6 else "guide"
		fraction=.0
		cursor=-1
		focus=FOCUS[part]
		reset_pose()
		# Reduced motion shows the contact, apex or team pose immediately.
		for k in (1 if motion else focus+1):step_frame()
		render_target_update_mode=SubViewport.UPDATE_ONCE
		return
	if frozen:return
	fraction+=minf(dt,.1)*60.*speed_scale
	while fraction>=1.:
		fraction-=1.
		step_frame()
		render_target_update_mode=SubViewport.UPDATE_ONCE

func reset_pose()->void:
	rig.release_pose()
	rig.weight=.0
	rig.jump_turn=.0
	rig.body_pose=rig.REEL
	rig.stance=rig.STANCE
	rig.guard=[rig.GUARD_FAR,rig.GUARD_NEAR]
	pulse_origin=Vector2.ZERO
	for friend in crew:friend.hide()

func pose(id:String,at:float,n:float)->void:
	action=id
	elapsed=maxf(.0,at)/60.
	span=maxf(.001,n/60.)

func step_frame()->void:
	cursor=(cursor+1)%LENGTH[part]
	if cursor==0:reset_pose()
	clock=cursor/60.
	var f=float(cursor)
	var x=-.49
	var y=.0
	flare=.0
	vertical=.0
	landing_load=.0
	opacity=1.
	pose("idle",f,LENGTH[part])
	var k=f-12.
	takeoff_time=12./60.
	match part:
		0:
			var n=f-9.
			x=-.87+.23*smoothstep(1.,9.,n)+.25*smoothstep(12.,22.,n)+.51*smoothstep(28.,39.,n)
			if n>=.0 and n<50.5:
				combo=0 if n<11. else 1 if n<24. else 2
				pose("blade",n-[.0,11.,24.][combo],Clash.COMBO[combo]*60.)
				flare=1.-smoothstep(.0,5.,absf(elapsed*60.-IMPACT[combo]*60.))
		1:
			x=-.87+.66*smoothstep(.0,18.,k)
			if k>=.0 and k<17.:pose("rise",k,16.5)
			if k>=.0 and k<37.:
				var u=k/37.
				y=1.535*4.*u*(1.-u)
				vertical=9.1*(1.-2.*u)
				flare=1.-smoothstep(.0,8.,absf(k-5.))
			elif k>=37.:landing_load=1.-smoothstep(37.,47.,k)
		2:
			x=-.84+.85*smoothstep(.0,29.,k)
			if k>=.0 and k<19.:
				var u=k/20.
				y=2.126*u*(2.-u)
				vertical=Clash.JUMP*(1.-u)
			elif k>=19. and k<29.:
				y=2.12*(1.-(k-19.)/10.)
				vertical=-13.5
				pose("dive",k-19.,57.)
			elif k>=29.:
				if k<37.:pose("land",k-29.,7.44)
				landing_load=1.-smoothstep(29.,41.,k)
				flare=1.-smoothstep(29.,43.,k)
		3:
			x=-1.02
			if k>=.0 and k<14.:pose("pulse",k,13.5)
			flare=smoothstep(3.,5.,k)*(1.-smoothstep(9.,16.,k))
		4:
			x=-1.65+3.30*smoothstep(.0,18.,k)
			if k>=0. and k<13.:pose("dash",k,12.3)
			flare=smoothstep(0.,4.,k)*(1.-smoothstep(12.,21.,k))
			opacity=smoothstep(0.,7.,f)*(1.-smoothstep(48.,58.,f))
		5:
			x=-.42
			flare=smoothstep(0.,12.,k)*(1.-smoothstep(41.,57.,k))
			if k>=5. and k<31.:
				combo=2
				pose("blade",k-5.,26.22)
			for j in crew.size():
				var person=crew[j]
				var power=smoothstep(j*3.,j*3.+7.,k)*(1.-smoothstep(43.,58.,k))
				person.visible=power>.002
				person.position=Vector3([-1.76,.85,1.96][j],.04+.16*(1.-power)+.034*sin(f*.16+j),-.5)
				person.fade(power*.91)
				person.light(COLORS[j],.22+.52*(1.-power))
		6:
			x=-2.73+.84*smoothstep(0.,19.,k)+2.52*smoothstep(17.,30.,k)+2.*smoothstep(27.,52.,k)
			var time_air=k-clampf(k-17.,.0,12.)
			if time_air>=.0 and time_air<41.:
				var u=time_air/41.
				y=2.126*4.*u*(1.-u)
				vertical=Clash.JUMP*(1.-u*2.)
				if k>=17. and k<29.:
					vertical=.0
					pose("dash",k-17.,12.)
					flare=sin(PI*(k-17.)/12.)
			elif time_air>=41.:landing_load=1.-smoothstep(41.,51.,time_air)
			opacity=smoothstep(0.,7.,f)*(1.-smoothstep(77.,87.,f))
	grounded=y<.001
	hero.position=Vector3(x,y,.0)
	rig.attack_pose(self,1./60.)
	hero.fade(opacity)
	if part==3 and cursor==16:pulse_origin=project(rig.muzzle)
	if part==3:pulse_tip=pulse_origin+Vector2(maxf(.0,f-16.)*29.,.0)

func paint(ui)->void:
	if part<0 or not active:return
	var x=center_x
	var pos=project(hero.position)
	var c=COLORS[clampi(rig.stroke,0,2)] if part==0 else ui.SEA
	var a=Vector2(x,266.)
	ui.halftone(a,649.,Color(c,.28))
	var glow=ui.VERMILION if part in [0,2,5] else Color("138489")
	ui.draw_circle(a,129.,Color(glow,.68),true,-1.,true)
	ui.draw_arc(a,135.,-.64,3.98,82,Color(ui.IVORY,.45),1.6,true)
	ui.draw_arc(a,142.,3.36,4.96,48,Color(c,.84),2.7,true)
	ui.wash(x-235.,floor_y-6.,492.,12.,Color(ui.BLACK,.91),-.01)
	if part==6:
		ui.rect(x-114.,floor_y-9.,228.,22.,ui.PAPER)
		for dx in [-244.,114.]:ui.rule(x+dx,floor_y,130.,ui.SEA,2.)
	else:
		ui.rule(x-215.,floor_y,430.,Color(ui.IVORY,.35),1.3)
		var r=(57.-hero.position.y*12.)*opacity
		if r>1.:ui.wash(pos.x-r,floor_y-3.,r*2.,6.,Color(ui.BLACK,.86),-.018)
	if part in [4,6] and flare>.01:
		for i in 7:
			var tail=pos-Vector2(18.,scale_m*(.38+i*.118))
			var dx=minf(51.+(i*97)%135,tail.x-AREA.position.x+27.)
			Ink.draw_needle(ui,tail-Vector2(dx,-3.),tail,2.9,Color(ui.SEA,.69*flare))
	if part==5 and flare>.01:
		for i in crew.size():
			var at=project(crew[i].position)
			var color=COLORS[i]
			Ink.glint(ui,at-Vector2(0,71),92.,Color(color,.52*flare))
			Ink.draw_needle(ui,at,at-Vector2(0,243.),26.,Color(color,.57*flare))
	ui.draw_texture_rect(get_texture(),AREA,false)
	Ink.sword_motion(ui,rig.trails,self,clock,COLORS[clampi(rig.stroke,0,2)],rig.stroke,moving)
	if part==2 and cursor>=41 and flare>.01:
		var base=Vector2(pos.x,floor_y)
		for j in [-1,1]:
			for i in 4:
				var e=base+Vector2(j*(53.+14.*i)*(1.78-flare),-10.-i*i*5.4)
				Ink.draw_needle(ui,base,e,3.1,Color(ui.GOLD,flare))
	elif part==3 and flare>.01 and pulse_origin!=Vector2.ZERO:
		var end=Vector2(minf(pulse_tip.x,x+239.),pulse_tip.y)
		Ink.glint(ui,pulse_origin,36.,Color(ui.SEA,.72*flare))
		Ink.draw_needle(ui,pulse_origin,end,10.,Color(ui.SEA,flare))
		Ink.draw_needle(ui,pulse_origin,end,3.,Color(ui.IVORY,flare))
		ui.draw_arc(pulse_origin,11.+(1.-flare)*34.,.0,TAU,44,Color(ui.SEA,flare),2.,true)
	var hot=ui.hover in ["demo","seek_move"]
	var tint=ui.SEA if hot else ui.IVORY
	var y=566.
	ui.icon("play" if frozen else "pause",x-182.,y,23.,tint)
	ui.rule(x-158.,y,263.,Color(ui.GRAY,.38),2.)
	var progress=clampf(float(cursor)/float(LENGTH[part]-1),0.,1.)
	var center=Vector2(x-158.+progress*263.,y)
	ui.rule(x-158.,y,progress*263.,ui.SEA,2.7)
	ui.draw_circle(center,6.2 if ui.hover=="seek_move" or scrubbing else 4.2,ui.SEA,true,-1.,true)
	ui.keycap(x+126.,y-11.,ui.key_name("F","A"),tint,hot,15)
	ui.txt(x+164.,y+6.,"播放" if frozen else "暂停",16,tint)
	ui.bind(Rect2(595.,124.,575.,473.),"demo")
	ui.bind(Rect2(x-164.,y-17.,275.,34.),"seek_move")
