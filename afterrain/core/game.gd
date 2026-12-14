extends Node

const District=preload("res://afterrain/core/district.gd")
const Lines=preload("res://afterrain/core/dialogue.gd")
const Drills=preload("res://afterrain/core/drills.gd")
const Receiver=preload("res://afterrain/core/receiver.gd")
const Archive=preload("res://afterrain/core/archive.gd")
const Library=preload("res://afterrain/world/library.gd")
const KEYS={
	"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],
	"ok":[KEY_F,KEY_ENTER,KEY_KP_ENTER],"back":[KEY_ESCAPE,KEY_BACKSPACE],"jump":[KEY_SPACE],
	"dash":[KEY_SHIFT],"attack":[KEY_J],"pulse":[KEY_K],"support":[KEY_Q],"sync":[KEY_E],
	"slot1":[KEY_R],"slot2":[KEY_T],"pack":[KEY_TAB,KEY_I],"map":[KEY_M],"scan":[KEY_C],
	"log":[KEY_L],"swap":[KEY_X],"tune":[KEY_U],"one":[KEY_1],"two":[KEY_2],"three":[KEY_3],
	"four":[KEY_4],"full":[KEY_F11],"skip":[KEY_CTRL],"help":[KEY_F1]
}
const PAD={
	JOY_BUTTON_A:"ok",JOY_BUTTON_B:"back",JOY_BUTTON_X:"attack",JOY_BUTTON_Y:"pulse",
	JOY_BUTTON_LEFT_SHOULDER:"support",JOY_BUTTON_RIGHT_SHOULDER:"dash",
	JOY_BUTTON_START:"back",JOY_BUTTON_BACK:"map",JOY_BUTTON_LEFT_STICK:"scan",JOY_BUTTON_RIGHT_STICK:"sync",
	JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down"
}
const PUZZLE=[0,3,2,0]
const TUNES=["tune_a","tune_b","tune_c","tune_d"]
const CODE= ["one","two","three","four"]
const RETURN_POS={"mimic":12.38,"ambush":2.90,"swarm":2.72,"warden":25.86,"mantis":5.28}
var archive=Archive.new()
var receiver=Receiver.new()
var drill=Drills.new()
var v:Dictionary=Archive.fresh()
var art
var ui
var fx
var city
var audio
var mode := "title"
var cursor := 0
var previous := "title"
var sequence := ""
var line := 0
var reveal := 0.0
var story: Array=[]
var time := 0.0
var notice := ""
var notice_t := 0.
var save_icon := 0.0
var state_time := 0.0
var trip := ""
var fade := 0.
var landing := Vector2.ZERO
var arrived := false
var travel_fight := ""
const Crossing=preload("res://afterrain/core/crossing.gd")
var crossing
var prompt := ""
var selection := 0
var card := 0
var tab := 0
var logged := 0
var transcript:=-1
var log_focus:=-1
var support_pick := 0
var band := 0
var steps:Array=[]
var blink := 0.
var issue := 0.0
var play_seq := -1.0
var tone_index := 0
var mistakes := 0
var uses_pad := false
var pad_latch := Vector2.ZERO
var trigger_latches := [false,false]
var resume_pause := "play"
var skip_hold := 0.0
var ring_time := 0.0
var show_intro := 0.
var testing := false
var skip_save := false
var travel_cue := ""
var buy_kind := ""
var film_time := 0.

func _ready() -> void:
	testing=OS.get_cmdline_user_args().has("--last-call-test") and OS.is_debug_build()
	archive.open("user://last_call_qa" if testing else "user://last_call")
	art=Library.new()
	city=$Stage
	ui=$Overlay/Interface
	fx=$Overlay/Effects
	audio=$Audio
	city.hide()
	ui.connect_game(self)
	fx.g=self
	build_inputs()
	audio.setup(archive.prefs)
	if not testing: fullscreen(archive.prefs.full)
	audio.theme("line","rain")
	if archive.damaged and archive.latest.is_empty(): note("记录损坏，暂无可读取的进度。",8.)
	get_tree().auto_accept_quit=false
	if testing and OS.get_cmdline_user_args().has("--empty-menu"): archive.latest={}
	get_window().focus_exited.connect(lose_focus)

func build_inputs() -> void:
	for action in KEYS:
		var tag="night_"+action
		if InputMap.has_action(tag): continue
		InputMap.add_action(tag,.23)
		for k in KEYS[action]:
			var ev=InputEventKey.new()
			ev.physical_keycode=k
			InputMap.action_add_event(tag,ev)
		for i in PAD:
			if PAD[i]!=action and not (action=="jump" and i==JOY_BUTTON_A): continue
			var joy=InputEventJoypadButton.new()
			joy.button_index=i
			InputMap.action_add_event(tag,joy)
	for d in ["left","right","up","down"]:
		var event=InputEventJoypadMotion.new()
		event.axis=JOY_AXIS_LEFT_X if d in ["left","right"] else JOY_AXIS_LEFT_Y
		event.axis_value=-1.0 if d in ["left","up"] else 1.0
		InputMap.action_add_event("night_"+d,event)

func stick() -> Vector2:
	return Input.get_vector("night_left","night_right","night_up","night_down",.22)

func down(action: String) -> bool:
	return Input.is_action_pressed("night_"+action)

func snd(id: String,amount:=0.) -> void:
	audio.cue(id,amount)

func fullscreen(enabled: bool) -> void:
	if DisplayServer.get_name()=="headless": return
	get_window().mode=Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED

func lose_focus() -> void:
	if testing: return
	if mode=="play": pause()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		if mode in ["play","bag","map","log","help","pause","settings","loadout","confirm"] and city.visible: checkpoint_if_safe()
		close_game()

func close_game()->void:
	if mode=="closing": return
	mode="closing"
	set_process_input(false)
	set_physics_process(false)
	set_process(false)
	audio.stop_all()
	# Allow the audio mixer to retire its last playback handles before teardown.
	var until=Time.get_ticks_msec()+145
	while Time.get_ticks_msec()<until: await get_tree().process_frame
	get_tree().quit()

func flag(id: String) -> bool: return v.flags.has(id)
func mark(id: String) -> void:
	v.flags[id]=true
	if city and city.decor: city.decor.apply_state(v.flags)

func note(text: String, duration:=2.25) -> void:
	notice=text
	notice_t=duration

func remember(title: String,body: String) -> void:
	for old in v.log:
		if old[0]==title: return
	v.log.push_front([title,body])
	if v.log.size()>22: v.log.resize(22)

func change(id: String, index:=0) -> void:
	mode=id
	cursor=index
	state_time=0.
	skip_hold=0.
	if ui:
		ui.hit.clear()
		ui.hover=""
		ui.queue_redraw()
	audio.duck=mode in ["pause","settings","dialogue","log","tune","map","bag","help","confirm","radio","gift","threshold","transcript"]

func checkpoint() -> bool:
	if skip_save or drill.on: return true
	if not archive.write(v):
		note("存档未写入，请检查存储空间或文件权限。",5.)
		return false
	save_icon=1.34
	return true

func checkpoint_if_safe() -> void:
	if not v.fight.is_empty() or not city.visible: return
	if city.track and city.battle and (not city.battle.grounded or city.battle.climbing): return
	if city.hero.position.y<-.1 or v.hp<=0: return
	v.pos=Vector2(city.hero.position.x,city.hero.position.z)
	checkpoint()

func reset_ui() -> void:
	notice_t=0.
	logged=0
	transcript=-1
	log_focus=-1
	card=0
	tab=0
	steps=[]
	ring_time=0.
	fade=0.
	film_time=0.
	ui.hover=""
	blink=0.
	fx.reset_world()

func begin_night(again:=false) -> void:
	var prev=v
	receiver=Receiver.new()
	v=Archive.fresh()
	if again:
		v.run=prev.run+1
		v.clears=prev.clears
		v.stock=prev.stock.duplicate()
		v.slots=prev.slots.duplicate()
		v.credits=prev.credits
		v.tuned=prev.tuned
		v.room="office"
		v.pos=Vector2(9.06,3.12)
		v.flags={"call":true,"brief":true}
		v.support=prev.support
		v.log=[["换班","再去七号站走一趟。物资、余额和已强化的模块已保留。"]]
	change("play")
	reset_ui()
	city.show()
	city.load_room(self)
	music()
	show_intro=2.94
	v.pos=Vector2(city.hero.position.x,city.hero.position.z)
	checkpoint()
	if not again:
		snd("call")
		speak("ring")
	else: note("第 %02d 次出勤　·　余额、物资和强化已保留"%v.run)

func continue_game() -> void:
	if drill.on:
		drill.start(self)
		return
	var state=archive.read_slots()
	if state.is_empty():
		note("未找到可用的现场记录")
		change("title")
		return
	v=state
	reset_ui()
	if flag("closed"):
		change("result")
		city.hide()
		audio.theme("return","air")
		return
	city.show()
	change("play")
	city.load_room(self)
	music()
	show_intro=2.23
	if archive.damaged: note("已从上一份完整记录恢复。",4.)
	if not flag("call"):
		snd("call")
		speak("ring")

func title() -> void:
	if drill.on: drill.leave(self)
	city.hide()
	change("title")
	reset_ui()
	audio.theme("line","rain")

func music() -> void:
	var loc=District.PLACES[v.room]
	var song:String=loc[3]
	if v.fight=="mimic": song="relay"
	if v.room=="core" and flag("mantis"): song="return"
	audio.theme(song,loc[4])

func travel(to: String,x: float,z:=2.70,encounter:="",cue:="") -> void:
	trip=to
	travel_fight=encounter
	travel_cue=cue
	landing=Vector2(x,z)
	change("transit")
	fade=0.
	arrived=false
	crossing=Crossing.new()
	crossing.prepare(self)

func step_trip(dt:float)->void:
	crossing.cross(self,dt)

func start_encounter(id: String) -> void:
	v.fight=id
	v.face=1
	v.hp=maxi(v.hp,60)
	v.pos=Vector2(RETURN_POS[id],3.30)
	city.hero.position=Vector3(v.pos.x,0.,v.pos.y)
	city.begin()
	music()
	checkpoint()
	speak(id)

func win_encounter() -> void:
	if drill.on:
		drill.advance(self)
		return
	var cleared:String=v.fight
	mark(cleared)
	v.fight=""
	v.hp=mini(v.hp+8,100)
	snd("found")
	city.release()
	if v.room in ["market","shaft"]:
		city.begin()
		if v.room=="shaft" and cleared=="swarm" and city.hero.position.x>=25.3:
			city.hero.position.x=25.28
		city.battle.walk_max=21.83 if v.room=="market" else 34.40
	if cleared=="warden":
		add_item(0,1)
		note("守卫已停机　·　回收急救针")
	if cleared=="mantis":
		mark("mantis")
		city.hero.position.x=clampf(city.hero.position.x,3.24,16.60)
		city.hero.position.z=3.12
		remember("第十二名被困者","实验室已安全。找到穿黄雨衣的检修员，回收培养舱里的芯片。")
		music()
	if cleared=="mimic": remember("一条线","十一份报警，十二名被困者。江满是自己接上去的。")
	city.find_focus()
	checkpoint_if_safe()
	match cleared:
		"mimic": speak("opened")
		"mantis": speak("clear")
		"ambush": note("外骨骼已解除　·　向右接通检修电源")
		"swarm": note("电缆鼠已清除　·　沿检修道向右前进" if flag("tape") else "上层平台还有一盘没听过的磁带　·　可返回调查",3.8)
		_: pass

func lose() -> void:
	change("dead")
	snd("break")
	notice_t=0.

func gain(amount: int) -> void:
	v.credits+=amount
	v.income+=amount

func add_item(index: int,qty: int) -> int:
	var n=mini(qty,int(District.ITEMS[index][5])-int(v.stock[index]))
	v.stock[index]+=n
	return n

func buy(index: int) -> void:
	var item=District.ITEMS[index]
	if index==4 and v.tuned:
		note("同步模块已经强化")
		return
	if index<3 and v.stock[index]>=item[5]:
		note("已达到携带上限")
		return
	if v.credits<item[4]:
		note("信用点不足，还差 %d 点"%(item[4]-v.credits))
		return
	v.credits-=item[4]
	if index==4: v.tuned=true
	else: add_item(index,1)
	note(("已强化　" if index==4 else "购入　")+item[1]+"　−%d"%item[4])
	snd("supply")
	checkpoint_if_safe()

func use(index:int) -> void:
	if v.stock[index]<1:
		note(District.ITEMS[index][1]+"已用尽",1.4)
		return
	match index:
		0:
			if v.hp>=100:
				note("生命已满",1.26)
				return
			v.hp=mini(100,v.hp+45)
			note("急救针　·　生命 %d / 100"%v.hp,1.28)
		1:
			if v.ward:
				note("屏障已启动",1.22)
				return
			v.ward=true
			note("应急屏障已启动",1.28)
		2:
			if v.sync>=100 and v.cool<=0:
				note("同步与支援已就绪")
				return
			v.sync=minf(100.,v.sync+35.)
			v.cool=maxf(0.,v.cool-5.)
			note("共鸣电池　·　同步提升，支援回充",1.6)
	v.stock[index]-=1
	snd("supply")
	fx.spawn("guard",city.hero.position+Vector3.UP,1,1.)
	checkpoint_if_safe()

func speak(id: String) -> void:
	sequence=id
	story=Lines.LINES[id]
	if Lines.FIELD_LEADS.has(id):
		story=story.duplicate()
		story.push_front([District.SUPPORT[v.support][0],Lines.FIELD_LEADS[id][v.support]])
	if id=="phone" and not flag("voice") and not flag("name"):
		story=story.duplicate(true)
		story[1][1]="你刚才说，站台上还有十一个人。你把自己算进去了吗？"
	line=0
	reveal=0.
	change("dialogue")
	if id!="ring": snd("tick")

func advance(all:=false) -> void:
	var spoken:String=story[line][1]
	if not all and reveal<spoken.length():
		reveal=spoken.length()
		return
	line+=1
	reveal=0.
	if line<story.size() and not all:
		snd("tick")
		return
	change("play")
	snd("back",-3.)
	match sequence:
		"ring":
			mark("call")
			remember("23:17　末班来电","旧七号站停运三年，今晚却有人从站台打来电话。去中横街找雷欧。")
			show_intro=3.5
		"cat":
			mark("cat")
			note("麻团睡得正香。")
		"window":
			mark("window")
			remember("窗外","路过七号站的末班车，依旧会鸣一次笛。")
		"pc":
			if not flag("pc"):
				mark("pc")
				gain(8)
				note("已提取夜班津贴　+8 信用点")
		"soup": memory(0)
		"brief":
			mark("brief")
			remember("十一份报案","无人机上报了完全相同的心跳。先去分部右侧整备，再调查中横街东端的七号站。")
		"supply": outfit()
		"notice":
			mark("notice")
			remember("市政封签 07","分部西边有一个备用箱。脉冲反制可多获得 0.43 秒失衡时间。")
			note("已取得封签编号　·　脉冲反制强化")
		"scrap":
			mark("zhou")
			remember("最后一盘带子","旧件铺的周伯，把录音机借给了溢流井的检修班。")
			open_store(true)
		"vr":
			mark("vr")
			remember("支线　第三十七天","空舱自动续费了三十七天。去虚拟洗衣房，找出未送达的语音邮件。")
			travel("laundry",2.65,2.48,"","memory_in")
			return
		"washer":
			mark("laundry_bill")
			remember("取衣单背面","老地方。请把柜台上的收音机调到 96.4 MHz。")
			note("已记下频率　·　96.4 MHz")
			snd("found")
		"scarf":
			mark("scarf")
			remember("围巾的主人","流苏用铜线修补过。标签上绣着周记电器行。")
		"letter":
			mark("letter")
			remember("未送达的留言","一把伞够两个人用。回到中横街，把这条语音邮件交给旧件铺的周伯。")
			note("留言已保存　·　从左侧退出，回中横街找周伯",3.4)
		"delivery":
			change("gift")
			return
		"station": mark("arrived")
		"badge": memory(1)
		"phone":
			mark("line")
			remember("站台的声音","江满借售货机的扬声器求救。电话亭东侧的机器还在发声。")
		"relay":
			travel("shaft",2.72,3.3,"swarm")
			return
		"tape": memory(2)
		"clear":
			note("去培养舱左侧找江满")
		"wake","wake_full":
			mark("wake")
			v.ending="home" if sequence=="wake_full" else "dawn"
		"chip":
			mark("chip")
			remember("第十三条录音","芯片里有人用律的声音，提前一分钟拨通了夜勤线。")
			note("物证归档　·　黑色芯片")
		"end_full","end":
			finish()
			return
		_: pass
	if mode in ["play","loadout"] and v.fight.is_empty(): checkpoint_if_safe()
	city.find_focus()

func memory(i: int) -> void:
	var entry=District.MEMORIES[i]
	if flag(entry[0]): return
	mark(entry[0])
	remember("录音 %02d　%s"%[i+1,entry[1]],entry[2])
	v.sync=minf(100.,v.sync+18.)
	gain(6)
	note("录音 %d / 3　·　%s　 +6 信用点"%[District.memories(v.flags),entry[1]],3.1)
	snd("found")

func outfit() -> void:
	if not flag("supply"):
		add_item(0,2)
		add_item(1,1)
		mark("supply")
		note("出勤配给已发放　·　两支急救针，一块屏障")
		snd("supply")
	open_store(false)

func open_store(is_scrap: bool) -> void:
	buy_kind="scrap" if is_scrap else "kit"
	support_pick=v.support
	change("loadout",3 if is_scrap else support_pick)

func close_store(commit: bool) -> void:
	if commit and buy_kind=="kit":
		v.support=support_pick
		mark("kit")
		city.pose(city.look)
		snd("confirm")
		note(District.SUPPORT[v.support][0]+"已接入　·　从左侧出口回到中横街")
	change("play")
	checkpoint_if_safe()

func finish() -> void:
	if not flag("closed"):
		var base=56
		var salvage:int=v.parts*4
		var extra=District.memories(v.flags)*8
		v.result={"base":base,"salvage":salvage,"extra":extra,"parts":v.parts,"pay":base+salvage+extra}
		v.credits+=v.result.pay
		v.parts=0
		v.clears+=1
		mark("closed")
		checkpoint()
	city.hide()
	change("coda")
	film_time=0.
	snd("seal")
	audio.theme("return","air")

func interact() -> void:
	city.find_focus()
	var k:String=city.highlighted
	if k.is_empty():
		if city.track: return
		ping()
		return
	city.decor.life.stuff.respond(k)
	city.decor.life.handles.engage(k)
	match k:
		"cat","window","pc","ema","haruka","luna","relay","team","washer","scarf","porch":
			speak("debrief" if k=="team" else k)
		"exit": travel("street",2.72)
		"lift": travel("home",15.37)
		"soup": speak("soup_again" if flag("voice") else "soup")
		"archive":
			if not flag("notice"): note("需要市政封签　·　去分部公告板看一看")
			else:
				mark("cache")
				gain(12)
				var count=add_item(1,1)
				note("已开箱　+12 信用点"+("　屏障 +1" if count>0 else "　屏障已达上限"))
				snd("supply")
				checkpoint_if_safe()
		"office": travel("office",2.46)
		"door": travel("street",17.43)
		"board": speak("notice")
		"leo": speak("brief_after" if flag("brief") else "brief")
		"shop":
			if not flag("brief"): note("先在全息桌旁找雷欧接案")
			elif not flag("supply"): speak("supply")
			else: outfit()
		"soda":
			if flag("drink"): note("空的。找零盘里还留着半个瓶盖。")
			elif v.stock[2]>=3: note("电池已达上限")
			else:
				mark("drink")
				add_item(2,1)
				snd("found")
				note("找零盘里有一块共鸣电池　+1")
				checkpoint_if_safe()
		"scrap":
			if flag("letter") and not flag("delivery"): speak("delivery")
			elif flag("zhou"): open_store(true)
			else: speak("scrap")
		"dream":
			if flag("vr"): travel("laundry",2.65,2.48)
			else: speak("vr")
		"leave": travel("street",39.42,2.72)
		"radio":
			if flag("letter"): speak("rain_cassette")
			else: receiver.open(self)
		"train":
			if not flag("kit"): note("需要出勤许可　·　先去第七分部整备")
			else: travel("platform",2.83,2.72,"","station" if not flag("arrived") else "")
		"west": travel("street",45.02)
		"ticket": speak("badge")
		"phone":
			if flag("line"): speak("phone")
			else: start_tune()
		"machine":
			if not flag("line"): note("机器在复述电话里的声音。先去左边的公用电话。")
			else: start_encounter("mimic")
		"hatch":
			if not flag("mimic"): note("解除售货机干扰后才能启动检修梯")
			elif flag("warden"): travel("shaft",31.82,3.3)
			else: travel("market",2.90,3.30,"ambush","ambush")
		"fuse": speak("tape")
		"gate":
			change("threshold")
			snd("confirm")
		"workman":
			if not flag("wake"): speak("wake_full" if District.memories(v.flags)==3 else "wake")
			else: note("江满已经醒了。他在等你带他回去。")
		"trace":
			if not flag("wake"): note("先看看穿黄雨衣的检修员")
			else: speak("chip")
		"out":
			if not flag("chip"): note("先救醒江满，再回收培养舱前的黑色芯片")
			else: travel("return",17.34)
		"finish": speak("end_full" if v.ending=="home" else "end")

func ping() -> void:
	if city.pulse_time>1.49: return
	snd("scan",-1.)
	city.pulse_time=3.3
	fx.spawn("scan",city.hero.position+Vector3.UP,1,1.)
	# Nearby labels already travel with their objects while the scanner runs.

func start_tune() -> void:
	steps=[]
	mistakes=0
	change("tune")
	audio.silence("call")
	snd("confirm",-5.)
	replay()

func replay() -> void:
	steps.clear()
	play_seq=0.
	tone_index=0
	issue=0.

func enter_tone(i: int) -> void:
	if issue>0: return
	play_seq=-1.
	cursor=i
	band=i
	blink=.37
	snd(TUNES[i])
	if i!=PUZZLE[steps.size()]:
		mistakes+=1
		snd("back")
		issue=.76
		steps=[]
		return
	steps.append(i)
	if steps.size()==4:
		issue=1.05
		snd("seal")

func tune_step(dt: float) -> void:
	blink=maxf(0,blink-dt)
	if play_seq>=0:
		play_seq+=dt
		if tone_index<PUZZLE.size() and play_seq>.72+tone_index*.51:
			band=PUZZLE[tone_index]
			blink=.42
			snd(TUNES[band])
			tone_index+=1
		if play_seq>2.83: play_seq=-1.
	elif issue>0.:
		issue-=dt
		if issue<=0. and steps.size()==4: speak("phone")

func current_id() -> String:
	match v.room:
		"home": return "exit"
		"street": return "train" if flag("kit") else "office"
		"office": return "door" if flag("kit") else "shop" if flag("brief") else "leo"
		"laundry":
			if flag("letter"): return "leave"
			if not flag("laundry_bill"): return "washer"
			return "radio"
		"platform":
			if not flag("line"): return "phone"
			if not flag("mimic"): return "machine"
			return "hatch"
		"market": return "relay"
		"shaft": return "gate"
		"core": return "workman" if not flag("wake") else "trace" if not flag("chip") else "out"
		"return": return "finish"
	return ""

func objective() -> String:
	if drill.on: return drill.goal()
	match v.fight:
		"mimic": return "切断售货机的干扰"
		"ambush": return "解除外骨骼的控制"
		"swarm": return "穿过溢流井，清除电缆鼠"
		"warden": return "击破守卫的护甲"
		"mantis":
			if city.battle and city.battle.circuit.linked: return "切断回声锁"
			return "切断螳螂与培养舱的连接"
	match current_id():
		"washer": return "看看还在转的红色洗衣机"
		"radio": return "到右侧柜台，调到 96.4 MHz"
		"leave": return "从左侧退出沉浸舱"
		"exit": return "从右侧舱门前往中横街"
		"office": return "到第七分部找雷欧"
		"leo": return "与全息桌旁的雷欧交谈"
		"shop": return "在右侧军需台确认支援"
		"door": return "从左侧出口返回中横街"
		"train": return "去东端的旧七号站"
		"phone": return "接通站台的公用电话"
		"machine": return "调查右侧的售货机"
		"hatch": return "乘东侧检修梯前往地下"
		"relay": return "启动右侧的检修电源"
		"gate": return "进入回声实验室" if flag("warden") else "沿检修道向东前进"
		"workman": return "救醒穿黄雨衣的江满"
		"trace": return "回收培养舱前的芯片"
		"out": return "从东侧出口带江满离开"
		"finish": return "回到余姨的面摊"
	return "调查旧站来电"

func _physics_process(dt: float) -> void:
	if city==null: return
	if mode=="play":
		v.time+=dt
		v.cool=maxf(0,v.cool-dt)
	if mode=="transit": step_trip(dt)
	city.tick(dt)
	if drill.on: drill.tick(self,dt)

func _process(dt: float) -> void:
	var delta=minf(dt,.1)
	time+=delta
	state_time+=delta
	save_icon=maxf(0,save_icon-delta)
	notice_t=maxf(0,notice_t-delta)
	if mode=="play":
		show_intro=maxf(0,show_intro-delta)
		if v.room=="platform" and not flag("line"):
			ring_time-=delta
			if ring_time<=0:
				snd("call",-6.)
				ring_time=6.72
	elif mode=="tune": tune_step(delta)
	elif mode=="radio": receiver.tick(delta)
	elif mode=="dialogue":
		reveal+=delta*[29.,56.,9999.][archive.prefs.speed]
		if down("skip"):
			skip_hold+=delta
			if skip_hold>.43: advance(true)
		else: skip_hold=0.
	elif mode=="coda": film_time+=delta
	ui.preview_step(delta)
	ui.queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_node_ready(): return
	var cmd=""
	if event is InputEventKey and event.pressed and not event.echo:
		uses_pad=false
		var key=event.physical_keycode if event.physical_keycode else event.keycode
		for k in KEYS:
			if key in KEYS[k]:
				cmd=k
				break
	elif event is InputEventMouseMotion:
		if mode=="help" and selection==1 and ui.demo!=null and ui.demo.scrubbing and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):ui.demo.seek_pointer(event.position.x)
		if mode=="radio" and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) and receiver.drag: receiver.mouse(event.position.x)
		if event.relative.length()>1.0:
			uses_pad=false
			ui.mouse_at(event.position)
		return
	elif event is InputEventMouseButton and not event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			receiver.drag=false
			if ui.demo!=null:ui.demo.scrubbing=false
	elif event is InputEventMouseButton and event.pressed:
		uses_pad=false
		if event.button_index==MOUSE_BUTTON_RIGHT:
			cmd="pulse" if mode=="play" and city.track else "back"
		elif event.button_index==MOUSE_BUTTON_LEFT:
			cmd=ui.hit_at(event.position)
			if mode=="help" and cmd=="seek_move" and ui.demo!=null:
				ui.demo.scrubbing=true
				ui.demo.seek_pointer(event.position.x)
				return
			if mode=="radio" and cmd=="dial":
				receiver.drag=true
				receiver.mouse(event.position.x)
				return
			if cmd=="":
				if mode in ["dialogue","coda"]: cmd="ok"
				elif mode=="play": cmd="attack" if city.track else "ok"
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: cmd="up"
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: cmd="down"
	elif event is InputEventJoypadMotion:
		if event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			var trg=0 if event.axis==JOY_AXIS_TRIGGER_LEFT else 1
			if event.axis_value>.66 and not trigger_latches[trg]:
				trigger_latches[trg]=true
				cmd="slot1" if trg==0 else "slot2"
			elif event.axis_value<.3: trigger_latches[trg]=false
		elif event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			var axis=0 if event.axis==JOY_AXIS_LEFT_X else 1
			if absf(event.axis_value)<.36: pad_latch[axis]=0
			elif absf(event.axis_value)>.68 and pad_latch[axis]==0:
				pad_latch[axis]=signf(event.axis_value)
				cmd=(["left","up"] if event.axis_value<0 else ["right","down"])[axis]
				if mode=="play":
					uses_pad=true
					return
		if cmd!="": uses_pad=true
	elif event is InputEventJoypadButton and event.pressed:
		uses_pad=true
		cmd=PAD.get(event.button_index,"")
		if mode=="play":
			if event.button_index==JOY_BUTTON_A and city.track: cmd="jump"
			if event.button_index==JOY_BUTTON_B: cmd="ok" if city.track else "dash"
			if event.button_index==JOY_BUTTON_Y and not city.track: cmd="pack"
			if not city.track and event.button_index==JOY_BUTTON_DPAD_UP: cmd="pack"
			if not city.track and event.button_index==JOY_BUTTON_DPAD_DOWN: cmd="log"
		elif mode=="map" and event.button_index==JOY_BUTTON_DPAD_DOWN: cmd="log"
		elif mode=="loadout" and event.button_index==JOY_BUTTON_START: cmd="accept"
		elif mode=="dialogue" and event.button_index==JOY_BUTTON_Y: cmd="skip"
		elif mode=="bag":
			if event.button_index==JOY_BUTTON_X: cmd="one"
			if event.button_index==JOY_BUTTON_Y: cmd="two"
			if event.button_index==JOY_BUTTON_RIGHT_SHOULDER: cmd="sync"
	if not cmd.is_empty():
		get_viewport().set_input_as_handled()
		command(cmd)

func pause() -> void:
	snd("back")
	change("pause")

func open_page(id: String,from_id: String) -> void:
	previous=from_id
	selection=0
	logged=0
	log_focus=-1
	transcript=-1
	if id=="bag":
		tab=0
		card=0
	change(id)
	snd("confirm")

func ask(id: String) -> void:
	prompt=id
	resume_pause=mode
	change("confirm",1)
	snd("back")

func main_menu() -> Array:
	var entries=[]
	if not archive.latest.is_empty(): entries.append(["继续出勤","CONTINUE","continue"])
	entries.append_array([["开始游戏" if archive.latest.is_empty() else "重新开始","NEW GAME","new"],["天台训练","TRAINING","training"],["系统设置","OPTIONS","settings"],["退出游戏","QUIT","quit"]])
	return entries

func pause_menu() -> Array:
	return [["继续行动","RESUME","play"],["外勤背包","INVENTORY","bag"],["案件档案","CASE FILE","log"],["操作说明","CONTROLS","help"],["系统设置","OPTIONS","settings"],["重新训练" if drill.on else "从记录重试","RESTART","retry"],["返回标题","TITLE","home"]]

func navigate(cmd: String, count: int) -> String:
	if cmd.begins_with("pick_"):
		cursor=clampi(cmd.trim_prefix("pick_").to_int(),0,count-1)
		return "ok"
	if cmd in ["up","down"]:
		cursor=posmod(cursor+(1 if cmd=="down" else -1),count)
		snd("tick")
	return cmd

func menu_action(id: String) -> void:
	match id:
		"training": drill.open(self)
		"new":
			if not archive.latest.is_empty(): ask("new")
			else: begin_night()
		"continue": continue_game()
		"quit": ask("quit")
		"play": change("play")
		"bag","log","settings","help": open_page(id,mode)
		"retry","home": ask(id)

func command(cmd: String) -> void:
	if cmd=="full":
		archive.prefs.full=not archive.prefs.full
		fullscreen(archive.prefs.full)
		archive.save_options()
		return
	if mode=="play" and drill.on and drill.cooldown>0. and cmd not in ["back","help"]: return
	if mode=="loadout" and cmd=="jump": cmd="accept"
	elif mode!="play" and cmd=="jump": cmd="ok"
	if mode=="play":
		if drill.on and cmd in ["map","log"]:
			open_page("help","play")
			return
		match cmd:
			"back": pause()
			"ok": interact()
			"map","log","help": open_page(cmd,"play")
			"pack": open_page("bag","play")
			"slot1","slot2": use(v.slots[0 if cmd=="slot1" else 1])
			"scan": ping()
			_:
				if city.track and city.battle: city.battle.command(cmd)
		return
	match mode:
		"title","pause":
			var entries=main_menu() if mode=="title" else pause_menu()
			cmd=navigate(cmd,entries.size())
			if cmd=="ok":
				snd("confirm")
				menu_action(entries[cursor][2])
			elif cmd=="back":
				if mode=="pause": change("play")
				else: ask("quit")
			elif cmd=="help": open_page("help",mode)
		"confirm":
			cmd=navigate(cmd,2)
			if cmd in ["left","right"]: cursor=1-cursor
			if cmd=="back" or (cmd=="ok" and cursor==1):
				snd("back")
				change(resume_pause)
			elif cmd=="ok":
				match prompt:
					"quit": close_game()
					"new": begin_night()
					"home":
						checkpoint_if_safe()
						title()
					"retry": continue_game()
		"dialogue":
			if cmd=="ok": advance()
			elif cmd=="skip" and uses_pad: advance(true)
			elif cmd in ["advance_all","back"]: advance(true)
		"tune":
			if cmd=="back": change("play")
			elif cmd in ["left","right"]: cursor=posmod(cursor+(1 if cmd=="right" else -1),4)
			elif cmd in ["ok","one","two","three","four"]: enter_tone(cursor if cmd=="ok" else CODE.find(cmd))
			elif cmd in ["slot1","support","replay"]: replay()
			elif cmd=="auto" or (cmd=="pulse" and mistakes>=2):
				if mistakes>=2:
					steps=PUZZLE.duplicate()
					play_seq=-1.
					issue=.7
					snd("seal")
		"drills": drill.offer(self,cmd)
		"patterns": drill.rehearsal.offer(self,drill,cmd)
		"drill_score":
			if cmd in ["left","right"]:cmd="down"
			cmd=navigate(cmd,2)
			if cmd=="back": drill.return_to_menu(self)
			elif cmd=="ok":
				if cursor==0: drill.start(self)
				else: drill.return_to_menu(self)
		"radio": receiver.command(cmd)
		"gift":
			if cmd.begins_with("pick_"):
				cursor=clampi(cmd.trim_prefix("pick_").to_int(),0,1)
				snd("tick")
				return
			cmd=navigate(cmd,2)
			if cmd in ["left","right"]: cursor=1-cursor
			if cmd=="back":
				change("play")
				note("随时可以回来找周伯改装。")
			elif cmd=="ok" and not flag("delivery"):
				mark("delivery")
				mark("rescue" if cursor==0 else "feedback")
				snd("seal")
				gain(9)
				remember("第三十七天　结案","留言已交付。周伯为小白加装了"+("守夜回路，致命伤时恢复 36 点生命，每次出勤限一次。" if cursor==0 else "回流电路，每次脉冲反制恢复 8 点生命。"))
				var part="守夜回路" if cursor==0 else "回流电路"
				change("play")
				note("改装完成　·　"+part+"　 退回 9 信用点",3.4)
				checkpoint_if_safe()
		"loadout": handle_store(cmd)
		"bag": handle_bag(cmd)
		"log":
			if cmd in ["log","back","pack"]: change(previous)
			elif cmd in ["one","two","three"] or cmd.begins_with("voice_"):
				open_transcript(CODE.find(cmd) if not cmd.begins_with("voice_") else cmd.trim_prefix("voice_").to_int())
			elif cmd=="ok" and log_focus>=0: open_transcript(log_focus)
			elif cmd in ["left","right"]:
				log_focus=0 if log_focus<0 else -1
				snd("tick")
			elif cmd in ["up","down"]:
				var direction=1 if cmd=="down" else -1
				if log_focus>=0: log_focus=posmod(log_focus+direction,3)
				elif not v.log.is_empty(): logged=posmod(logged+direction,v.log.size())
				snd("tick")
			elif cmd.begins_with("entry_"):
				log_focus=-1
				logged=cmd.trim_prefix("entry_").to_int()
		"transcript":
			if cmd in ["log","back","pack","ok"]:
				change("log")
				snd("back")
		"threshold":
			cmd=navigate(cmd,2)
			if cmd in ["left","right"]: cursor=1-cursor
			if cmd=="back":
				snd("back")
				change("play")
			elif cmd=="ok":
				if cursor==0: travel("core",5.28,3.30,"mantis","crisis")
				else:
					mark("bypass")
					remember("检修梯直通权限","守卫的授权已经解除。旧站东侧检修梯可以直接返回实验室闸门。")
					travel("platform",22.61,2.41)
		"map":
			if cmd in ["back","map","ok","pack"]: change(previous)
			elif cmd=="log": open_page("log","play")
		"help":
			if cmd in ["ok","demo"] and selection==1:
				if ui.demo!=null:ui.demo.toggle()
			elif cmd in ["ok","help","back","pack"]: change(previous)
			elif cmd in ["left","right","next"]:
				selection=1-selection
				cursor=0
				snd("tick")
			elif cmd in ["up","down"] and selection==1:
				cursor=posmod(cursor+(1 if cmd=="down" else -1),ui.MOVES.size())
				snd("tick")
			elif cmd.begins_with("move_"):
				cursor=clampi(cmd.trim_prefix("move_").to_int(),0,ui.MOVES.size()-1)
				snd("tick")
		"settings": handle_settings(cmd)
		"dead":
			if cmd in ["ok","slot1"]: continue_game()
			elif cmd=="back":
				if drill.on: drill.return_to_menu(self)
				else: title()
		"coda":
			if cmd in ["ok","back"] and film_time>.36: change("result")
		"result":
			if cmd in ["left","right"]:cmd="down"
			cmd=navigate(cmd,2)
			if cmd=="ok":
				if cursor==0: begin_night(true)
				else: title()
			elif cmd=="back": title()

func open_transcript(i:int) -> void:
	log_focus=i
	if not flag(District.MEMORIES[i][0]):
		snd("back")
		return
	transcript=i
	snd(TUNES[i],-4.)
	change("transcript")

func handle_settings(cmd: String) -> void:
	var options=["music","sfx","speed","difficulty","motion","tips","full","done"]
	if cmd.begins_with("less_") or cmd.begins_with("more_"):
		cursor=cmd.get_slice("_",1).to_int()
		cmd="left" if cmd.begins_with("less") else "right"
	cmd=navigate(cmd,options.size())
	if cmd=="back" or (cursor==7 and cmd=="ok"):
		archive.save_options()
		snd("back")
		change(previous)
		return
	if cmd not in ["left","right","ok"] or cursor>=7: return
	var k:String=options[cursor]
	if k=="difficulty" and drill.on: drill.ranked=false
	var p=archive.prefs
	var step=1 if cmd!="left" else -1
	if cursor<=1: p[k]=clampi(p[k]+step,0,10)
	elif cursor<=3: p[k]=posmod(p[k]+step,3)
	else: p[k]=not p[k]
	if k=="full": fullscreen(p.full)
	audio.setup(p)
	archive.save_options()
	snd("tick")

func handle_store(cmd: String) -> void:
	if cmd=="back":
		close_store(false)
		return
	var shop=buy_kind=="scrap"
	if cmd=="accept":
		close_store(true)
		return
	if cmd in ["one","two","three"] and not shop:
		cursor=CODE.find(cmd)
		support_pick=cursor
		snd("tick")
	elif cmd in ["up","down"]:
		var d=1 if cmd=="down" else -1
		if shop: cursor=3+posmod(cursor-3+d,5)
		elif cursor<3: cursor=posmod(cursor+d,3)
		else: cursor=3+posmod(cursor-3+d,5)
		if cursor<3: support_pick=cursor
		snd("tick")
	elif cmd in ["left","right"] and not shop:
		cursor=(3+cursor) if cursor<3 else support_pick
		snd("tick")
	elif cmd in ["attack","pulse","log","tune"]:
		buy({"attack":0,"pulse":1,"log":2,"tune":4}[cmd])
	elif cmd.begins_with("pick_"):
		cursor=cmd.trim_prefix("pick_").to_int()
		if cursor<3:
			support_pick=cursor
			snd("tick")
		elif cursor==7: close_store(true)
		else: buy([0,1,2,4][cursor-3])
	elif cmd=="ok":
		if cursor<3 or cursor==7: close_store(true)
		else: buy([0,1,2,4][cursor-3])

const GROUPS=[[0,1,2,3,4,5,6,7],[0,1,2],[3,4,7],[5,6]]
func handle_bag(cmd: String) -> void:
	if cmd in ["back","pack"]: change(previous)
	elif cmd in ["support","sync"] or cmd.begins_with("tab_"):
		tab=cmd.trim_prefix("tab_").to_int() if cmd.begins_with("tab_") else posmod(tab+(1 if cmd=="sync" else -1),4)
		card=0
		snd("tick")
	elif cmd in ["left","right","up","down"]:
		var delta:int={"left":-1,"right":1,"up":-4,"down":4}[cmd]
		card=posmod(card+delta,GROUPS[tab].size())
		snd("tick")
	elif cmd.begins_with("card_"):
		card=cmd.trim_prefix("card_").to_int()
		snd("tick")
	elif cmd=="swap":
		v.slots.reverse()
		checkpoint_if_safe()
		snd("confirm")
	elif cmd in ["slot1","slot2"]: use(v.slots[0 if cmd=="slot1" else 1])
	else:
		var id:int=GROUPS[tab][card]
		if id>2: return
		if cmd=="ok": use(id)
		elif cmd in ["one","two"]:
			var here=0 if cmd=="one" else 1
			if v.slots[1-here]==id: v.slots.reverse()
			else: v.slots[here]=id
			snd("confirm")
			checkpoint_if_safe()

func count(id:int) -> int:
	if id<3: return v.stock[id]
	return [v.parts,int(v.tuned),District.memories(v.flags),int(flag("chip")),v.credits][id-3]
