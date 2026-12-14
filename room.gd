extends Node2D

const QUEST_TITLE := "旧地铁站回收委托"
const QUEST_TEXT := "从北侧站口进入旧地铁站。击败售货机故障兽，\n拾取掉落的故障残片，带回本终端。"
const CommissionDialogue := preload("res://commission_dialogue.gd")

@onready var player := $Player
@onready var station_zone: Area2D = $StationZone
@onready var coin_zone: Area2D = $CoinZone
@onready var coin_visual: Node3D = $SceneView/Stage/Set/Furniture/Table/Coin
@onready var metro_zone: Area2D = $MetroZone
@onready var metro_spawn: Marker2D = $MetroSpawn
@onready var exploration: Control = $Interface/Exploration
@onready var hint: Label = $Interface/Exploration/Hint
@onready var station_marker: Label = $WorldLabels/StationMarker
@onready var coin_marker: Label = $WorldLabels/CoinMarker
@onready var metro_marker: Label = $WorldLabels/MetroMarker
@onready var coin_count: Label = $Interface/Exploration/CoinCount
@onready var quest_status: Label = $Interface/Exploration/QuestStatus
@onready var character_hint: Label = $Interface/Exploration/CharacterHint
@onready var quest: Control = $Interface/Quest
@onready var quest_sender: Label = $Interface/Quest/Panel/Sender
@onready var quest_title: Label = $Interface/Quest/Panel/Title
@onready var quest_body: Label = $Interface/Quest/Panel/Body
@onready var commission_dialogue: CommissionDialogue = $Interface/CommissionDialogue


func _ready() -> void:
	if GameState.arrival_from == GameState.OLD_STATION:
		player.position = metro_spawn.position
		GameState.arrival_from = ""

	for zone: Area2D in [station_zone, coin_zone, metro_zone]:
		zone.body_entered.connect(_refresh_interface.unbind(1))
		zone.body_exited.connect(_refresh_interface.unbind(1))
	commission_dialogue.decided.connect(_on_commission_decided)
	commission_dialogue.finished.connect(_on_commission_finished)
	GameState.character_changed.connect(_show_character)
	_show_character(GameState.current_character_name())
	_refresh_interface()


func _show_character(character_name: String) -> void:
	character_hint.text = "H  切换 · %s" % character_name


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return

	if quest.visible:
		quest.hide()
		player.can_move = true
	elif coin_zone.overlaps_body(player) and GameState.coin == GameState.Coin.ON_TABLE:
		GameState.coin = GameState.Coin.CARRIED
	elif metro_zone.overlaps_body(player):
		if GameState.quest == GameState.Quest.NOT_ACCEPTED:
			_show_terminal("旧地铁站入口", "站口尚未授权", "请在右侧终端接受回收委托，终端会放行。")
		else:
			GameState.travel(get_tree(), GameState.OLD_STATION)
			return
	elif station_zone.overlaps_body(player):
		_interact_with_station()
	_refresh_interface()


func _interact_with_station() -> void:
	match GameState.quest:
		GameState.Quest.NOT_ACCEPTED:
			if GameState.coin == GameState.Coin.ON_TABLE:
				_show_terminal("委托终端", "需要 1 枚金币", "请先到房间中央的全息桌领取金币。")
				return
			_set_commission_view(true)
			commission_dialogue.start()
		GameState.Quest.ACCEPTED, GameState.Quest.FRAGMENT_DROPPED:
			_show_terminal("委托进行中", QUEST_TITLE, QUEST_TEXT)
		GameState.Quest.FRAGMENT_HELD, GameState.Quest.COMPLETE:
			GameState.quest = GameState.Quest.COMPLETE
			_show_terminal("下层回收处 · 委托已完成", "任务完成凭证", "故障残片已验收。\n\n旧地铁站回收委托的完成凭证已发放至随身物品。")


func _on_commission_decided(accepted: bool) -> void:
	if accepted:
		GameState.coin = GameState.Coin.IN_TERMINAL
		GameState.quest = GameState.Quest.ACCEPTED
	_refresh_interface()


func _on_commission_finished() -> void:
	if GameState.quest == GameState.Quest.ACCEPTED:
		GameState.travel(get_tree(), GameState.OLD_STATION)
		return
	_set_commission_view(false)
	_refresh_interface()


func _set_commission_view(open: bool) -> void:
	player.can_move = not open
	player.get_node("Sprite").visible = not open
	exploration.visible = not open


func _show_terminal(sender: String, title: String, body: String) -> void:
	quest_sender.text = sender
	quest_title.text = title
	quest_body.text = body
	quest.show()
	player.can_move = false


func _refresh_interface() -> void:
	var coin_on_table := GameState.coin == GameState.Coin.ON_TABLE
	var coin_carried := GameState.coin == GameState.Coin.CARRIED
	var at_station := station_zone.overlaps_body(player)
	var at_coin := coin_zone.overlaps_body(player) and coin_on_table
	var at_metro := metro_zone.overlaps_body(player)
	var overlay_open := quest.visible or commission_dialogue.visible

	coin_count.text = "金币  %d" % int(coin_carried)
	coin_visual.visible = coin_on_table
	coin_marker.visible = at_coin and not overlay_open
	metro_marker.visible = at_metro and not overlay_open
	station_marker.visible = at_station and not overlay_open
	match GameState.quest:
		GameState.Quest.NOT_ACCEPTED: quest_status.text = ""
		GameState.Quest.ACCEPTED, GameState.Quest.FRAGMENT_DROPPED: quest_status.text = "回收委托进行中"
		GameState.Quest.FRAGMENT_HELD: quest_status.text = "故障残片  ×1"
		GameState.Quest.COMPLETE: quest_status.text = "任务完成凭证  ×1"

	if at_coin:
		hint.text = "F   领取金币"
	elif at_metro:
		hint.text = "F   查看站口" if GameState.quest == GameState.Quest.NOT_ACCEPTED else "F   前往旧地铁站"
	elif at_station:
		match GameState.quest:
			GameState.Quest.NOT_ACCEPTED: hint.text = "F   查看回收委托" if coin_carried else "F   使用终端"
			GameState.Quest.ACCEPTED, GameState.Quest.FRAGMENT_DROPPED: hint.text = "F   查看委托"
			GameState.Quest.FRAGMENT_HELD: hint.text = "F   提交故障残片"
			GameState.Quest.COMPLETE: hint.text = "F   查看完成凭证"
	else:
		match GameState.quest:
			GameState.Quest.ACCEPTED, GameState.Quest.FRAGMENT_DROPPED: hint.text = "从北侧站口前往旧地铁站"
			GameState.Quest.FRAGMENT_HELD: hint.text = "前往右上方终端提交故障残片"
			_: hint.text = "先到全息桌领取金币" if coin_on_table else "前往右上方的委托终端"
