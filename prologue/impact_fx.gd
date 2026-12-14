extends Node3D

var kind: String
var dir: int
var game

func _ready() -> void:
	var life := .19
	var tint := Color("#ffb657")
	var count := 8
	var reach := .85
	match kind:
		"ema","haruka","luna":
			var image := Sprite3D.new()
			image.texture = game.art[kind]
			image.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			image.pixel_size = .016
			image.position.y = image.texture.get_height()*.008
			image.flip_h = dir<0
			add_child(image)
			var visit := create_tween()
			visit.tween_interval(.36)
			visit.tween_property(image,"modulate:a",0.0,.16)
			visit.tween_callback(queue_free)
			return
		"break","cannon","beam":
			count=16
			reach=1.55
			tint=Color("#ff7271") if kind!="beam" else Color("#b2a6ff")
			life=.27
		"shield","overload","grip": tint=Color("#79ffed")
		"slash0","slash1","slash2": tint=Color("#fff4d3")
		"dust","dash":
			tint=Color("#b5a093")
			count=5
			reach=.52
		"muzzle","pulse": count=5
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=tint
	var shard := QuadMesh.new()
	shard.material=mat
	shard.size=Vector2(.28,.043)
	var tween := create_tween().set_parallel()
	for i in count:
		var a := i*TAU/count+.19
		var ray := Vector3(cos(a),sin(a),0)
		if kind.begins_with("slash"):
			a = (-1.17+2.34*i/(count-1)) * (-1 if kind=="slash1" else 1)
			ray=Vector3(cos(a)*dir,sin(a),0)
		var spark := MeshInstance3D.new()
		spark.mesh=shard
		spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.position=ray*(.6 if kind.begins_with("slash") else .06)
		spark.rotation.z=atan2(ray.y,ray.x)+(PI*.5 if kind.begins_with("slash") else 0.0)
		add_child(spark)
		tween.tween_property(spark,"position",ray*reach*(.78+.11*(i%4)),life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark,"scale",Vector3(.16,.08,1),life)
	tween.chain().tween_callback(queue_free)
