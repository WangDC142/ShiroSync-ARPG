extends Node

signal character_changed(character_name: String)

enum Coin { ON_TABLE, CARRIED, IN_TERMINAL }
enum Quest { NOT_ACCEPTED, ACCEPTED, FRAGMENT_DROPPED, FRAGMENT_HELD, COMPLETE }

const CHARACTER_NAMES := ["律", "悠", "绘茉", "露娜"]
const COMMISSION_ROOM := "res://room.tscn"
const OLD_STATION := "res://old_station.tscn"

var coin := Coin.ON_TABLE
var quest := Quest.NOT_ACCEPTED
var fragment_position := Vector2.ZERO
var arrival_from := ""
var character_index := 0


func current_character_name() -> String:
	return CHARACTER_NAMES[character_index]


func cycle_character() -> void:
	character_index = (character_index + 1) % CHARACTER_NAMES.size()
	character_changed.emit(current_character_name())


func travel(tree: SceneTree, destination: String) -> void:
	arrival_from = tree.current_scene.scene_file_path
	tree.change_scene_to_file(destination)
