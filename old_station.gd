extends Node2D

enum EnemyAttack { NONE, MELEE, RANGED }

const PlayerController := preload("res://player.gd")
const BeastController := preload("res://fault_beast.gd")
const Projectile := preload("res://battle_projectile.gd")

const PLAYER_HEALTH := 4
const PLAYER_ATTACK_OFFSET := Vector2(0, -22)
const MELEE_REACH := 64.0
const MELEE_HALF_WIDTH := 23.0
const MELEE_COOLDOWN := 0.3
const MELEE_FLASH_TIME := 0.14
const RANGED_REACH := 224.0
const RANGED_COOLDOWN := 0.58
const PLAYER_SHOT_SPEED := 370.0
const ENEMY_SHOT_SPEED := 245.0
const ENEMY_MELEE_START := 54.0
const ENEMY_RANGED_MIN := 116.0
const ENEMY_RANGED_START := 152.0
const ENEMY_RECOVERY := 0.68
const BEAST_SPEED := 69.0
const BEAST_WAKE_RADIUS := 176.0

@onready var player: PlayerController = $Player
@onready var player_hurtbox: Area2D = $Player/ProjectileHurtbox
@onready var entrance: Marker2D = $Entrance
@onready var beast: BeastController = $FaultBeast
@onready var beast_spawn: Marker2D = $BeastSpawn
@onready var fragment: Area2D = $Fragment
@onready var exit_zone: Area2D = $ExitZone
@onready var player_melee: Polygon2D = $PlayerMelee
@onready var enemy_melee: Polygon2D = $EnemyMelee
@onready var enemy_aim_line: Line2D = $EnemyAimLine
@onready var projectiles: Node2D = $Projectiles
@onready var health: Label = $Interface/Health
@onready var item: Label = $Interface/Item
@onready var hint: Label = $Interface/Hint
@onready var character_hint: Label = $Interface/CharacterHint
@onready var exit_marker: Label = $WorldLabels/ExitMarker
@onready var fragment_marker: Label = $WorldLabels/FragmentMarker

var player_health := PLAYER_HEALTH
var attack_cooldown := 0.0
var damage_cooldown := 0.0
var enemy_attack := EnemyAttack.NONE
var enemy_attack_direction := Vector2.DOWN
var enemy_windup := 0.0
var enemy_recovery := 0.0


func _ready() -> void:
	GameState.arrival_from = ""
	beast.visible = GameState.quest == GameState.Quest.ACCEPTED
	fragment.visible = GameState.quest == GameState.Quest.FRAGMENT_DROPPED
	fragment.position = GameState.fragment_position
	var strike := PackedVector2Array([
		Vector2(0, -MELEE_HALF_WIDTH), Vector2(MELEE_REACH, -MELEE_HALF_WIDTH),
		Vector2(MELEE_REACH, MELEE_HALF_WIDTH), Vector2(0, MELEE_HALF_WIDTH),
	])
	player_melee.polygon = strike
	enemy_melee.polygon = strike
	enemy_aim_line.points = PackedVector2Array([Vector2.ZERO, Vector2(RANGED_REACH, 0)])
	for zone: Area2D in [exit_zone, fragment]:
		zone.body_entered.connect(_refresh_interface.unbind(1))
		zone.body_exited.connect(_refresh_interface.unbind(1))
	beast.form_changed.connect(_refresh_interface)
	GameState.character_changed.connect(_show_character)
	_show_character(GameState.current_character_name())
	_refresh_interface()


func _show_character(character_name: String) -> void:
	character_hint.text = "H  切换 · %s" % character_name


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if fragment.visible and fragment.overlaps_body(player):
			GameState.quest = GameState.Quest.FRAGMENT_HELD
			fragment.hide()
			_refresh_interface()
		elif exit_zone.overlaps_body(player):
			GameState.travel(get_tree(), GameState.COMMISSION_ROOM)
	elif attack_cooldown <= 0.0:
		if event.is_action_pressed("attack"):
			_attack_melee()
		elif event.is_action_pressed("ranged_attack"):
			_attack_ranged()


func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	if player_melee.visible and attack_cooldown <= MELEE_COOLDOWN - MELEE_FLASH_TIME:
		player_melee.hide()
	player.modulate = Color("#f69e9f") if damage_cooldown > 0.74 else Color.WHITE
	if not beast.visible:
		return
	if beast.form == BeastController.Form.DISGUISED:
		if beast.position.distance_squared_to(player.position) <= BEAST_WAKE_RADIUS * BEAST_WAKE_RADIUS:
			beast.start_transform()
	elif beast.form == BeastController.Form.ACTIVE:
		_update_beast(delta)


func _update_beast(delta: float) -> void:
	if enemy_attack != EnemyAttack.NONE:
		enemy_windup -= delta
		if enemy_windup <= 0.0:
			_resolve_beast_attack()
		return
	if enemy_recovery > 0.0:
		enemy_recovery -= delta
		return

	var to_player: Vector2 = player.position - beast.position
	var distance := to_player.length()
	if distance <= ENEMY_MELEE_START:
		_begin_beast_attack(EnemyAttack.MELEE, to_player.normalized())
	elif distance >= ENEMY_RANGED_MIN and distance <= ENEMY_RANGED_START:
		_begin_beast_attack(EnemyAttack.RANGED, to_player.normalized())
	else:
		beast.velocity = to_player.normalized() * BEAST_SPEED
		beast.move_and_slide()
		beast.face(to_player, beast.get_real_velocity().length_squared() > 1.0)


func _begin_beast_attack(mode: EnemyAttack, direction: Vector2) -> void:
	enemy_attack = mode
	enemy_attack_direction = direction
	beast.face(direction)
	if mode == EnemyAttack.MELEE:
		enemy_windup = 0.3
		_position_effect(enemy_melee, beast.position, direction)
	else:
		enemy_windup = 0.48
		_position_effect(enemy_aim_line, beast.position, direction)


func _resolve_beast_attack() -> void:
	var mode := enemy_attack
	_hide_beast_warning()
	enemy_recovery = ENEMY_RECOVERY
	if mode == EnemyAttack.MELEE:
		if _in_melee_front(beast.position, enemy_attack_direction, player.position):
			_take_damage()
	else:
		_fire_shot(beast, enemy_attack_direction, ENEMY_SHOT_SPEED, player_hurtbox, Color("#f48b91"), _take_damage)


func _hide_beast_warning() -> void:
	enemy_attack = EnemyAttack.NONE
	enemy_melee.hide()
	enemy_aim_line.hide()


func _attack_melee() -> void:
	attack_cooldown = MELEE_COOLDOWN
	var direction := player.get_attack_direction()
	var origin := player.position + PLAYER_ATTACK_OFFSET
	_position_effect(player_melee, origin, direction)
	var tip := origin + direction * MELEE_REACH
	var side := direction.orthogonal().abs() * MELEE_HALF_WIDTH
	var strike_bounds := Rect2(origin.min(tip) - side, (tip - origin).abs() + 2 * side)
	if beast.visible and direction.dot(beast.position - player.position) > 0.0 and strike_bounds.intersects(beast.get_hurt_bounds()):
		_damage_beast()


func _attack_ranged() -> void:
	attack_cooldown = RANGED_COOLDOWN
	var direction := player.get_attack_direction()
	_fire_shot(player, direction, PLAYER_SHOT_SPEED, beast.hurtbox, Color("#ffdf8c"), _damage_beast, PLAYER_ATTACK_OFFSET)


func _fire_shot(attacker: Node2D, direction: Vector2, speed: float, target: Area2D, tint: Color, on_hit: Callable, offset := Vector2.ZERO) -> void:
	var shot := Projectile.new(direction, RANGED_REACH, speed, target, attacker.global_position, tint)
	shot.position = projectiles.to_local(attacker.global_position + offset)
	shot.hit.connect(on_hit)
	projectiles.add_child(shot)


func _position_effect(effect: Node2D, origin: Vector2, direction: Vector2) -> void:
	effect.position = origin
	effect.rotation = direction.angle()
	effect.show()


func _in_melee_front(origin: Vector2, direction: Vector2, target: Vector2) -> bool:
	var offset := target - origin
	var forward := direction.dot(offset)
	return forward > 0.0 and forward <= MELEE_REACH and absf(direction.cross(offset)) <= MELEE_HALF_WIDTH


func _damage_beast() -> void:
	if not beast.receive_hit():
		return
	if beast.health == 0:
		GameState.quest = GameState.Quest.FRAGMENT_DROPPED
		GameState.fragment_position = beast.position
		beast.hide()
		fragment.position = GameState.fragment_position
		fragment.show()
		_hide_beast_warning()
		_clear_projectiles()
	_refresh_interface()


func _take_damage() -> void:
	if damage_cooldown > 0.0:
		return
	damage_cooldown = 0.9
	player_health -= 1
	if player_health == 0:
		player.position = entrance.position
		player_health = PLAYER_HEALTH
		beast.position = beast_spawn.position
		beast.reset_form()
		attack_cooldown = 0.0
		player_melee.hide()
		enemy_recovery = 0.0
		_hide_beast_warning()
		_clear_projectiles()
	_refresh_interface()


func _clear_projectiles() -> void:
	for shot in projectiles.get_children():
		shot.set_physics_process(false)
		shot.hide()
		shot.queue_free()


func _refresh_interface() -> void:
	health.text = "生命  %d / %d" % [player_health, PLAYER_HEALTH]
	var at_exit := exit_zone.overlaps_body(player)
	var at_fragment := fragment.visible and fragment.overlaps_body(player)
	exit_marker.visible = at_exit and not at_fragment
	fragment_marker.visible = at_fragment
	match GameState.quest:
		GameState.Quest.FRAGMENT_HELD: item.text = "故障残片  ×1"
		GameState.Quest.COMPLETE: item.text = "任务完成凭证  ×1"
		_: item.text = ""

	if at_fragment:
		hint.text = "F   拾取故障残片"
	elif at_exit:
		hint.text = "F   返回委托室"
	else:
		match GameState.quest:
			GameState.Quest.ACCEPTED:
				match beast.form:
					BeastController.Form.DISGUISED: hint.text = "靠近或攻击可疑的售货机"
					BeastController.Form.TRANSFORMING: hint.text = "售货机正在变身 · 免伤"
					BeastController.Form.ACTIVE: hint.text = "面向故障兽后按 J 或 K 攻击"
			GameState.Quest.FRAGMENT_DROPPED: hint.text = "拾取故障兽掉落的残片"
			GameState.Quest.FRAGMENT_HELD: hint.text = "带残片返回委托室"
			GameState.Quest.COMPLETE: hint.text = "旧地铁站委托已完成"
			_: hint.text = "返回委托室接取委托"
