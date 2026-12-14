extends SceneTree
# Driven with real viewport events; never write to the duty folder.
var g
var s
var b
var checks:=0
var errors:=0
var held:Dictionary={}

func _initialize()->void:
	if not OS.is_debug_build() or not OS.get_cmdline_user_args().has("--last-call-test"):
		quit(2)
		return
	Input.use_accumulated_input=false
	call_deferred("run")

func check(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	errors+=1
	if errors<14:push_error("FAILED "+label)

func button(k:int,on:bool,pad:=false)->void:
	var id=k+1000000 if pad else k
	if held.has(id)==on:return
	if on:held[id]=true
	else:held.erase(id)
	var event:InputEvent
	if pad:
		var j=InputEventJoypadButton.new()
		j.button_index=k as JoyButton
		j.device=0
		j.pressed=on
		event=j
	else:
		var e=InputEventKey.new()
		e.physical_keycode=k as Key
		e.keycode=e.physical_keycode
		e.window_id=root.get_window_id()
		e.pressed=on
		event=e
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(k:int)->void:
	button(k,true)
	button(k,false)

func frames(n:int)->void:
	for j in n:await process_frame

func room(place:="market",x:=7.5,action:="")->void:
	g.v=g.Archive.fresh()
	g.v.flags={"kit":true,"call":true,"line":true,"ambush":true}
	g.v.fight=action
	g.v.room=place
	g.v.pos=Vector2(x,3.3)
	g.change("play")
	s=g.city
	s.load_room(g)
	b=s.battle
	for e in b.foes:
		e.dead=true
		e.view.hide()
	await frames(3)
	check(g.mode=="play" and b.grounded,"level ready")

func parabola(hold:int,pad:=false)->Vector3:
	await room()
	button(KEY_D,true)
	await frames(11)
	var start:Vector3=s.hero.position
	var key=JOY_BUTTON_A if pad else KEY_SPACE
	button(key,true,pad)
	var h=.0
	var steps=0
	var at_apex=0
	for i in 85:
		if i==hold:button(key,false,pad)
		await process_frame
		var y:float=s.hero.position.y
		if not i:check(y>.12 and not b.grounded,"jump accepted on first tick")
		h=maxf(h,y)
		if absf(b.vertical)<1.2 and not b.grounded:at_apex+=1
		steps+=1
		if b.grounded:break
		check(s.fencer.visible and s.hero.rig==s.fencer,"one aerial body")
	button(key,false,pad)
	button(KEY_D,false)
	check(b.grounded and b.landing_load>.41,"landing impulse")
	check(steps>=25 and steps<=49 and at_apex>0 and at_apex<10,"controlled apex")
	var length=s.hero.position.x-start.x
	print("   ","pad" if pad else "key"," held ",hold,"f    height %.3f m    flight %.3f s    range %.3f m"%[h,steps/60.,length])
	await frames(12)
	check(b.landing_load<=.005 and absf(b.horizontal)<.005,"landing and stop settle")
	return Vector3(h,steps,length)

func timing()->void:
	await room()
	tap(KEY_SPACE)
	await frames(7)
	tap(KEY_SPACE)
	await frames(3)
	check(b.vertical<5.6 and not b.grounded,"no second jump in open air")
	for i in 65:
		if b.grounded:break
		await process_frame
	check(b.grounded and b.jump_buf<=0.,"expired buffer cannot relaunch")
	await frames(4)
	button(KEY_SPACE,true)
	await frames(16)
	button(KEY_SPACE,false)
	for i in 55:
		if b.vertical<-.3 and s.hero.position.y<.44:break
		await process_frame
	check(not b.grounded and s.hero.position.y>.0,"above floor for preinput")
	tap(KEY_SPACE)
	await frames(7)
	check(b.vertical>4. and not b.grounded and b.jump_buf<=0.,"one buffered jump on touchdown")
	await room("shaft",9.57)
	button(KEY_D,true)
	for i in 20:
		await process_frame
		if not b.grounded:break
	check(not b.grounded and b.coyote>0.,"left the ledge")
	await frames(2)
	tap(KEY_SPACE)
	await frames(2)
	check(b.vertical>6.,"late jump after the lip")
	button(KEY_D,false)
	await room()
	button(KEY_D,true)
	await frames(9)
	button(KEY_SPACE,true)
	await frames(7)
	button(KEY_D,false)
	button(KEY_A,true)
	await frames(6)
	check(b.horizontal<-.7 and g.v.face==-1,"steer back in flight")
	tap(KEY_SHIFT)
	await frames(4)
	check(b.action=="dash" and not b.air and b.horizontal< -9.,"one air dash")
	button(KEY_SPACE,false)
	button(KEY_A,false)
	await frames(57)
	check(b.air and b.grounded,"landing restores mobility")
	await room()
	b.time_stop=.06
	tap(KEY_SPACE)
	await frames(3)
	check(b.jump_buf>0. and b.grounded,"input survives contact freeze")
	await frames(4)
	check(not b.grounded and b.jump_buf<=0.,"buffer consumed exactly once")
	await room()
	button(KEY_SPACE,true)
	await frames(65)
	check(b.grounded and b.vertical==.0,"holding jump does not auto-repeat")
	button(KEY_SPACE,false)

func sword_test()->void:
	await room("market",6.1,"ambush")
	check(s.fencer.rig_mat.get_shader_parameter("atlas")==s.art.tex("runner"),"same field uniform in battle")
	var seen=[]
	var altitudes=[]
	var counts=[]
	button(KEY_J,true)
	for i in 64:
		await process_frame
		if b.action!="blade":continue
		var hero=s.fencer
		for j in 2:
			var tip:Vector3=hero.tips[j]
			var edge=tip.distance_to(hero.grips[j])
			check(tip.is_finite() and edge>.78 and edge<.84,"blade length fixed to fist")
			check(tip.y>-.015,"no floor clipping")
		if b.landed and not seen.has(b.combo):
			seen.append(b.combo)
			var reach=.0
			for j in 2:reach=maxf(reach,(hero.tips[j].x-s.hero.position.x)*g.v.face)
			altitudes.append(reach)
			counts.append(int(hero.trails[0].size()>1)+int(hero.trails[1].size()>1))
			check(absf(b.elapsed-b.IMPACT[b.combo])<.001,"contact on authored frame")
			check(reach>1.49 and reach<1.92,"visible edge matches contact distance")
			if b.combo==2:break
	button(KEY_J,false)
	check(seen==[0,1,2] and counts==[1,1,2],"linked attacks and two distinct hands")
	print("   combo contact X ",altitudes," trails ",counts)
	await frames(38)
	check(s.fencer.trails[0].is_empty() and s.fencer.trails[1].is_empty(),"settled trails")
	button(KEY_D,true)
	await frames(6)
	check(s.hero.rig==s.gait and s.gait.bones.has("blade0"),"running pose carries weapons")
	button(KEY_D,false)
	await frames(14)
	tap(KEY_J)
	await frames(3)
	tap(KEY_SPACE)
	await frames(7)
	check(not b.grounded and b.vertical>3.,"cancel recovery after strike")

func run()->void:
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	g.skip_save=true
	g.testing=true
	g.begin_night()
	g.advance(true)
	var small=await parabola(0)
	var mid=await parabola(7)
	var high=await parabola(52)
	var stick=await parabola(52,true)
	check(small.x>1. and small.x<1.4 and small.z>2.69,"short hop clears old route")
	check(high.x>2. and high.x<2.5 and high.y>small.y+8.,"high arc")
	check(small.x+.2<mid.x and mid.x+.22<high.x,"early release controls height")
	check(high.distance_to(stick)<.01,"pad and keyboard give equal height")
	await timing()
	await sword_test()
	if errors:
		print("AGILITY FAIL ",errors," / ",checks)
		quit(2)
	else:
		print("AGILITY PASS | ",checks," checks")
		g.close_game()
