extends Node2D

const TECH = preload("res://prologue/type/Rajdhani-SemiBold.ttf")
const CN = preload("res://prologue/type/cjk.ttf")
const CYAN = Color("#70ffeb")
const GOLD = Color("#ffcf80")
const RED = Color("#ff6e68")
const INK = Color("#111d28")
var arena
var camera_left := 0.0

func _draw() -> void:
	camera_left = arena.camera.position.x-get_viewport_rect().size.x*.5
	var lab: bool = arena.game.chapter=="boss"
	if lab:
		draw_texture_rect(arena.game.art.lab,Rect2(camera_left*.32,-15,1110,552),false,Color("#dfdbe6"))
	else:
		for i in range(-1,5):
			var x := camera_left*.38+i*928
			if x<camera_left-960 or x>camera_left+1050: continue
			draw_texture_rect(arena.game.art.market,Rect2(x,-35,930,515),false,Color("#dbd8df"))
		for x in [65,905,1620,2620]:
			draw_line(Vector2(x,0),Vector2(x+2,112),Color("#172b33"),6)
			draw_line(Vector2(x+168,0),Vector2(x+168,112),Color("#172b33"),5)
		board(68,112,"K-07","黑市外围",CYAN)
		board(903,112,"L / 02","检修井道",GOLD)
		board(1618,112,"E-04","电缆回收",RED)
		board(2618,112,"B / 07","限制区域",CYAN)
	for r in arena.floors:
		if r.end.x<camera_left or r.position.x>camera_left+1100: continue
		draw_rect(r,Color("#17232d"))
		draw_rect(Rect2(r.position,Vector2(r.size.x,5)),Color("#a3a29b"))
		draw_rect(Rect2(r.position+Vector2(0,5),Vector2(r.size.x,4)),Color("#475d66"))
		draw_rect(Rect2(r.position+Vector2(0,12),Vector2(r.size.x,4)),Color("#0c151f"))
		for xx in range(int(r.position.x)+4,int(r.end.x)-8,36):
			draw_line(Vector2(xx,r.position.y+3),Vector2(xx+10,r.position.y+3),Color("#d4b173"),2)
			draw_line(Vector2(xx,r.position.y+21),Vector2(xx+9,r.position.y+13),Color("#384951"),3)
		if r.size.y>100 and r.size.x>70:
			for xx in range(int(r.position.x),int(r.end.x)-53,83):
				draw_rect(Rect2(xx+5,r.position.y+28,68,58),Color("#25313a"))
				draw_rect(Rect2(xx+9,r.position.y+32,59,2),Color("#47565c"))
				for j in range(5): draw_line(Vector2(xx+15+j*9,r.position.y+57),Vector2(xx+20+j*9,r.position.y+45),Color("#101b25"),3)
	if not lab:
		var lx: float = arena.LADDER_X
		for x in [lx-15,lx+15]:
			draw_line(Vector2(x,arena.DECK_Y-21),Vector2(x,arena.FLOOR),Color("#393a36"),7)
			draw_line(Vector2(x-1,arena.DECK_Y-21),Vector2(x-1,arena.FLOOR),GOLD,2)
		for y in range(294,436,14):
			draw_rect(Rect2(lx-16,y,33,4),Color("#bd9270"))
		draw_rect(Rect2(1231,485,159,55),Color("#0b1220"))
		for i in range(15):
			var xx := 1236+i*10
			draw_line(Vector2(xx,510+sin(i+arena.elapsed*2)*2),Vector2(xx+6,510),Color("#417f7b"),1)
		for gate in [[846,0],[2072,1],[2820,2]]:
			var x: int = gate[0]
			if gate[1]!=2 and gate[1]<arena.wave_id: continue
			draw_rect(Rect2(x-7,215,14,220),INK)
			draw_rect(Rect2(x-5,218,4,208),Color("#be765f"))
			for y in range(249,429,19):
				draw_line(Vector2(x-6,y),Vector2(x+7,y-8),GOLD,3)
			if gate[1]==arena.wave_id and not arena.exit_open:
				for y in range(246,430,14):
					draw_line(Vector2(x-21,y),Vector2(x+18,y),Color("#e36b654e"),2)
			if gate[1]==2:
				draw_rect(Rect2(x-53,194,107,28),INK)
				draw_string(TECH,Vector2(x-41,214),"LAB  /  07",HORIZONTAL_ALIGNMENT_LEFT,-1,19,CYAN if arena.exit_open else RED)

func board(x: int,y: int,serial: String,title: String,c: Color) -> void:
	draw_rect(Rect2(x,y,173,60),Color("#101d27f3"))
	draw_rect(Rect2(x,y,4,60),c)
	draw_rect(Rect2(x+6,y+3,164,1),Color("#799090"))
	draw_string(TECH,Vector2(x+13,y+21),serial,HORIZONTAL_ALIGNMENT_LEFT,-1,18,c)
	draw_string(CN,Vector2(x+12,y+48),title,HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color("#edead6"))

func draw_fx(canvas: Node2D) -> void:
	for b in arena.bolts:
		if b.wave:
			var pts := PackedVector2Array([b.pos+Vector2(-18,4),b.pos+Vector2(-7,-28),b.pos+Vector2(3,-8),b.pos+Vector2(12,-18),b.pos+Vector2(18,4)])
			canvas.draw_colored_polygon(pts,CYAN)
		else:
			canvas.draw_line(b.pos-Vector2(b.dir*29,0),b.pos,GOLD,3)
			canvas.draw_line(b.pos-Vector2(b.dir*14,0),b.pos,Color.WHITE,1)
	for f in arena.effects:
		var pos: Vector2 = f.pos
		var p: float = 1.0-f.life/f.max
		var dir: int = f.dir
		var color := CYAN
		color.a = 1-p
		match f.kind:
			"slash0","slash1","slash2":
				var points := PackedVector2Array()
				var reverse := -1 if f.kind=="slash1" else 1
				for j in range(12):
					var a := lerpf(-1.25,1.06,j/11.0)*reverse
					points.append(pos+Vector2(dir*cos(a)*(64+p*21),sin(a)*58))
				for j in range(11,-1,-1):
					var a := lerpf(-1.25,1.06,j/11.0)*reverse
					var inset := sin(j/11.0*PI)*(11-p*8)
					points.append(pos+Vector2(dir*cos(a)*(64+p*21-inset),sin(a)*(58-inset)))
				canvas.draw_colored_polygon(points,color)
				canvas.draw_polyline(points.slice(0,12),Color(1,1,1,(1-p)*.8),1.5)
			"dash":
				for j in range(6):
					var off := Vector2(-dir*(14+j*7+p*42),j*6-17)
					canvas.draw_line(pos+off,pos+off-Vector2(dir*(15+j*4),0),color,2)
			"muzzle","hurt","dust","break","grip","overload":
				var tint := GOLD if f.kind in ["muzzle","dust","grip"] else (RED if f.kind in ["hurt","break"] else CYAN)
				tint.a = 1-p
				for j in range(9):
					var a: float = f.seed+j*.698
					var off := Vector2(cos(a),sin(a))*(6+p*(38 if f.kind=="break" else 24))
					canvas.draw_line(pos+off*.42,pos+off,tint,2)
			"shield","drone":
				canvas.draw_arc(pos,20+p*27,0,TAU,24,color,2)
				if f.kind=="drone":
					canvas.draw_line(pos-Vector2(26,0),pos+Vector2(26,0),color,4)
			"haruka","ema","luna":
				var tex: Texture2D = arena.game.art[f.kind]
				canvas.draw_texture_rect(tex,Rect2(pos-Vector2(tex.get_width()*.39,tex.get_height()*.78),tex.get_size()*.78),false,Color(.78,1,.94,minf(1,(1-p)*2)))
			"cannon":
				canvas.draw_line(pos-Vector2(dir*360,65),pos,Color(1,.72,.38,1-p),8*(1-p)+1)
				canvas.draw_arc(pos,8+p*62,0,TAU,24,Color(1,.50,.32,1-p),4)
			"beam":
				var w := 110*sin(p*PI)+7
				canvas.draw_rect(Rect2(pos.x-w*.5,0,w,pos.y),Color(.45,.75,1,(1-p)*.68))
				canvas.draw_rect(Rect2(pos.x-w*.14,0,w*.28,pos.y),Color(.87,1,1,1-p))
				canvas.draw_arc(pos-Vector2(0,5),50+p*104,0,TAU,32,color,5)
