extends SceneTree

var g
var options: PackedStringArray
var path:String
var checks:=0
var shot:=0
var failed:=false
var held:={}
func _initialize()->void:
	options=OS.get_cmdline_user_args()
	if not options.has("--last-call-test") or not OS.is_debug_build():
		quit(2)
		return
	Input.use_accumulated_input=false
	call_deferred("run")

func expect(val:bool,msg:String)->void:
	if failed: return
	if not val:
		print("FAIL ",msg," mode=",g.mode," cursor=",g.cursor)
		if g.city.hero: print(" position ",g.city.hero.position)
		failed=true
		quit(2)
		return
	checks+=1
	print("OK ",msg)

func frames(n:int)->void:
	for i in n: await process_frame

func send(k:int,is_down:bool)->void:
	var e=InputEventKey.new()
	e.physical_keycode=k as Key
	e.keycode=k as Key
	e.pressed=is_down
	e.window_id=root.get_window_id()
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k:int)->void:
	send(k,true)
	send(k,false)

func click(p:Vector2,button:=1)->void:
	# push_input dispatches the event through the root viewport in design units.
	for active in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=p
		e.global_position=p
		e.button_index=button as MouseButton
		e.pressed=active
		root.push_input(e,true)
	await frames(3)

func snap(id:String)->void:
	if DisplayServer.get_name()=="headless": return
	await frames(2)
	RenderingServer.force_draw(false)
	var im=root.get_texture().get_image()
	shot+=1
	im.save_png(path+"/%02d_"%shot+id+".png")

func run()->void:
	path=options[options.find("--qa")+1] if options.has("--qa") else "user://"
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	g.archive.open("user://last_call_qa/touch_%d_%d"%[OS.get_process_id(),int(Time.get_unix_time_from_system())])
	await frames(11)
	expect(g.mode=="title","entry")
	await snap("title")
	await click(Vector2(193,458))
	expect(g.mode=="settings","open settings with mouse")
	await click(Vector2(580,183))
	expect(g.archive.prefs.music==6,"decrease music gain")
	await click(Vector2(760,245))
	expect(g.archive.prefs.sfx==9,"raise effects gain")
	await click(Vector2(760,305))
	expect(g.archive.prefs.speed==2,"instant dramatic text")
	await click(Vector2(580,365))
	expect(g.archive.prefs.difficulty==0,"story mode")
	await click(Vector2(582,423))
	expect(not g.archive.prefs.motion,"reduced motion")
	await click(Vector2(438,610))
	expect(g.mode=="title","apply settings")
	var storage=g.Archive.new()
	storage.open(g.archive.directory)
	expect(storage.prefs==g.archive.prefs,"preferences persist")
	await click(Vector2(232,405))
	expect(g.mode=="drills","training via mouse")
	await click(Vector2(1073,262))
	await click(Vector2(1006,548))
	expect(g.mode=="patterns" and g.drill.kind==3,"open Mantis preview by mouse")
	await click(Vector2(110,401))
	expect(g.drill.rehearsal.move_id()=="rebound","choose return rush by mouse")
	await snap("preview")
	await click(Vector2(116,633))
	expect(g.mode=="drills" and not g.drill.on,"back from preview")
	await click(Vector2(785,261))
	await click(Vector2(521,556))
	expect(g.drill.kind==2 and g.drill.member==2,"choose team and drill")
	await click(Vector2(1006,548))
	expect(g.mode=="play" and g.drill.on,"launch simulation")
	var b=g.city.battle
	send(KEY_D,true)
	while g.city.hero.position.x<9.03 and b.clock<2.1: await process_frame
	send(KEY_D,false)
	send(KEY_W,true)
	tap(KEY_J)
	await frames(7)
	send(KEY_W,false)
	expect(b.action=="rise" and g.city.hero.position.y>0.1,"rising attack")
	expect(b.foes[0].lifted>0.02,"launch target")
	await snap("launch")
	await frames(8)
	send(KEY_J,true)
	await frames(11)
	send(KEY_J,false)
	await snap("combo")
	send(KEY_S,true)
	for i in 25:
		if b.action=="dive": break
		if i%4==0: tap(KEY_J)
		await frames(1)
	expect(b.action=="dive","plunge")
	send(KEY_S,false)
	for i in 25:
		if b.grounded: break
		await frames(1)
	await snap("impact")
	expect(b.grounded and b.chain>=2,"impact and chain")
	tap(KEY_F1)
	await frames(3)
	tap(KEY_D)
	await frames(5)
	expect(g.mode=="help" and g.selection==1,"advanced help")
	await snap("moves")
	await click(Vector2(1195,80))
	expect(g.mode=="play","close help")
	tap(KEY_ESCAPE)
	await frames(3)
	await click(Vector2(164,539))
	expect(g.mode=="confirm" and g.prompt=="home","ask to exit training")
	await click(Vector2(843,429))
	expect(g.mode=="pause","cancel exit")
	await click(Vector2(165,545))
	await click(Vector2(531,435))
	expect(g.mode=="title" and g.archive.latest.is_empty(),"leave without save")
	await click(Vector2(213,349))
	await frames(3)
	expect(g.mode=="dialogue" and g.sequence=="ring","mouse begins new night")
	await click(Vector2(653,548))
	expect(g.line==1,"click through dialogue")
	await click(Vector2(1178,57))
	expect(g.mode=="play" and g.flag("call"),"skip current scene only")
	await click(Vector2(1220,55))
	expect(g.mode=="map","open objective map")
	await click(Vector2(1195,85))
	expect(g.mode=="play","close map")
	tap(KEY_I)
	await frames(3)
	await click(Vector2(430,183))
	expect(g.tab==2,"inventory filter")
	await click(Vector2(191,334))
	await click(Vector2(1195,85))
	tap(KEY_ESCAPE)
	await frames(2)
	expect(g.mode=="pause","keyboard pause")
	tap(KEY_ESCAPE)
	await frames(2)
	var x=g.city.hero.position.x
	var j=InputEventJoypadMotion.new()
	j.device=0
	j.axis=JOY_AXIS_LEFT_X
	j.axis_value=.91
	Input.parse_input_event(j)
	await frames(20)
	expect(g.uses_pad and g.city.hero.position.x>x+.25,"pad left stick")
	j.axis_value=0.
	Input.parse_input_event(j)
	await frames(8)
	var v=g.city.hero.position
	g.lose_focus()
	expect(g.mode=="play","QA background bypass")
	g.testing=false
	g.lose_focus()
	expect(g.mode=="pause","real focus loss pauses")
	g.testing=true
	await frames(40)
	expect(v==g.city.hero.position,"paused position")
	print("PASS: ",checks," control assertions")
	g.close_game()
