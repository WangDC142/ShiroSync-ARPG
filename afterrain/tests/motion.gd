extends SceneTree

# Staged motion tests use real key events. Tests that need a viewport run
# only in a graphical process. No path here opens the campaign saves.
var g
var checks:=0
var errors:=0
var max_slip:=0.
var largest_transfer:=0.
var feet_seen:=0
var held:Dictionary={}

func _initialize()->void:
	if not OS.get_cmdline_user_args().has("--last-call-test") or not OS.is_debug_build():
		quit(2)
		return
	Input.use_accumulated_input=false
	call_deferred("start")

func expect(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=8:push_error("FAILED "+label)

func press(key:int,down:=true)->void:
	if held.has(key)==down:return
	var event=InputEventKey.new()
	event.keycode=key as Key
	event.physical_keycode=event.keycode
	event.pressed=down
	event.window_id=root.get_window_id()
	if down:held[key]=true
	else:held.erase(key)
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func frames(n:int)->void:
	for i in n:await process_frame

func enter(room:String,x:float,z:float,kit:=false)->void:
	g.v.flags={"call":true,"ambush":true}
	if kit:g.v.flags.kit=true
	g.v.room=room
	g.v.fight=""
	g.v.pos=Vector2(x,z)
	g.change("play")
	g.city.load_room(g)
	g.show_intro=0.
	await frames(7)

func stride(room:String,x:float,z:float,kit:bool,key:int,run:bool,material:String,length:int,second:=0)->void:
	await enter(room,x,z,kit)
	var actor=g.city.hero
	var gait=g.city.gait
	var audio=g.audio
	var facing="side" if key==KEY_D or key==KEY_A else ("front" if key==KEY_S else "back")
	var label="%s %s %s"%[room,facing,"run" if run else "walk"]
	if second:label+=" diagonal"
	var first:int=audio.footsteps
	var last_foot:=-1
	var last_take=["",""]
	var anchor=[null,null]
	var first_point:Vector3=actor.position
	var slip:=0.
	var checks_ground:=0
	var tag=("run_" if run else "walk_")+material+"_"
	var start_count:int=gait.heel_count
	var count:=0
	if run:press(KEY_SHIFT)
	press(key)
	if second:press(second)
	for i in length:
		await process_frame
		if not gait.in_motion:continue
		expect(gait.heading==facing and gait.uniformed==kit,label+" rig")
		var moved:int=gait.heel_count-start_count
		expect(moved==audio.footsteps-first,label+" contact sound in same tick")
		if moved>count:
			var foot=0 if gait.cycle<.5 else 1
			var sample=audio.sound_pool[posmod(audio.cursor-1,audio.sound_pool.size())].stream
			var stem:String=audio.library.find_key(sample)
			# Background sounds may play after the foot during the same tick.
			if not stem.begins_with(tag):
				var recent=audio.sound_pool[posmod(audio.cursor-2,audio.sound_pool.size())].stream
				stem=audio.library.find_key(recent)
			expect(stem.begins_with(tag) and (int(stem.get_slice("_",2))-1)%2==foot,label+" material and side "+stem)
			expect(gait.contact_flags[foot] and last_foot!=foot,label+" alternating foot")
			expect(last_take[foot]!=stem,label+" repeated take")
			last_take[foot]=stem
			last_foot=foot
			count=moved
			feet_seen+=1
		if i<10:continue
		for j in 2:
			var u=fposmod(gait.cycle+j*.5,1.)
			var still=u>(.07 if run else .12) and u<(.21 if run else .42)
			var foot:Vector3=actor.position+gait.observed_feet[j]
			if not still:
				anchor[j]=null
				continue
			if anchor[j]==null:anchor[j]=foot
			else:
				var err=foot.distance_to(anchor[j])
				checks_ground+=1
				slip=maxf(err,slip)
			expect(absf(foot.y-.16258)<.007,label+" sole height")
	press(key,false)
	if second:press(second,false)
	press(KEY_SHIFT,false)
	await frames(18)
	var dist:float=first_point.distance_to(actor.position)
	var total:int=audio.footsteps-first
	expect(checks_ground>=1 and slip<.005,label+" planted foot "+str(slip))
	max_slip=maxf(max_slip,slip)
	expect(absf(total-2.*dist/(2.65 if run else 1.55))<1.6,label+" cadence")
	expect(gait.visible and gait.idle and not gait.in_motion,label+" stop pose")
	await frames(17)
	expect(total==audio.footsteps-first,label+" no phantom step at rest")
	print("  ",label,"  distance %.2f m, "%dist,total," sounds, stance drift %.2f mm"%(slip*1000.))

func ladder()->void:
	await enter("shaft",5.18,3.3,true)
	var s=g.city
	var last:Vector3=s.hero.position
	var before:int=g.audio.footsteps
	for key in [KEY_W,KEY_S]:
		press(key)
		var moving:=0
		var anchored:=0
		var previous=[null,null]
		for i in 56:
			await process_frame
			var now:Vector3=s.hero.position
			largest_transfer=maxf(largest_transfer,absf(now.x-last.x))
			expect(absf(now.x-last.x)<.119,"no horizontal snap on ladder")
			expect(absf(now.y-last.y)<.046,"rung height")
			if s.battle.climbing:
				expect(s.rungs.visible,"ladder rig")
				if absf(now.y-last.y)>.02:
					moving+=1
					for j in 2:
						var p:Vector3=s.rungs.soles[j]
						if previous[j]!=null and absf(p.y-previous[j].y)<.0004:anchored+=1
						previous[j]=p
			last=now
		press(key,false)
		await frames(6)
		last=s.hero.position
		print("  ladder ",key," moving ",moving," still ",anchored)
		expect(moving>=33 and anchored>=24,"alternate fixed soles on rungs")
		expect(absf(last.y-(1.46 if key==KEY_W else 0.))<.01 and s.battle.grounded,"complete ascent/descent")
	expect(g.audio.footsteps==before,"no ground steps on ladder")
	expect(g.audio.sounded.get("climb",0)>0,"rung cues")
	print("  ladder max x change %.3f m per physics tick"%largest_transfer)

func skyline(room:String)->void:
	await enter(room,6.,3.3)
	var s=g.city
	var sky=s.decor.life.skyline
	var near=sky.trains.back().rig
	var far=sky.haze[0][0]
	var z0:float=near.global_position.z
	var z1:float=far.global_position.z
	expect(z0< -2 and z1<z0-8,room+" layered geometry")
	var a:Vector3=near.global_position
	var other=null
	if room=="home":other=sky.ferry
	if room=="laundry":other=sky.seabirds[0][0]
	if room in ["office","platform"]:other=sky.cabins[0]
	var b:Vector3=other.global_position
	await frames(38)
	expect(near.global_position.distance_to(a)>1.,room+" train moves")
	expect(other.global_position.distance_to(b)>.04,room+" harbor moves")
	if room in ["office","platform"]:
		expect(sky.cabins.size()==16 and absf(other.global_rotation.z)<.065,room+" suspended cabins")
	var before:float=sky.time
	a=near.global_position
	b=other.global_position
	press(KEY_ESCAPE)
	press(KEY_ESCAPE,false)
	await frames(30)
	expect(g.mode=="pause" and sky.time==before and a==near.global_position and b==other.global_position,room+" paused")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE,false)
	await frames(6)
	expect(g.mode=="play" and sky.time>before,room+" resumed")
	if DisplayServer.get_name()!="headless":
		var line:Array=[]
		var cam=s.cam
		var old:Vector3=cam.position
		for z in [0.,z0,z1,-43.]:
			var point=Vector3(8.,2.4,z)
			var screen:Vector2=cam.unproject_position(point)
			cam.position=old+Vector3.RIGHT
			var shift:float=absf(cam.unproject_position(point).x-screen.x)
			cam.position=old
			line.append(snappedf(shift,.1))
		expect(line[0]>line[1] and line[1]>line[2] and line[2]>line[3] and line[3]>0.,room+" parallax")
		print("  ",room," projected shift in px per 1 m camera travel ",line)

func start()->void:
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	g.skip_save=true
	g.archive.latest={}
	g.begin_night()
	g.advance(true)
	g.archive.prefs.sfx=8
	g.audio.setup(g.archive.prefs)
	g.audio.inspect_audio=true
	expect(g.testing,"isolated progress")
	await stride("home",3.8,3.1,false,KEY_D,false,"deck",178)
	await stride("street",20.1,3.65,true,KEY_A,true,"puddle",133)
	await stride("office",5.6,3.95,true,KEY_D,false,"stone",135)
	await stride("platform",6.5,.91,true,KEY_D,true,"grate",38)
	await stride("home",6.3,4.16,false,KEY_W,false,"deck",93)
	await stride("street",17.3,.92,true,KEY_S,false,"puddle",99)
	await stride("home",6.3,4.24,false,KEY_D,false,"deck",84,KEY_W)
	await stride("street",23.3,1.12,true,KEY_A,true,"puddle",51,KEY_S)
	await ladder()
	for room in ["home","office","laundry","platform"]:await skyline(room)
	print("MOTION ",("PASS" if errors==0 else "FAILED")," | ",checks," checks, ",errors," errors, ",feet_seen," synchronised contacts, max drift %.2f mm"%(max_slip*1000.))
	if errors==0:g.close_game()
	else:quit(1)
