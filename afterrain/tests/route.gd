extends SceneTree
# End-to-end input test. Never touches normal save files. No gameplay state injection.
const Archive=preload("res://afterrain/core/archive.gd")
var g
var options:PackedStringArray
var held:Dictionary={}
var test_id:=""
var full:=true
var sacrifice:=false
var record:=false
var member:=0
var difficulty:=1
var checks:=0
var failed:=false
var longest:=0.
var total_skill:=0
var total_duet:=0
var peak_x:=0.
var pace:=0
var base:int
var prev_ms:int
var frames:=0
var tracking:=false
var hard_pause:=false
var phase_seen:=false
var turn:=0
var stage_now: String=""
var screenshot_index:=0
var on_floor_min:=99999.
var on_floor_max:=-99999.

func _initialize()->void:
	options=OS.get_cmdline_user_args()
	if not options.has("--last-call-test") or not OS.is_debug_build():
		printerr("Run this test with the Godot editor executable and -- --last-call-test")
		quit(2)
		return
	Input.use_accumulated_input=false
	call_deferred("start")

func report(s:String)->void:
	print("%6dms [%5d]  "%[Time.get_ticks_msec()-base,frames],s)

func expect(ok:bool,msg:String)->void:
	if failed: return
	if ok:
		checks+=1
		return
	failed=true
	report("FAILED: "+msg)
	if g and g.city.hero:
		print("State ",g.mode," position ",g.city.hero.position," focus ",g.city.highlighted," fight ",g.v.fight," map ",g.v.room," health ",g.v.hp," inputs ",held)
		if g.city.battle:
			for enemy in g.city.battle.foes: print(enemy.kind," ",enemy.pos," ",enemy.state," ",enemy.life)
	for key in held.keys(): press(key,false)
	quit(1)

func _process(_dt:float)->bool:
	frames+=1
	if not tracking or failed: return false
	# Window focus changes can clear the platform key state during an off-screen run.
	# Reissue only a physical press that the driver still owns and the OS has cleared.
	if DisplayServer.get_name()!="headless":
		for k in held.keys():
			if not Input.is_physical_key_pressed(k) and not Input.is_key_pressed(k):
				report("Focus reset, re-press "+OS.get_keycode_string(k))
				held.erase(k)
				press(k,true)
	var us=Time.get_ticks_usec()
	if prev_ms>0:
		var delta=(us-prev_ms)*.001
		longest=maxf(longest,delta)
		if delta>90.: report("slow %.1f ms"%delta)
	prev_ms=us
	if g.city.visible and g.city.hero and g.mode=="play":
		var p:Vector2=g.city.project(g.city.hero.position)
		if DisplayServer.get_name()!="headless" and (not g.city.track or g.city.battle.grounded):
			if p.x>1220. and p.x>on_floor_max: report("screen edge at %s %s -> %s"%[g.v.room,g.city.hero.position,p])
			on_floor_min=minf(on_floor_min,p.x)
			on_floor_max=maxf(on_floor_max,p.x)
		expect(g.v.hp>0 and g.v.hp<=100,"invalid life")
		expect(g.v.sync>=0. and g.v.sync<=100.,"synchronisation limits")
		expect(g.city.hero.position.is_finite(),"hero transform")
		if not g.city.track:
			expect(g.city.hero.position.y==0,"floor")
	return false

func press(k:int,active:=true)->void:
	if held.has(k)==active: return
	var e=InputEventKey.new()
	e.physical_keycode=k as Key
	e.keycode=k as Key
	e.pressed=active
	e.window_id=root.get_window_id()
	if active: held[k]=true
	else: held.erase(k)
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func clear_keys()->void:
	for key in held.keys(): press(key,false)

func hit(k:int)->void:
	press(k,true)
	press(k,false)

func wait(n:int)->void:
	for i in n: await process_frame

func until_mode(id:String,limit:=390)->void:
	for i in limit:
		if g.mode==id: return
		await process_frame
	expect(false,"waiting for "+id)

func finish_lines()->void:
	expect(g.mode=="dialogue","expected a conversation")
	report("Dialogue "+g.sequence)
	if record:
		if g.sequence in ["ring","soup","brief","phase","end_full","phone","tape","clear","chip"]:
			await wait(93)
		else: await wait(19)
	if g.sequence=="phase": phase_seen=true
	if g.sequence in ["ambush","warden","phase"]:
		expect(g.story[0][0]==g.District.SUPPORT[g.v.support][0],"selected channel leads "+g.sequence)
	if options.has("--read"):
		var last_line=-1
		for i in 65:
			if g.mode!="dialogue": break
			expect(g.line>=last_line,"conversation order")
			last_line=g.line
			hit(KEY_F)
			await wait(3)
	else:
		hit(KEY_ESCAPE)
		await wait(2)
	expect(g.mode!="dialogue","dialogue exit")

func walk(x:float,run:=true,tol:=.13)->void:
	expect(g.mode=="play","walk in play mode")
	if not g.city.track:
		var edge=maxf(1.5,.415*g.city.hero.position.z+.90)
		x=clampf(x,edge,g.city.stage_width-edge)
	var diff:float=x-g.city.hero.position.x
	if absf(diff)<=tol: return
	var direction=signf(diff)
	var key=KEY_D if diff>0 else KEY_A
	var fast:bool=run and not g.city.track
	if fast: press(KEY_SHIFT)
	press(key)
	for i in 1400:
		if g.mode!="play": break
		if (x-g.city.hero.position.x)*direction<=tol: break
		await process_frame
	press(key,false)
	if fast: press(KEY_SHIFT,false)
	if g.mode=="play": await wait(10 if fast else 6)
	if g.mode=="play": expect(absf(x-g.city.hero.position.x)<1.13,"reach %.2f"%x)

func ask(spot:String,travel_to:="")->void:
	var p:Vector3=g.city.point(spot)
	expect(p.x>0,"spot "+spot)
	await walk(clampf(p.x,1.56,g.city.stage_width-1.6),not record or spot in ["door","train","shop"])
	if not g.city.track and g.city.highlighted!=spot:
		var key=KEY_W if p.z<g.city.hero.position.z else KEY_S
		press(key)
		for i in 44:
			if g.city.highlighted==spot: break
			await process_frame
		press(key,false)
		await wait(6)
	expect(g.city.highlighted==spot,"interact with "+spot)
	if record: await wait(31)
	hit(KEY_F)
	await wait(1)
	if not travel_to.is_empty():
		if g.mode=="dialogue": await finish_lines()
		if g.mode=="threshold":
			if options.has("--detour"):
				hit(KEY_D)
				hit(KEY_ENTER)
				await until_mode("play")
				expect(g.v.room=="platform" and g.flag("bypass"),"return lift")
				await ask("hatch","shaft")
				expect(g.v.fight=="" and g.flag("warden"),"no replay of past encounters")
				await walk(33.90,false)
				hit(KEY_F)
				await wait(2)
				expect(g.mode=="threshold","re-open gate")
			if record: await wait(68)
			hit(KEY_F)
			await wait(2)
		expect(g.mode=="transit","begin travel toward "+travel_to)
		for i in 360:
			if g.mode!="transit": break
			await process_frame
		expect(g.mode!="transit" and g.v.room==travel_to,"arrived at "+travel_to)
		expect(g.crossing.entered and g.crossing.locked and g.crossing.door.did_open and g.crossing.door.did_close,"both doors completed "+travel_to)
		report("Room "+travel_to)
	if g.mode=="dialogue": await finish_lines()

func explore()->void:
	expect(g.v.room=="home" and g.mode=="play","first room")
	if full:
		var start_z:float=g.city.hero.position.z
		press(KEY_W)
		await wait(20)
		press(KEY_W,false)
		await wait(9)
		expect(g.city.hero.position.z<start_z-.5,"depth movement W")
		press(KEY_S)
		await wait(20)
		press(KEY_S,false)
		await wait(8)
		expect(absf(g.city.hero.position.z-start_z)<.30,"depth movement S")
		hit(KEY_C)
		await wait(2)
		expect(g.city.pulse_time>3.,"scan")
		for item in [["map",KEY_M],["log",KEY_L],["bag",KEY_I],["help",KEY_F1],["pause",KEY_ESCAPE]]:
			hit(item[1])
			await wait(2)
			expect(g.mode==item[0],"open "+item[0])
			var stamp:float=g.v.time
			await wait(7)
			expect(g.v.time==stamp,"pause "+item[0])
			hit(KEY_ESCAPE)
			await wait(2)
			expect(g.mode=="play","return to field")
		await ask("cat")
		await ask("window")
		await ask("pc")
		var money:int=g.v.credits
		await ask("pc")
		expect(g.v.credits==money,"no duplicate terminal payment")
	await ask("exit","street")
	if full:
		await ask("soup")
		expect(g.flag("voice"),"record 01")
	await ask("office","office")
	if full:
		await ask("board")
		await ask("ema")
	await ask("leo")
	expect(g.flag("brief"),"assignment active")
	if full: await ask("luna")
	await ask("shop")
	expect(g.mode=="loadout","dispatch screen")
	if record: await wait(78)
	hit([KEY_1,KEY_2,KEY_3][member])
	await wait(3)
	if full:
		hit(KEY_U)
		await wait(2)
		expect(g.v.tuned and g.v.credits==12,"upgrade price")
		hit(KEY_U)
		expect(g.v.credits==12,"no duplicate upgrade")
		hit(KEY_D)
		await wait(1)
		hit(KEY_SPACE)
	else: hit(KEY_ENTER)
	await wait(3)
	expect(g.v.support==member and g.v.stock==[2,1,0] and g.flag("kit"),"kit committed")
	if full:
		await ask("haruka")
		hit(KEY_I)
		await wait(3)
		hit(KEY_E)
		hit(KEY_D)
		hit(KEY_D)
		hit(KEY_1)
		await wait(2)
		expect(g.v.slots==[2,1],"quick slots")
		hit(KEY_A)
		hit(KEY_A)
		hit(KEY_1)
		hit(KEY_X)
		hit(KEY_X)
		hit(KEY_I)
		await wait(3)
		expect(g.v.slots==[0,1] and g.mode=="play","restore slots")
	await ask("door","street")
	if full:
		await ask("archive")
		expect(g.v.stock[1]==2 and g.v.credits==24 and g.flag("cache"),"city supply box")
		await ask("scrap")
		expect(g.mode=="loadout","second hand shop")
		hit(KEY_J)
		hit(KEY_ESCAPE)
		await wait(2)
		expect(g.v.stock[0]==3 and g.v.credits==10,"purchase injector")
		await ask("soda")
		expect(g.v.stock[2]==1,"battery")
		await ask("dream","laundry")
		expect(g.flag("vr"),"abandoned booth")
		await ask("washer")
		await ask("scarf")
		await ask("radio")
		expect(g.mode=="radio","radio control panel")
		hit(KEY_F)
		await wait(2)
		expect(g.receiver.warning>0,"radio static")
		hit(KEY_S)
		hit(KEY_F)
		await wait(2)
		expect(g.mode=="dialogue" and g.sequence=="station_id","FM bulletin")
		await finish_lines()
		await ask("radio")
		hit(KEY_C)
		await wait(9)
		expect(g.receiver.preset==1,"station scan")
		if record: await wait(97)
		hit(KEY_F)
		await wait(4)
		await finish_lines()
		expect(g.flag("letter"),"voicemail")
		await ask("leave","street")
		await ask("scrap")
		expect(g.mode=="gift","thank-you gift")
		if record: await wait(50)
		hit(KEY_D)
		hit(KEY_F)
		await wait(2)
		expect(g.flag("delivery") and g.flag("feedback"),"circuit selection")
	await ask("train","platform")
	if full: await ask("ticket")
	await ask("phone")
	expect(g.mode=="tune","return signal")
	await wait(184)
	if full:
		hit(KEY_R)
		await wait(33)
		hit(KEY_2)
		await wait(50)
		expect(g.mistakes==1 and g.steps.is_empty(),"failed tone retry")
		for digit in [KEY_1,KEY_4,KEY_3,KEY_1]:
			hit(digit)
			await wait(11 if not record else 26)
	else:
		for i in 2:
			hit(KEY_2)
			await wait(52)
		hit(KEY_K)
	await until_mode("dialogue")
	await finish_lines()
	expect(g.flag("line"),"telephone connected")
	await ask("machine")
	expect(g.v.fight=="mimic","start vending machine fight")

func recover()->void:
	var original=g.archive.latest.duplicate(true)
	hit(KEY_T)
	await wait(2)
	expect(g.v.ward,"activate ward")
	for i in 3400:
		if g.mode=="dead": break
		await process_frame
	expect(g.mode=="dead","death screen")
	await wait(8)
	hit(KEY_R)
	await wait(3)
	expect(g.v.fight==original.fight and g.mode=="play" and g.v.hp==original.hp,"retry health and encounter")
	expect(g.v.stock==original.stock and g.v.ward==original.ward,"retry state")
	expect(g.v.parts==original.parts and g.v.credits==original.credits,"retry rewards")
	report("Death / retry verified")

func battle(only_first:=false)->void:
	var id:String=g.v.fight
	expect(id!="","expect battle")
	var active=0
	var predator=g.city.battle.foes[0].boss if id=="mantis" else null
	var moves=[]
	var phase_hp=-1
	var paused_once=false
	var should_dodge=options.has("--dodge") and id=="mimic"
	for frame in 3500:
		if g.mode=="dialogue":
			clear_keys()
			await finish_lines()
		if g.mode=="dead":
			expect(false,"died in "+id)
			return
		if g.v.fight!=id or g.mode=="drill_score": break
		if frame==10 and not paused_once:
			clear_keys()
			hit(KEY_ESCAPE)
			await wait(3)
			var t:float=g.city.battle.clock
			var p:Vector3=g.city.hero.position
			await wait(14)
			expect(g.mode=="pause" and g.city.battle.clock==t and g.city.hero.position==p,"combat pause")
			hit(KEY_ESCAPE)
			await wait(2)
			paused_once=true
		var b=g.city.battle
		if predator!=null:
			var unit=b.foes[0]
			if b.phase and phase_hp<0:phase_hp=g.v.hp
			if unit.state in ["tell","strike","link","down","recover"] and (moves.is_empty() or moves[-1][0]!=unit.state):
				moves.append([unit.state,unit.style,unit.life,frame])
		var px:float=g.city.hero.position.x
		var nearest=null
		var dx=999.
		var open=null
		for e in b.foes:
			if e.dead or (e.transforming and e.kind=="mantis") or (only_first and e.number>=2): continue
			var d:float=e.pos.x-px
			if absf(d)<absf(dx):
				dx=d
				nearest=e
			if e.can_counter() and d*g.v.face>0: open=e
		if nearest==null:
			clear_keys()
			if only_first: break
			await wait(1)
			continue
		var gap=absf(dx)
		if g.v.hp<52 and g.v.stock[0]>0 and frame%9==0: hit(KEY_R)
		if not should_dodge and open and b.gun_cd<=0:
			hit(KEY_K)
		if should_dodge and nearest.state=="tell" and gap<2.8 and nearest.timer<.108 and b.dash_cd<=0:
			press(KEY_D,dx>0)
			press(KEY_A,dx<0)
			hit(KEY_SHIFT)
		if should_dodge and g.v.dodges>0:
			should_dodge=false
			report("Perfect dodge")
		if nearest.state=="tell" and nearest.style=="shock" and nearest.timer<.16 and b.grounded:
			hit(KEY_SPACE)
		if nearest.state=="tell" and nearest.style=="sweep" and nearest.timer<.12 and b.dash_cd<=0: hit(KEY_SHIFT)
		var approach=gap>1.33 or dx*g.v.face<-.16
		press(KEY_D,dx>0 and approach)
		press(KEY_A,dx<0 and approach)
		var wait_parry=id=="mimic" and g.v.parries==0 and frame<940
		press(KEY_J,gap<1.88 and not wait_parry and not should_dodge)
		if g.v.cool<=0 and gap<4.23 and id!="mimic" and not only_first and frame%8==5 and not nearest.transforming:
			hit(KEY_Q)
			total_skill+=1
		if g.v.sync>=100 and id in ["mantis","warden","ambush"] and gap<5.8 and frame%7==0 and g.mode=="play":
			hit(KEY_E)
			total_duet+=1
		active+=1
		await process_frame
	clear_keys()
	await wait(4)
	if g.mode=="dialogue": await finish_lines()
	if g.drill.on:expect(g.mode=="drill_score" and g.v.kills==1,"finish selected Mantis drill")
	elif not only_first: expect(g.flag(id) and g.v.fight!=id,"clear "+id)
	if predator!=null:
		report("Mantis actions "+str(moves))
		report("Disengages "+str(predator.leaps)+" hit totals "+str(predator.total_by_source))
		report("Mantis attempts "+str(predator.attempts)+" released "+str(predator.launched)+" phase HP "+str(phase_hp)+" body contacts "+str(predator.dealt))
	report("Fight "+id+"  ticks="+str(active)+"  HP="+str(g.v.hp)+"  parry="+str(g.v.parries)+"  best="+str(g.v.best)+"  x="+str(g.city.hero.position.x))

func jump_gap(x:float,dash:=false)->void:
	var b=g.city.battle
	press(KEY_D)
	for i in 172:
		if g.city.hero.position.x>=x: break
		await process_frame
	hit(KEY_SPACE)
	await wait(14)
	expect(not b.grounded and g.city.hero.position.y>1.7,"jump at %.2f"%x)
	if dash: hit(KEY_SHIFT)
	for j in 96:
		if b.grounded: break
		await process_frame
	press(KEY_D,false)
	await wait(3)
	expect(b.grounded and g.city.hero.position.x>=x+2.70,"land on far bank")
	report("Landed at "+str(g.city.hero.position))

func underground()->void:
	if sacrifice: await recover()
	await battle()
	expect(g.v.parries>0,"interrupt at commitment")
	if options.has("--dodge"): expect(g.v.dodges>0,"perfect dash")
	await ask("hatch","market")
	await battle()
	await ask("relay","shaft")
	await walk(5.65,false)
	press(KEY_W)
	await wait(47)
	press(KEY_W,false)
	await wait(6)
	expect(absf(g.city.hero.position.y-1.46)<.01,"climb")
	if full:
		press(KEY_D)
		for i in 180:
			if g.city.hero.position.y< -1.: break
			await process_frame
		press(KEY_D,false)
		await wait(48)
		expect(g.city.hero.position.y>1.4 and g.city.hero.position.x<10.1,"fall recovery")
		report("Recovered at "+str(g.city.hero.position))
	await jump_gap(9.48)
	await battle(true)
	if full:
		await ask("fuse")
		expect(g.flag("tape"),"recover voice 03 during swarm")
		hit(KEY_L)
		await wait(3)
		for n in 3:
			hit([KEY_1,KEY_2,KEY_3][n])
			await wait(3)
			expect(g.mode=="transcript" and g.transcript==n,"open transcript")
			hit(KEY_ESCAPE)
			await wait(3)
		hit(KEY_ESCAPE)
		await wait(2)
	await jump_gap(16.82,true)
	await battle()
	await walk(26.3,false)
	await until_mode("dialogue")
	await finish_lines()
	expect(g.v.fight=="warden","gate defender")
	await battle()
	await ask("gate","core")
	await battle()
	expect(phase_seen and g.flag("mantis"),"second phase")
	await ask("workman")
	await ask("trace")
	expect(g.flag("chip"),"evidence")
	await ask("out","return")
	if full:
		await ask("team")
		await ask("porch")
	await ask("finish")
	expect(g.mode=="coda","ending")
	expect(g.v.ending==("home" if full else "dawn"),"correct ending")
	await wait(80 if not record else 274)
	hit(KEY_F)
	await wait(5)
	expect(g.mode=="result" and g.v.clears==1 and g.v.kills==10,"results")
	expect(g.v.result.pay==56+g.v.result.parts*4+(24 if full else 0),"salvage payout")
	report("Ending "+g.v.ending+"  kills="+str(g.v.kills)+"  income="+str(g.v.income)+"  credits="+str(g.v.credits)+"  parry="+str(g.v.parries)+"  dodge="+str(g.v.dodges)+"  best="+str(g.v.best)+"  skills="+str(total_skill)+"  duets="+str(total_duet))
	if record: await wait(120)
	var prev=g.v.duplicate(true)
	hit(KEY_ESCAPE)
	await wait(7)
	hit(KEY_ENTER)
	await wait(5)
	expect(g.mode=="result" and g.v.credits==prev.credits,"resume closed run without duplicate pay")
	hit(KEY_ENTER)
	await wait(7)
	expect(g.v.run==2 and g.v.room=="office" and g.mode=="play","second run")
	expect(g.v.credits==prev.credits and g.v.slots==prev.slots and g.v.stock==prev.stock and g.v.tuned==prev.tuned,"carryover")
	expect(g.v.kills==0 and not g.flag("closed") and not g.flag("kit"),"reset encounter state")
	expect(total_skill>0 and total_duet>0,"support and duet used")

func storage()->void:
	expect(g.archive.directory.begins_with("user://last_call_qa/"),"qa namespace")
	var d=g.archive.directory
	var a=Archive.new()
	a.open(d)
	expect(a.latest==g.archive.latest and a.generation>4,"read most recent file")
	var older=a.unpack_slot((a.generation+1)%2)
	var recent=int(a.generation%2)
	var f=FileAccess.open(d+"/shift_%d.dat"%recent,FileAccess.WRITE)
	f.store_string("test interrupted write")
	f.close()
	var data=a.read_slots()
	expect(data==older.d and a.generation==older.gen,"recover previous generation")
	expect(a.write(g.v) and a.read_slots()==g.v,"replace failed snapshot")
	report("Save recovery OK")

func start()->void:
	base=Time.get_ticks_msec()
	full=not options.has("--short")
	sacrifice=options.has("--retry")
	record=options.has("--demo")
	if options.has("--squad"): member=int(options[options.find("--squad")+1])
	if options.has("--level"): difficulty=int(options[options.find("--level")+1])
	test_id="r%03d_%d"%[OS.get_process_id(),int(Time.get_unix_time_from_system())]
	var resuming=options.has("--resume-from")
	if resuming:
		var index=options.find("--resume-from")+1
		test_id=options[index] if index<options.size() else ""
		var rx=RegEx.new()
		rx.compile("^r[0-9]+_[0-9]+$")
		if rx.search(test_id)==null:
			printerr("Expected an identifier from --stop-at-station")
			quit(2)
			return
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	expect(g.testing,"test directory is isolated")
	g.archive.open("user://last_call_qa/"+test_id)
	if resuming:
		var before=g.archive.latest.duplicate(true)
		expect(before.get("fight")=="mimic" and before.get("room")=="platform","load station save in new process")
		if failed: return
		full=before.flags.has("voice")
		member=before.support
		difficulty=g.archive.prefs.difficulty
		g.audio.setup(g.archive.prefs)
		await wait(12)
		expect(g.mode=="title" and g.main_menu()[0][2]=="continue","resume is first menu item")
		hit(KEY_ENTER)
		await wait(5)
		expect(g.mode=="play" and g.v.fight=="mimic" and g.city.track,"continue engagement")
		expect(g.v.credits==before.credits and g.v.stock==before.stock and g.v.slots==before.slots,"preserved supplies")
		expect(g.v.flags==before.flags and g.v.support==member and g.v.log==before.log,"preserved case and channel")
		expect(g.city.hero.position.distance_to(Vector3(before.pos.x,0.,before.pos.y))<.01,"restored encounter position")
		tracking=true
		report("RESUME PASS from "+test_id+" difficulty="+str(difficulty)+" squad="+str(member))
		await underground()
		await storage()
		tracking=false
		report("PASS | process restart and ending, %d assertions"%checks)
		g.close_game()
		return
	g.archive.prefs.difficulty=difficulty
	g.archive.prefs.tips=true
	g.archive.prefs.speed=1
	g.archive.prefs.motion=true
	if options.has("--stems"):
		g.archive.prefs.music=0
		g.audio.setup(g.archive.prefs)
	await wait(13)
	tracking=true
	report("START squad="+str(member)+" difficulty="+str(difficulty)+" full="+str(full))
	if record: await wait(189)
	expect(g.mode=="title","title screen")
	hit(KEY_ENTER)
	await until_mode("dialogue")
	await finish_lines()
	if options.has("--sparring"):
		await sparring()
		report("SPARRING PASS | "+str(checks)+" assertions")
		g.close_game()
		return
	if options.has("--drills"):
		await drills()
		report("TRAINING PASS | "+str(checks)+" assertions")
		g.close_game()
		return
	await explore()
	if options.has("--stop-at-station"):
		expect(g.archive.latest.get("fight")=="mimic","write station checkpoint")
		expect(g.archive.save_options(),"save test settings")
		if failed: return
		tracking=false
		report("CHECKPOINT READY "+test_id)
		report("PASS | first process, %d assertions"%checks)
		g.close_game()
		return
	await underground()
	await storage()
	tracking=false
	var extra=""
	if DisplayServer.get_name()!="headless": extra=", projected hero x %.1f .. %.1f"%[on_floor_min,on_floor_max]
	report("PASS | %d assertions, %.1f sec simulated play, longest interval %.2f ms"%[checks,frames/60.,longest]+extra)
	g.close_game()

func pad(k:int)->void:
	for switch in [true,false]:
		var e=InputEventJoypadButton.new()
		e.device=0
		e.pressed=switch
		e.button_index=k as JoyButton
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func picture(label:String)->void:
	if DisplayServer.get_name()=="headless" or not options.has("--qa"): return
	await wait(2)
	RenderingServer.force_draw(false)
	var im=root.get_texture().get_image()
	var dir=options[options.find("--qa")+1]
	screenshot_index+=1
	im.save_png(dir+"/%02d_"%screenshot_index+label+".png")

func drills()->void:
	hit(KEY_ESCAPE)
	hit(KEY_W)
	hit(KEY_ENTER)
	await wait(3)
	expect(g.mode=="confirm" and g.prompt=="home","leave campaign")
	hit(KEY_A)
	hit(KEY_ENTER)
	await wait(4)
	expect(g.mode=="title","back to title")
	await picture("saved")
	var save=g.archive.read_slots()
	var serial=g.archive.generation
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_A)
	await wait(6)
	expect(g.uses_pad and g.mode=="drills","pad opens drills")
	await picture("choose")
	for kind in 3:
		if kind>0: hit(KEY_D)
		hit(KEY_S)
		hit(KEY_ENTER)
		await wait(4)
		expect(g.v.fight=="drill" and g.drill.kind==kind,"start training "+str(kind))
		if kind==0:
			pad(JOY_BUTTON_START)
			await wait(3)
			expect(g.mode=="pause","pad pauses")
			pad(JOY_BUTTON_A)
			await wait(2)
			expect(g.mode=="play","pad resumes")
		await picture("practice%d"%kind)
		var changed=kind==0 and options.has("--switch-level")
		if changed:
			hit(KEY_ESCAPE)
			for i in 4: hit(KEY_S)
			hit(KEY_ENTER)
			expect(g.mode=="settings","open training options")
			for i in 3: hit(KEY_S)
			hit(KEY_D)
			hit(KEY_A)
			hit(KEY_ESCAPE)
			hit(KEY_ESCAPE)
			expect(g.mode=="play" and not g.drill.ranked and g.archive.prefs.difficulty==difficulty,"changed and restored difficulty unranked")
		var did_parry=false
		for i in 4700:
			if g.mode!="play": break
			var b=g.city.battle
			var px:float=g.city.hero.position.x
			var near=null
			var dx=999.
			var counterable=false
			for e in b.foes:
				if e.dead: continue
				var d:float=e.pos.x-px
				if absf(d)<absf(dx):
					near=e
					dx=d
				if e.can_counter() and d*g.v.face>0: counterable=true
			if near!=null:
				var need=absf(dx)>1.15 or dx*g.v.face<-.2
				if kind==0 and dx>0: need=false
				press(KEY_D,dx>0 and need)
				press(KEY_A,dx<0 and need)
				if counterable and b.gun_cd<=0:
					if kind==0 and not did_parry:
						await picture("counter")
						did_parry=true
						pad(JOY_BUTTON_Y)
					else: hit(KEY_K)
				if kind==1 and near.state=="tell" and near.timer<.098 and b.dash_cd<=0: hit(KEY_SHIFT)
				if kind==2:
					press(KEY_J,absf(dx)<1.93)
					if g.v.hp<54 and g.v.stock[0]>0: hit(KEY_R)
					if g.v.cool<=0. and absf(dx)<5. and i%10==0: hit(KEY_Q)
					if g.v.sync>=100 and absf(dx)<6. and i%6==0: hit(KEY_E)
			else: clear_keys()
			await process_frame
		clear_keys()
		report("Training %d end mode=%s time=%.2f life=%d hits=%d parry=%d dodge=%d kills=%d score=%d"%[kind,g.mode,g.drill.seconds,g.v.hp,g.v.best,g.v.parries,g.v.dodges,g.v.kills,g.drill.result_score])
		expect(g.mode=="drill_score" and g.drill.record!=changed and g.drill.result_score>0,"finish scored trial")
		if kind<2: expect(g.drill.progress==3,"training counter")
		else: expect(g.v.kills==9,"three waves")
		await picture("record%d"%kind)
		hit(KEY_ESCAPE)
		await wait(4)
		expect(g.mode=="drills" and ((g.drill.best(difficulty,kind)>0)!=changed),"records reload")
	hit(KEY_ESCAPE)
	await wait(4)
	expect(g.mode=="title" and g.archive.read_slots()==save and g.archive.generation==serial,"practice left campaign intact")
	hit(KEY_ENTER)
	await wait(5)
	expect(g.mode=="play" and g.v.room=="home" and g.v.run==1,"campaign restore")


func sparring()->void:
	hit(KEY_ESCAPE)
	hit(KEY_W)
	hit(KEY_ENTER)
	await wait(3)
	expect(g.mode=="confirm" and g.prompt=="home","leave campaign")
	hit(KEY_A)
	hit(KEY_ENTER)
	await wait(4)
	var save=g.archive.read_slots()
	var serial=g.archive.generation
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_DPAD_DOWN)
	pad(JOY_BUTTON_A)
	await wait(6)
	pad(JOY_BUTTON_DPAD_LEFT)
	pad(JOY_BUTTON_DPAD_DOWN)
	await wait(5)
	expect(g.mode=="drills" and g.drill.kind==3,"choose fourth drill")
	await picture("training")
	if record:await wait(77)
	pad(JOY_BUTTON_A)
	await wait(15)
	var d=g.drill
	var book=d.rehearsal
	expect(g.mode=="patterns" and book.selected==0 and d.on,"preview mode")
	expect(not g.city.hero.visible and g.city.battle.clock>0.,"preview animated")
	await picture("preview")
	if options.has("--gallery"):
		for n in range(1,9):
			if n%3==0:hit(KEY_S)
			hit(KEY_D)
			await wait(85)
			expect(book.selected==n,"preview grid "+str(n))
			await picture("sample_"+book.move_id())
			await wait(10)
			await picture("sample2_"+book.move_id())
		hit(KEY_ESCAPE)
		await wait(3)
		expect(g.mode=="drills" and not d.on,"preview back")
		hit(KEY_ESCAPE)
		await wait(3)
		expect(g.mode=="title" and g.archive.read_slots()==save and g.archive.generation==serial,"preview left campaign intact")
		return
	var peak=0
	for i in range(9):
		if i>0:
			if i%3==0:hit(KEY_S)
			hit(KEY_D)
		expect(g.mode=="patterns" and book.selected==i,"drill choice "+str(i))
		await wait(11 if not record else 103)
		report("DEMO SELECT "+book.NAMES[i])
		await picture("ready_"+str(i))
		hit(KEY_ENTER)
		await wait(3)
		expect(g.mode=="play" and g.city.room=="core" and g.v.support==1 and g.city.hero.visible,"new simulated arena")
		expect(d.ranked==(i==0) and g.city.battle.phase==book.overload(),"rules for selected drill")
		var b=g.city.battle
		var creature=b.foes[0]
		# Let the first move play so that all single-pattern starts are tested.
		if i!=0:
			for k in 310:
				if creature.state=="strike":break
				await process_frame
			expect(creature.state=="strike" and creature.style==book.move_id(),"first attack "+book.move_id())
			await wait(13)
			await picture("attack_"+str(i))
			if record:await wait(32)
		await battle()
		expect(g.mode=="drill_score" and d.result_score>0,"completed drill")
		if i==0:
			peak=d.result_score
			expect(d.record and b.circuit.unbound and b.phase,"full scored duel reaches second phase")
		else:
			expect(not d.record and not b.circuit.linked and creature.boss.attempts.keys()==[book.move_id()],"single move only")
		expect(d.best(difficulty,3)==peak,"full record preserved")
		await picture("score_"+str(i))
		if record:await wait(53)
		hit(KEY_ESCAPE)
		await wait(4)
		expect(g.mode=="patterns" and book.selected==i,"return to same choice")
	hit(KEY_ESCAPE)
	await wait(3)
	expect(g.mode=="drills" and d.best(difficulty,3)==peak,"duel record reload")
	hit(KEY_ESCAPE)
	await wait(3)
	expect(g.mode=="title" and g.archive.read_slots()==save and g.archive.generation==serial,"duels left campaign intact")
	hit(KEY_ENTER)
	await wait(5)
	expect(g.mode=="play" and g.v.room=="home" and g.v.run==1,"resume after duels")
