extends Node3D

const FLOOR_HEIGHT := 4.2
const LOBBY_EAST := 15.0
const DOOR_X := 20.5
@onready var cabin: Node3D = $Lift/Cabin
@onready var door_animation: AnimationPlayer = $Lift/Cabin/CarModel/AnimationPlayer
@onready var sill: Node3D = $Lift/Lower
var riding := false
var ride_clock := 0.0
var ride_from := 0.0
var rider_offset := Vector3.ZERO
var partitions: Array[Node3D] = []
var ceilings: Array[Node3D] = []

func _ready() -> void:
	door_animation.play("Door_Open")
	door_animation.pause()
	door_animation.seek(0, true)
	for panel: Node3D in find_children("*", "Node3D", true, false):
		if panel.is_in_group("bureau_partition"):
			partitions.append(panel)
		elif panel.is_in_group("bureau_ceiling"):
			ceilings.append(panel)

func room_at(p: Vector3) -> String:
	if p.y > 3.7: return "upper" if p.x >= LOBBY_EAST else "landing"
	if p.x < LOBBY_EAST: return "hall"
	if p.z < 6.5: return "dispatch"
	if p.z > 9.5: return "supply"
	return "corridor"

func contains(p: Vector3) -> bool:
	var at_car := absf(p.x - to_local(sill.global_position).x) < 1.76 and p.z >= -3.5 and p.z <= 0
	var on_floor := p.x >= 0 and p.x <= 26 and p.z >= 0 and p.z < (12.1 if p.y > 3.7 else 16.0)
	# The lower landing and car share a north wall. Keep the sill and shaft in the interior collision space.
	return p.y >= -.5 and p.y <= 5.5 and (on_floor or at_car)

func lift_hint(p: Vector3) -> String:
	var seat := cabin.to_local(to_global(p))
	if absf(seat.y) < .18 and absf(seat.x) < .96 and absf(seat.z) < .96:
		return "F　前往上层简报室" if cabin.position.y < 1 else "F　返回首层大厅"
	return ""

func start_ride(hero: Node3D) -> void:
	if riding or lift_hint(to_local(hero.global_position)).is_empty(): return
	riding = true
	ride_clock = 0
	ride_from = cabin.position.y
	rider_offset = hero.global_position - cabin.global_position

func set_doors(portal: Node3D, width: float, opening: bool, dt: float) -> void:
	var to_x := width * (.77 if opening else .25)
	var right: Node3D = portal.get_node("Right")
	right.position.x = move_toward(right.position.x, to_x, dt * 3.8)
	portal.get_node("Left").position.x = -right.position.x

func tick(dt: float, hero: CharacterBody3D, inside: bool) -> void:
	var p := to_local(hero.global_position)
	var from_sill := sill.to_local(hero.global_position)
	if riding:
		ride_clock = minf(ride_clock + dt, 3.0)
		var t := smoothstep(.36, 2.55, ride_clock)
		cabin.position.y = lerpf(ride_from, FLOOR_HEIGHT - ride_from, t)
		hero.global_position = cabin.global_position + rider_offset
		hero.velocity = Vector3.ZERO
		if ride_clock >= 3.0: riding = false
	# On returning to the bureau from a new duty, the empty cabin answers the landing.
	elif inside and absf(from_sill.x) < 1.5 and from_sill.z < 0.0 and from_sill.z > -1.9 and absf(p.y-cabin.position.y)>.02:
		cabin.position.y = move_toward(cabin.position.y, FLOOR_HEIGHT if p.y > 3.7 else 0.0, dt*1.8)
	var at_landing := inside and absf(from_sill.x) < 1.6 and from_sill.z > -2.0 and from_sill.z < 3.4
	var allow_open := at_landing and (not riding or ride_clock >= 2.55)
	var lower := allow_open and absf(cabin.position.y) < .02 and p.y < 1
	var upper := allow_open and absf(cabin.position.y-FLOOR_HEIGHT) < .02 and p.y > 3.7
	set_doors($Lift/Lower, 1.8, lower, dt)
	set_doors($Lift/Upper, 1.8, upper, dt)
	set_doors($Lift/Cabin/CarDoor, 1.8, lower or upper, dt)
	var aperture := inverse_lerp(.45, 1.8 * .77, $Lift/Cabin/CarDoor/Right.position.x)
	door_animation.seek(aperture * door_animation.current_animation_length, true)
	# The parked car supplies the detailed telescopic doors; the landing shutters close the empty shaft.
	set_landing_meshes($Lift/Lower, cabin.position.y > .02)
	set_landing_meshes($Lift/Upper, cabin.position.y < FLOOR_HEIGHT - .02)
	for door: Node3D in [$F1_Corridor/SupplyDoor, $F1_Corridor/DispatchDoor, $F2_Landing/BriefingDoor]:
		var offset := door.to_local(hero.global_position)
		set_doors(door, 2, inside and absf(offset.x)<1.45 and absf(offset.z)<1.5 and absf(offset.y)<1, dt)

func set_landing_meshes(landing: Node3D, shown: bool) -> void:
	landing.get_node("Left").visible = shown
	landing.get_node("Right").visible = shown

func present(feet: Vector3, camera: Vector3, inside: bool) -> void:
	var p := to_local(feet)
	var room := room_at(p)
	var on_upper := room in ["landing","upper"] or (riding and cabin.position.y > 2.1)
	var at_front := p.y < 1 and absf(p.x-4.5) < 5.0 and p.z >= 16.0 and p.z < 28.0
	$F1_Lobby.visible = at_front or (inside and not on_upper and room in ["hall","corridor"])
	$Lift.visible = (inside and (riding or room in ["hall","landing","corridor"])) or at_front
	$F2_Landing.visible = inside and on_upper
	$F2_Briefing.visible = inside and on_upper and p.x > LOBBY_EAST - 1.7
	$F1_Spine.visible = (inside and not on_upper) or at_front
	$F1_Corridor.visible = inside and not on_upper and (room != "hall" or p.x > LOBBY_EAST - 3.0)
	$F1_Supply.visible = inside and room == "supply"
	$F1_Dispatch.visible = inside and (room == "dispatch" or (room == "corridor" and absf(p.x-DOOR_X)<1.5 and p.z<8.1))
	for cover in ceilings:
		var soffit := cover.get_node_or_null("Soffit") as MeshInstance3D
		cover.visible = not inside or (soffit != null and camera.y < soffit.global_position.y - .1)
	$F1_Corridor/SupplyDoor.visible = room != "dispatch" and (room != "corridor" or absf(p.x-DOOR_X)>3.6)
	$F1_Corridor/DispatchDoor.visible = room != "dispatch" or p.z > 4.65
	var eye := feet + Vector3.UP * .85
	for wall in partitions:
		if not (wall.get_parent() as Node3D).is_visible_in_tree(): continue
		var panel := wall.get_node_or_null("Panel") as MeshInstance3D
		if panel == null: continue
		var box := AABB(-panel.scale*.5, panel.scale).grow(.26)
		if absf(wall.basis.x.x) > .9:
			box.position.x -= 3.8
			box.size.x += 7.6
		var front_cut := inside and box.intersects_segment(wall.to_local(eye)-panel.position, wall.to_local(camera)-panel.position) != null
		if wall.name in ["EntryLeft", "EntryRight"] and wall.to_local(camera).z > 0.0:
			front_cut = true
		wall.visible = not front_cut
