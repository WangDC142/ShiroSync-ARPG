extends SceneTree
# This suite needs a real viewport. It follows the regions emitted by _draw
# and sends input through Godot, including changes of device mid-menu.
const Atlas=preload("res://afterrain/ui/symbols.gd")
var g
var checks:=0
var regions:=0
var failed:=false

func _initialize()->void:
	if not OS.get_cmdline_user_args().has("--last-call-test") or not OS.is_debug_build() or DisplayServer.get_name()=="headless":
		quit(2)
		return
	Input.use_accumulated_input=false
	call_deferred("run")

func check(ok:bool,what:String)->void:
	if failed:return
	if not ok:
		print("FAIL ",what," mode=",g.mode," highlighted=",g.city.highlighted," controls=",g.ui.hit)
		failed=true
		quit(2)
		return
	checks+=1

func frames(n:=3)->void:
	for i in n:await process_frame
	await RenderingServer.frame_post_draw

func has(id:String)->bool:
	for cmd in g.ui.hit:
		if cmd[1]==id:return true
	return false

func audit()->void:
	for cmd in g.ui.hit:
		var r:Rect2=cmd[0]
		check(r.has_area() and g.ui.CANVAS.has_point(r.get_center()),"off-screen "+cmd[1])
		check(g.ui.hit_at(r.get_center())==cmd[1],"covered control "+cmd[1])
		regions+=1

func click(id:String,px:=-1.)->void:
	var at:=Vector2.ZERO
	for cmd in g.ui.hit:
		if cmd[1]==id:at=cmd[0].get_center()
	check(at!=Vector2.ZERO,"no control "+id)
	if failed:return
	if px>=0.:at.x=px
	check(g.ui.hit_at(at)==id,"unexpected mouse target "+id)
	for active in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=active
		e.position=at
		e.global_position=at
		root.push_input(e,true)
	await frames()

func pad_event(key:int,pressed:bool)->void:
	var e=InputEventJoypadButton.new()
	e.device=0
	e.button_index=key as JoyButton
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func pad(key:int)->void:
	pad_event(key,true)
	pad_event(key,false)
	await frames()

func trigger(axis:int)->void:
	for value in [.93,1.,.87,.0]:
		var event=InputEventJoypadMotion.new()
		event.device=0
		event.axis=axis as JoyAxis
		event.axis_value=value
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await frames()

func place(room:String,at:Vector2)->void:
	g.change("play")
	g.v.pos=at
	g.v.fight=""
	g.v.room=room
	g.city.load_room(g)
	g.show_intro=.0
	g.notice_t=.0
	g.city.update_camera(.0,true)
	await frames(5)

func run()->void:
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	g.skip_save=true
	g.archive.open("user://last_call_qa/panels_%d_%d"%[OS.get_process_id(),int(Time.get_unix_time_from_system())])
	g.archive.latest={}
	g.archive.prefs.motion=true
	g.archive.prefs.tips=true
	await frames(8)
	audit()
	var cells:={}
	for name in Atlas.INDEX:
		var r=Atlas.region(name)
		check(not cells.has(r.position) and Rect2(Vector2.ZERO,Atlas.SHEET.get_size()).encloses(r),"atlas "+name)
		cells[r.position]=true
	for group in g.ui.BASICS:
		for entry in group:check(Atlas.INDEX.has(entry[0]),"basic icon "+entry[0])
	for entry in g.ui.MOVES:check(Atlas.INDEX.has(entry[0]),"move icon "+entry[0])
	for name in g.ui.LANDMARK.values():check(Atlas.INDEX.has(name),"map icon "+name)
	for name in g.ui.TRIAL_SIGNS+g.ui.PATTERN_SIGNS:check(Atlas.INDEX.has(name),"drill icon "+name)
	print("ATLAS ",cells.size()," unique glyphs")
	g.begin_night()
	g.advance(true)
	g.open_page("help","play")
	await frames()
	audit()
	await click("next")
	audit()
	var at:Vector3=g.city.hero.position
	var since:float=g.v.time
	for i in g.ui.MOVES.size():
		await click("move_%d"%i)
		check(g.selection==1 and g.cursor==i,"select move %d"%i)
		check(g.ui.demo.active and g.ui.demo.part==i and g.ui.demo.rig.visible,"visible demonstration %d"%i)
		await frames(8)
	await click("demo")
	var held_frame:int=g.ui.demo.cursor
	await frames(4)
	check(g.ui.demo.frozen and held_frame==g.ui.demo.cursor,"pause example")
	await pad(JOY_BUTTON_A)
	check(not g.ui.demo.frozen and held_frame!=g.ui.demo.cursor,"unfreeze example by controller")
	g.archive.prefs.motion=false
	await frames()
	check(g.ui.demo.frozen and g.ui.demo.cursor==g.ui.demo.focus,"reduced motion key pose")
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(g.cursor==0 and g.ui.demo.cursor==g.ui.demo.FOCUS[0],"wrap to first example")
	await click("seek_move",840.)
	var picked:int=g.ui.demo.cursor
	check(picked>=37 and picked<=39 and g.ui.demo.frozen and not g.ui.demo.scrubbing,"scrub timeline")
	await click("seek_move",722.)
	check(g.ui.demo.cursor==0 and g.ui.demo.frozen,"rewind without resuming")
	check(g.city.hero.position==at and g.v.time==since,"reading does not move player or advance campaign")
	await click("back")
	check(g.mode=="play" and not g.ui.demo.active,"close help")
	g.archive.prefs.motion=true
	await place("office",Vector2(18.51,2.82))
	check(g.city.highlighted=="haruka" and has("ok"),"right edge prompt")
	audit()
	await click("ok")
	check(g.mode=="dialogue" and g.sequence=="haruka","open conversation at edge")
	await pad(JOY_BUTTON_Y)
	check(g.mode=="play" and g.uses_pad,"skip on Y")
	g.archive.prefs.motion=false
	g.archive.prefs.tips=false
	await place("office",Vector2(16.74,2.33))
	check(g.city.highlighted=="shop" and has("ok") and not has("scan") and not has("pack"),"essentials when hints off")
	audit()
	g.mark("brief")
	g.outfit()
	await frames()
	audit()
	await click("pick_1")
	check(g.support_pick==1 and not g.flag("kit"),"preview ally")
	var amount:int=g.v.stock[0]
	var money:int=g.v.credits
	await click("pick_3")
	check(g.v.stock[0]==amount+1 and g.v.credits==money-14,"buy exactly one")
	await click("pick_7")
	check(g.mode=="play" and g.flag("kit") and g.v.support==1,"confirm dispatch")
	g.open_store(false)
	await frames()
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(g.uses_pad and g.support_pick==2,"next support")
	await pad(JOY_BUTTON_START)
	check(g.mode=="play" and g.v.support==2,"Menu confirms loadout")
	g.archive.prefs.tips=true
	await frames()
	await click("pack")
	check(g.mode=="bag" and not g.uses_pad,"mouse retakes control")
	audit()
	for i in [3,2,0,1]:
		await click("tab_%d"%i)
		check(g.tab==i and g.card==0,"inventory tab %d"%i)
		audit()
	await click("card_1")
	await click("one")
	check(g.v.slots==[1,0],"avoid duplicate quick item")
	g.v.stock[2]=2
	g.v.sync=.0
	await click("card_2")
	await click("two")
	check(g.v.slots==[1,2],"set second slot")
	await click("ok")
	check(g.v.sync==35. and g.v.stock[2]==1,"consume from inventory")
	await pad(JOY_BUTTON_X)
	check(g.v.slots==[2,1],"X selects LT")
	await pad(JOY_BUTTON_Y)
	check(g.v.slots==[1,2],"Y selects RT")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.tab==2,"RB category")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.tab==1,"LB category")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_LEFT_STICK)
	check(g.mode=="play" and g.city.pulse_time>0.,"LS scan")
	await pad(JOY_BUTTON_BACK)
	check(g.mode=="map","View map")
	audit()
	g.remember("夜班一","记录一")
	g.remember("夜班二","记录二")
	g.mark("voice")
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(g.mode=="log","map to case file")
	audit()
	await click("entry_1")
	check(g.logged==1 and g.log_focus==-1,"inspect journal")
	await click("voice_2")
	check(g.mode=="log" and g.log_focus==2,"missing tape remains locked")
	await click("voice_0")
	check(g.mode=="transcript" and g.transcript==0,"owned tape opens")
	audit()
	await click("back")
	check(g.mode=="log","transcript returns to archive")
	await click("back")
	check(g.mode=="play","close archive")
	g.change("gift")
	await frames()
	audit()
	await click("pick_1")
	check(g.cursor==1 and not g.flag("delivery") and g.mode=="gift","preview upgrade first")
	await click("ok")
	check(g.mode=="play" and g.flag("delivery") and g.flag("feedback") and not g.flag("rescue"),"confirm selected upgrade")
	g.change("threshold")
	await frames()
	audit()
	await click("back")
	check(g.mode=="play" and g.trip.is_empty(),"stay in gallery")
	print("PANELS desk, prompts, map and inventory OK")
	await instruments()
	await drills()
	if failed:return
	print("PASS: ",checks," panel assertions, ",regions," visible click regions checked")
	g.close_game()

func instruments()->void:
	await place("laundry",Vector2(14.33,2.3))
	g.receiver.open(g)
	await frames()
	audit()
	await click("dial",576.48)
	check(g.receiver.value==964 and g.receiver.preset==1 and not g.receiver.drag,"dial mapping")
	await click("left")
	check(g.receiver.value==963,"step left")
	await click("right")
	check(g.receiver.value==964,"step right")
	await click("scan")
	check(g.receiver.value==1053,"next station")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.receiver.value==906,"cycle stations")
	await click("back")
	check(g.mode=="play","put radio back")
	g.start_tune()
	await frames()
	audit()
	await click("two")
	check(g.mistakes==1 and g.steps.is_empty(),"wrong tone")
	await click("replay")
	check(g.play_seq>=.0 and g.issue<=0.,"replay resets warning")
	await click("two")
	check(g.mistakes==2 and has("auto"),"assistant available")
	await click("auto")
	check(g.steps==g.PUZZLE and g.issue>.0,"auto response")
	g.start_tune()
	await frames()
	for key in ["one","four","three","one"]:await click(key)
	check(g.steps==g.PUZZLE and g.mistakes==0,"four manual tones")
	await frames(66)
	check(g.mode=="dialogue" and g.sequence=="phone","tune calls back")
	g.change("play")
	print("PANELS dial and phone OK")

func check_overlay()->void:
	var position:Vector3=g.city.hero.position
	var clock:float=g.city.battle.clock
	var time:float=g.drill.seconds
	g.open_page("help","play")
	await frames()
	await click("next")
	await frames(8)
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	press.position=Vector2(735.,566.)
	root.push_input(press,true)
	await frames(2)
	var drag=InputEventMouseMotion.new()
	drag.position=Vector2(945.,566.)
	drag.relative=Vector2(210.,.0)
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	await frames(2)
	check(g.ui.demo.scrubbing and g.ui.demo.cursor>69,"drag through attack")
	press.pressed=false
	press.position=Vector2(956.,568.)
	root.push_input(press,true)
	await frames(2)
	check(g.ui.demo.frozen and not g.ui.demo.scrubbing,"release scrubber")
	check(g.city.hero.position==position and clock==g.city.battle.clock and time==g.drill.seconds,"simulation isolated from guide")
	await pad(JOY_BUTTON_B)
	check(g.mode=="play" and not g.ui.demo.active and g.city.battle.clock>clock and g.drill.seconds>time,"back to live battle")

func drills()->void:
	g.archive.prefs.motion=true
	g.drill.open(g)
	await frames()
	audit()
	for i in 4:
		await click("trial_%d"%i)
		check(g.drill.kind==i,"select drill %d"%i)
	for i in 3:
		await click("ally_%d"%i)
		check(g.drill.member==i,"select ally %d"%i)
	await click("ok")
	check(g.mode=="patterns","open previews")
	audit()
	for j in 9:
		await click("form_%d"%j)
		check(g.mode=="patterns" and g.drill.rehearsal.selected==j,"preview form %d"%j)
	await click("back")
	await click("trial_2")
	await click("ok")
	check(g.mode=="play" and g.drill.on and g.city.track,"roof battle")
	await check_overlay()
	g.v.hp=36
	g.v.sync=100.
	await frames()
	audit()
	await click("slot1")
	check(g.v.hp==81 and g.v.stock[0]==1,"HUD heal")
	await click("slot2")
	check(g.v.ward and g.v.stock[1]==0,"HUD shield")
	await click("support")
	check(g.v.cool>8. and not g.city.battle.fx_people.is_empty(),"HUD support")
	await click("sync")
	check(g.v.sync<100 and g.city.battle.fx_people.size()>=3,"HUD team attack")
	g.drill.start(g)
	await frames(4)
	g.v.hp=28
	await trigger(JOY_AXIS_TRIGGER_LEFT)
	check(g.v.hp==73 and g.v.stock[0]==1,"single LT event per press")
	await trigger(JOY_AXIS_TRIGGER_RIGHT)
	check(g.v.ward and g.v.stock[1]==0,"RT shield")
	pad_event(JOY_BUTTON_DPAD_UP,true)
	await pad(JOY_BUTTON_X)
	await frames(4)
	pad_event(JOY_BUTTON_DPAD_UP,false)
	check(g.mode=="play" and g.city.battle.action=="rise","D-pad + X stays in combat")
	await pad(JOY_BUTTON_DPAD_DOWN)
	check(g.mode=="play","down does not open file in combat")
	g.drill.start(g)
	await frames(4)
	pad_event(JOY_BUTTON_A,true)
	await frames(9)
	pad_event(JOY_BUTTON_A,false)
	check(g.city.hero.position.y>.7 and not g.city.battle.grounded,"A jump")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(g.city.battle.action=="dash","RB air dash")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	check(g.v.cool>9.,"LB support")
	g.v.sync=100.
	await pad(JOY_BUTTON_RIGHT_STICK)
	check(g.v.sync<100. and g.uses_pad,"RS team attack")
	check(g.archive.latest.is_empty(),"no campaign write")
	print("PANELS training, combat HUD and controller OK")
