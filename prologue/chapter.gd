extends Node

const World = preload("res://prologue/city_world.tscn")
var city
var icons := {}
const Display = preload("res://prologue/display.gd")
const KEYS = {"left":KEY_A,"right":KEY_D,"up":KEY_W,"down":KEY_S,"jump":KEY_SPACE,"dash":KEY_SHIFT,"blade":KEY_J,"shot":KEY_K,"support":KEY_Q,"heal":KEY_R}
const FACE = {"律":"r","悠":"h","绘茉":"e","露娜":"l","军需官":"officer","雷欧":"leo"}
var chapter := "station"
var mode := "title"
var stage
var hud
var script_lines: Dictionary
var sequence := ""
var line := 0
var reveal := 0.0
var supplied := false
var kit := preload("res://prologue/duty_kit.gd").new()
var hp := 100
var feedback := ""
var feedback_time := 0.0
var objective := ""
var hint := ""
var fade := 0.0
var fade_out := false
var briefing_complete := false
var pending := ""
var clock := 0.0
const SFX_BUS := &"Field SFX"
var sounds: Dictionary = {}
var cue_frame := {}
var art: Dictionary = {}
var retry_at := 0
var retry_hp := 100
var checkpoint_kit := {}


func _ready() -> void:
	AudioServer.add_bus()
	var bus:=AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,SFX_BUS)
	var limiter:=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-2.5
	AudioServer.add_bus_effect(bus,limiter)
	for key in KEYS:
		var action: StringName = "pro_" + key
		InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[key]
		InputMap.action_add_event(action,event)
	script_lines = JSON.parse_string(FileAccess.get_file_as_string("res://prologue/dialogue.json"))
	for file in ResourceLoader.list_directory("res://prologue/art"):
		if file.ends_with(".png") or file.ends_with(".jpg"):
			art[file.get_basename()] = load("res://prologue/art/" + file)
		elif file.ends_with(".wav"):
			sounds[file.get_basename()] = load("res://prologue/art/" + file)
	for id in ["med","ward","cell","parts","intel","chip","credits","module"]:
		icons[id]=load("res://prologue/items/"+id+".png")
	city=World.instantiate()
	city.game=self
	add_child(city)
	stage=city
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Display.new()
	hud.game = self
	layer.add_child(hud)

func sound(id: String) -> void:
	var player := AudioStreamPlayer.new()
	player.bus=SFX_BUS
	player.stream = sounds[id]
	player.volume_db = {"step":-22,"climb":-17,"ui":-18,"blade":-12,"blade2":-11,"blade3":-10,"strike":-5,"strike_heavy":-3,"break":-4,"cannon":-4}.get(id,-8)
	if id in ["step","strike","hit","pistol"]: player.pitch_scale = randf_range(.94,1.06)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func held(key: String) -> bool:
	return Input.is_action_pressed("pro_"+key)

func axis(negative: String,positive: String) -> float:
	return Input.get_axis("pro_"+negative,"pro_"+positive)

func _process(dt: float) -> void:
	clock += dt
	feedback_time = maxf(0, feedback_time-dt)
	if mode == "play": kit.cooldown = maxf(0,kit.cooldown-dt)
	if mode == "dialogue":
		reveal += dt * 48.0
	if mode == "transfer":
		if fade_out:
			fade = minf(1,fade + dt*2.7)
			if fade >= 1:
				fade_out = false
				_load_chapter(pending)
		else:
			fade = maxf(0,fade - dt*2.4)
			if fade <= 0:
				mode = "play"
				match chapter:
					"market":
						if retry_at == 0: speak("market")
					"boss": speak("crisis")
					"aftermath": speak("ending")
	hud.queue_redraw()

func travel(to: String) -> void:
	pending = to
	mode = "transfer"
	fade_out = true
	fade = 0

func _load_chapter(to: String) -> void:
	if to=="station": city.return_station()
	elif to in ["market","boss"]: city.begin_battle(to)

func speak(id: String) -> void:
	sequence = id
	line = 0
	reveal = 0
	mode = "dialogue"
	hint = ""
	sound("ui")

func current_line() -> Array:
	return script_lines[sequence][line]

func wears_armor() -> bool:
	return supplied or chapter in ["market", "boss", "aftermath"]

func face_key() -> String:
	var speaker: String = current_line()[0]
	if speaker == "隔离公告": return ""
	if speaker == "律": return "face_r2" if wears_armor() else "face_r"
	var face: String = FACE[speaker]
	if (sequence in ["crisis","phase","ending","evidence"] and face in ["e","h","l"]):
		face += "2"
	return "face_"+face

func advance() -> void:
	var sentence: String = current_line()[1]
	if reveal < sentence.length():
		reveal = sentence.length()
		return
	line += 1
	reveal = 0
	if line < script_lines[sequence].size():
		sound("ui")
		return
	mode = "play"
	match sequence:
		"brief":
			briefing_complete = true
			objective = "沿大厅右侧直廊，到南侧 03 军需室确认支援"
		"supply": open_requisition()
		"notice":
			kit.intel = true
			notify("已记入背包：封签 07　·　红光反制后失衡延长")
		"after": city.aftermath()
		"evidence":
			kit.settle()
			mode = "complete"

func record_checkpoint(index: int) -> void:
	retry_at = index
	retry_hp = maxi(65,hp)
	checkpoint_kit = kit.snapshot()

func open_requisition() -> void:
	if not supplied:
		supplied = true
		city.hero.pose(city.hero.last_pose)
		var needles := kit.add_stock("med", 2)
		var wards := kit.add_stock("ward", 1)
		notify("本次配给入包　急救针 +%d　屏障 +%d" % [needles, wards])
		sound("supply")
	mode = "requisition"

func buy(id: String) -> void:
	var previous:int=kit.stock[id]
	notify(kit.purchase(id))
	sound("supply" if kit.stock[id]>previous else "ui")

func notify(text: String) -> void:
	feedback = text
	feedback_time = 2.7

func use_item(id: String) -> void:
	if kit.stock[id] == 0:
		notify("%s已用尽" % kit.ITEMS[id].name)
		return
	match id:
		"med":
			if hp >= 100:
				notify("生命已满")
				return
			hp = mini(100,hp+kit.HEAL)
			notify("急救针已使用　·　生命 %d / 100" % hp)
		"cell":
			if kit.cooldown <= 0:
				notify("支援已就绪")
				return
			kit.cooldown = maxf(0, kit.cooldown - kit.CELL_SECONDS)
			notify("支援电池已使用")
		"ward":
			if kit.ward_active:
				notify("应急屏障已就绪")
				return
			kit.ward_active = true
			notify("应急屏障就绪　·　抵消下一次伤害")
	kit.stock[id] -= 1
	sound("supply")
	if chapter in ["market", "boss"]: stage.heal_effect()

func hurt(amount: int) -> void:
	if kit.ward_active:
		kit.ward_active = false
		notify("屏障已吸收伤害")
		return
	hp = maxi(0,hp-amount)
	if hp == 0:
		mode = "dead"
		sound("break")

func _input(event: InputEvent) -> void:
	var primary: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var key := 0
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode
	elif not primary:
		return
	if primary and mode in ["inventory","requisition","complete"]:
		key = hud.panel_key(event.position)
	match mode:
		"title":
			if (primary and hud.start_button_contains(event.position)) or key in [KEY_ENTER,KEY_SPACE,KEY_F]:
				mode="play"
				sound("ui")
		"dialogue":
			if primary or key in [KEY_ENTER,KEY_SPACE,KEY_F]: advance()
		"dead":
			if key in [KEY_R,KEY_ENTER] or primary:
				hp = retry_hp
				kit.restore(checkpoint_kit)
				feedback_time = 0
				travel(chapter)
		"complete":
			if key==KEY_ENTER:
				kit.next_sortie()
				supplied = false
				retry_at = 0
				hp = 100
				feedback_time = 0
				travel("station")
		"requisition":
			match key:
				KEY_1, KEY_2, KEY_3:
					kit.select_assist(["ema","haruka","luna"][key-KEY_1])
					sound("ui")
				KEY_J: buy("med")
				KEY_K: buy("ward")
				KEY_L: buy("cell")
				KEY_U: notify(kit.tune_module())
				KEY_ENTER, KEY_F:
					if kit.assist.is_empty(): notify("先按 1、2 或 3 选择一名支援队友")
					else:
						mode = "play"
						objective = "从分部正门出街，向东前往黑市"
				KEY_ESCAPE: mode = "play"
		"inventory":
			if key in [KEY_ESCAPE,KEY_TAB,KEY_I]: mode="play"
			else: hud.bag_input(key)

		"map","pause":
			if key in [KEY_ESCAPE,KEY_M,KEY_TAB] or (mode=="pause" and key==KEY_ENTER):
				mode = "play"
		"play":
			if key==KEY_ESCAPE: mode = "pause"
			elif key==KEY_M and chapter=="street": mode = "map"
			elif key in [KEY_I,KEY_TAB]:
				mode = "inventory"
				sound("ui")
			elif key==KEY_R: use_item(kit.quick[0])
			elif key==KEY_T: use_item(kit.quick[1])
			elif key==KEY_F: stage.interact()
			elif chapter in ["market","boss"]: stage.command(key)
