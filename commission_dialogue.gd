extends Control

signal decided(accepted: bool)
signal finished

const SPEAKERS := {
	"律": [preload("res://assets/portraits/ritsu.png"), preload("res://assets/portraits/ritsu_thinking.png"), Color("#8dd9e8")],
	"悠": [preload("res://assets/portraits/haruka.png"), preload("res://assets/portraits/haruka_eager.png"), Color("#a9d1ff")],
	"绘茉": [preload("res://assets/portraits/ema.png"), preload("res://assets/portraits/ema_tea.png"), Color("#eed0a0")],
	"露娜": [preload("res://assets/portraits/astra.png"), preload("res://assets/portraits/astra_sleepy.png"), Color("#c9b5f4")],
}

const DISCUSSION := [
	["律", "下层回收处发来一单。旧地铁站有台出了故障的售货机，他们要我们带回残片。"],
	["悠", "我上次在那儿买过饮料。它吞了我的钱，这次总该轮到它赔我了吧？", true],
	["绘茉", "先喝口茶。委托只写了回收目标，到站后留意四周，残片带回来再查。", true],
	["露娜", "我可以去。说好啊，要是它会长腿，跑的时候记得叫我。"],
	["律", "终端要投一枚金币才放行。大家准备好了的话，这单接不接？", true],
]

const ACCEPTED := [
	["律", "接了。悠，你和我先看站台。绘茉和露娜留意从哪儿撤回来。"],
	["悠", "走吧，那台售货机还欠我一罐饮料。"],
	["绘茉", "终端已经放行了。残片记得带回来。"],
]

const DECLINED := [
	["律", "那就先缓一缓。委托留在终端，准备好再回来。"],
	["露娜", "那我再眯一会儿。决定出发的时候叫我。", true],
]

@onready var portraits: Dictionary[String, TextureRect] = {
	"律": $Portraits/Ritsu,
	"悠": $Portraits/Haruka,
	"绘茉": $Portraits/Ema,
	"露娜": $Portraits/Astra,
}
@onready var speaker_name: Label = $TalkPanel/Speaker
@onready var body: Label = $TalkPanel/Body
@onready var prompt: Label = $TalkPanel/Prompt
@onready var choices: PanelContainer = $Choices
@onready var accept_button: Button = $Choices/Buttons/Accept
@onready var decline_button: Button = $Choices/Buttons/Decline

var lines: Array = []
var line_index := 0
var awaiting_decision := false


func _ready() -> void:
	accept_button.pressed.connect(_choose.bind(true))
	decline_button.pressed.connect(_choose.bind(false))


func start() -> void:
	awaiting_decision = true
	lines = DISCUSSION
	line_index = 0
	for name in portraits:
		portraits[name].texture = SPEAKERS[name][0]
	show()
	_show_line()


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if choices.visible:
			_choose(not decline_button.has_focus())
		elif line_index + 1 < lines.size():
			line_index += 1
			_show_line()
		else:
			hide()
			finished.emit()
	elif choices.visible and event.is_action_pressed("move_up"):
		get_viewport().set_input_as_handled()
		accept_button.grab_focus()
	elif choices.visible and event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		decline_button.grab_focus()
	elif event.is_action_pressed("switch_character"):
		get_viewport().set_input_as_handled()


func _choose(accepted: bool) -> void:
	if not choices.visible:
		return
	choices.hide()
	awaiting_decision = false
	lines = ACCEPTED if accepted else DECLINED
	line_index = 0
	decided.emit(accepted)
	_show_line()


func _show_line() -> void:
	var line: Array = lines[line_index]
	var speaking: String = line[0]
	var speaker: Array = SPEAKERS[speaking]
	var pose := int(line[2]) if line.size() > 2 else 0
	portraits[speaking].texture = speaker[pose]
	for name in portraits:
		var active: bool = name == speaking
		var portrait: TextureRect = portraits[name]
		portrait.modulate = Color.WHITE if active else Color(0.83, 0.85, 0.90)
		portrait.z_index = 1 if active else 0
	speaker_name.text = speaking
	speaker_name.modulate = speaker[2]
	body.text = line[1]

	var last_line := line_index + 1 == lines.size()
	choices.visible = awaiting_decision and last_line
	if choices.visible:
		prompt.text = "W / S 选择    F 确认"
		accept_button.grab_focus()
	elif last_line:
		prompt.text = "F 前往旧地铁站" if lines == ACCEPTED else "F 返回"
	else:
		prompt.text = "F 继续"
