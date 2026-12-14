extends Control

const CN = preload("res://prologue/type/cjk.ttf")
const TECH = preload("res://prologue/type/Rajdhani-SemiBold.ttf")
const HEAD = preload("res://prologue/type/head.ttf")
const INK = Color("#1c1622f3")
const DEEP = Color("#100e17ef")
const PAPER = Color("#f3e8d8")
const MUTE = Color("#bcadb7")
const MINT = Color("#d7ee87")
const RED = Color("#ef5e73")
const GOLD = Color("#f6c787")
const LOC = {"quarters":["00","HABITAT","住区 · 双舱"],"hall":["00","LIFT ACCESS","住区 · 电梯走廊"],"lobby":["00","LOWER LANDING","住区 · 底层梯厅"],"station":["01","FIELD OPERATIONS","中层 · 治安局分部"],"street":["01","TRANSIT DISTRICT","新纽带市 · 中横街"],"market":["02","UNDERMARKET","第七街区 · 黑市"],"boss":["03","QUARANTINE LAB","非法实验室 · 核心层"],"aftermath":["04","AFTER ACTION","下层 · 封锁现场"]}
var game
var controls: Array = []
const TITLE_BUTTON := Rect2(53, 389, 162, 44)

var dots: ImageTexture

func _ready() -> void:
	var tile:=Image.create_empty(12,12,false,Image.FORMAT_RGBA8)
	tile.set_pixel(5,5,Color("#463040"))
	dots=ImageTexture.create_from_image(tile)
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func plate(x: float,y: float,w: float,h: float,color: Color,cut := 9.0) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h)]),color)

func t(x: float,y: float,value: String,sz: int,color: Color=PAPER,font: Font=CN) -> void:
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func bar(x: float,y: float,w: float,h: float,ratio: float,clr: Color) -> void:
	draw_rect(Rect2(x,y,w,h),Color("#493143"))
	draw_rect(Rect2(x,y,w*clampf(ratio,0,1),h),clr)

func rows(value: String, x: float, y: float, width: float, sz: int, gap: int, color: Color) -> void:
	var paragraph := TextParagraph.new()
	paragraph.width = width
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(value,CN,sz,"zh")
	paragraph.draw(get_canvas_item(),Vector2(x,y),color)

func layout_transform() -> Transform2D:
	var vp := get_viewport_rect().size
	var ratio := minf(vp.x/960.0,vp.y/540.0)
	return Transform2D(0, Vector2.ONE * ratio, 0, (vp - Vector2(960,540) * ratio) * .5)

func start_button_contains(pos: Vector2) -> bool:
	return TITLE_BUTTON.has_point(layout_transform().affine_inverse() * pos)

func panel_key(pos: Vector2) -> int:
	var local := layout_transform().affine_inverse() * pos
	for control in controls:
		if control.rect.has_point(local): return control.key
	return 0

func bind(rect: Rect2,key: int) -> void:
	controls.append({"rect":rect, "key":key})

func _draw() -> void:
	controls.clear()
	draw_set_transform_matrix(layout_transform())
	match game.mode:
		"title": cover()
		"complete": result()
		"dead": overlay("连接中断","律已失去战斗能力","R   从本段检查点重新接入")
		"pause": overlay("任务暂停","现场记录已冻结","ESC   继续行动")
		"inventory": inventory()
		"requisition": requisition()
		"map": map_panel()
		_:
			header()
			if game.mode=="dialogue": bubble()
			elif game.mode=="riding":
				var height:float=game.city.cab.position.y
				plate(411,414,138,66,INK,7)
				t(424,440,"住区升降梯",15,MUTE)
				t(424,467,"L   /   %02d"%(1+roundi(height)),25,MINT,TECH)
			elif game.chapter in ["market","boss"]: combat_hud()
			else:
				if game.hint!="": badge(355,452,maxf(250,CN.get_string_size(game.hint,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+24),game.hint,MINT)
				plate(18,496,410 if game.chapter=="street" else 310,26,DEEP,5)
				t(29,514,"WASD 移动   F 互动   I 背包   R / T 便携品" + ("     M  街区地图" if game.chapter=="street" else ""),12,MUTE)
	if game.feedback_time>0 and game.mode in ["play","inventory","requisition"]:
		var msg: String = game.feedback
		var w := CN.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x + 32
		var y := 498 if game.mode in ["inventory","requisition"] else 403
		plate((960-w)*.5,y,w,29,DEEP,5)
		t((960-w)*.5+15,y+20,msg,15,GOLD)
	if game.mode=="transfer":
		draw_rect(Rect2(0,0,960,540),Color(0.015,.038,.065,game.fade))
		var label := "CHECKPOINT   /   正在接入检查点" if game.pending in ["market","boss"] else "DISPATCH   /   返回分部"
		t(38,474,label,18,Color(.86,.92,.58,game.fade))
		bar(38,488,884,2,game.fade,Color(.86,.92,.58,game.fade))

func cover() -> void:
	draw_texture_rect(game.art.key,Rect2(0,0,960,540),false)
	var b:=TITLE_BUTTON
	var ink:=MINT if start_button_contains(get_viewport().get_mouse_position()) else PAPER
	draw_rect(b,DEEP)
	draw_rect(Rect2(b.position,Vector2(4,b.size.y)),RED)
	t(b.position.x+17,b.position.y+29,"开始游戏",20,ink,HEAD)
	t(b.end.x-38,b.position.y+28,"▶",15,MINT)

func header() -> void:
	var loc: Array=LOC[game.chapter]
	var w:=CN.get_string_size(loc[2],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+33
	plate(17,14,w,45,DEEP,6)
	draw_rect(Rect2(17,14,3,45),RED)
	t(28,30,loc[0]+"  /  "+loc[1],12,MINT,TECH)
	t(28,52,loc[2],17,PAPER)
	if game.mode!="dialogue":
		var width:=CN.get_string_size(game.objective,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+29
		plate(943-width,16,width,25,DEEP,4)
		draw_rect(Rect2(943-width,16,3,25),GOLD)
		t(955-width,34,game.objective,13,PAPER)

func badge(x: float,y: float,w: float,value: String,accent: Color) -> void:
	plate(x,y,w,32,accent,7)
	t(x+13,y+22,value,15,DEEP)

func bubble() -> void:
	var data: Array = game.current_line()
	var key: String = game.face_key()
	if game.sequence=="evidence":
		plate(665,151,243,184,DEEP,14)
		t(683,177,"EVIDENCE B-07    /    MACRO",16,MINT,TECH)
		icon("chip",Rect2(733,184,99,108))
		t(702,309,"0101   /   1100   /   0111",17,GOLD,TECH)
	plate(64,403,824,113,DEEP,8)
	draw_rect(Rect2(64,403,824,2),RED)
	draw_rect(Rect2(70,409,100,100),Color("#392a39"))
	if key!="": draw_texture_rect(game.art[key],Rect2(72,411,96,96),false)
	else: icon("intel",Rect2(77,415,86,86))
	t(186,429,str(data[0]),20,MINT,HEAD)
	t(735,427,"COMMS  /  %02d.%02d"%[game.line+1,game.script_lines[game.sequence].size()],15,RED,TECH)
	rows(str(data[1]).left(int(game.reveal)),186,443,671,16,23,PAPER)
	t(819,503,"F  继续",12,GOLD)

func combat_hud() -> void:
	var s = game.stage
	plate(17,79,226,48,INK)
	t(29,98,"RITSU",17,PAPER,TECH)
	t(95,98,"%03d  /  100"%game.hp,15,MINT,TECH)
	bar(29,108,199,4,game.hp/100.0,MINT)
	if game.chapter=="boss" and is_instance_valid(s.boss):
		plate(291,71,385,52,INK)
		t(303,90,"B-07    PCB MANTIS",17,RED,TECH)
		t(511,90,"污染过载" if s.phase_two else "机械螳螂",14,GOLD)
		bar(304,100,356,7,s.boss.hp/float(s.boss.max_hp),RED)
	if game.hint!="":
		var width := clampf(CN.get_string_size(game.hint,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+34,180,780)
		plate((960-width)/2,446,width,30,INK)
		t((960-width)/2+13,467,game.hint,14,GOLD)
	var k=game.kit
	var aid: Dictionary=k.ASSISTS[k.assist]
	plate(17,463,164,56,DEEP,6)
	draw_texture_rect(game.art[{"ema":"face_e","haruka":"face_h","luna":"face_l"}[k.assist]],Rect2(20,466,49,49),false)
	t(74,486,"Q   "+aid.skill,14,MINT)
	t(74,507,"就绪" if k.cooldown<=0 else "%.1f 秒"%k.cooldown,14,GOLD)
	for i in 2:
		var x:=191+i*52
		var id: String=k.quick[i]
		plate(x,468,47,51,DEEP,3)
		icon(id,Rect2(x+5,469,37,36))
		t(x+5,515,["R","T"][i]+"  ×%d"%k.stock[id],12,PAPER,TECH)
	t(574,516,"J 双刀    K 手枪    空格 跳跃    Shift 冲刺    I 背包",13,PAPER)
	if k.ward_active: t(29,143,"◇  应急屏障就绪",13,MINT)

func overlay(title: String,subtitle: String,action: String) -> void:
	draw_rect(Rect2(0,0,960,540),Color("#17101bb8"))
	draw_rect(Rect2(36,0,310,540),DEEP)
	draw_rect(Rect2(36,0,3,540),RED)
	t(62,192,"FIELD LINK  /  07",19,RED,TECH)
	t(61,249,title,36,PAPER,HEAD)
	t(63,286,subtitle,17,MUTE)
	draw_line(Vector2(62,315),Vector2(315,315),Color("#624152"))
	t(63,347,action,16,MINT)

func terminal() -> void:
	draw_rect(Rect2(0,0,960,540),Color("#15101bf8"))
	draw_texture_rect(dots,Rect2(0,0,960,540),true)
	draw_rect(Rect2(0,0,960,9),Color("#562236"))
	draw_rect(Rect2(0,532,960,8),Color("#432034"))

func field_panel(title: String) -> void:
	terminal()
	draw_rect(Rect2(52,41,4,50),RED)
	t(76,81,title,29,PAPER,HEAD)
	icon("credits",Rect2(682,48,32,32))
	t(718,77,"信用点   %d"%game.kit.credits,18,GOLD)
	draw_line(Vector2(76,102),Vector2(884,102),Color("#644052"),1)

func action_button(rect: Rect2,caption: String,key: int,accent: Color) -> void:
	plate(rect.position.x,rect.position.y,rect.size.x,rect.size.y,accent,6)
	t(rect.position.x+13,rect.position.y+22,caption,15,DEEP)
	bind(rect,key)

func requisition() -> void:
	var k=game.kit
	field_panel("出勤整备")
	t(77,133,"支援频道   /   单槽位",16,MINT)
	t(502,133,"军需补给",16,MINT)
	draw_line(Vector2(475,119),Vector2(475,458),Color("#613247"))
	for i in 3:
		var id:String=["ema","haruka","luna"][i]
		var spec:Dictionary=k.ASSISTS[id]
		var y:=151+94*i
		var active:bool=k.assist==id
		var accent:=MINT if active else MUTE
		draw_rect(Rect2(76,y,378,82),Color("#42293a") if active else Color("#291e2c"))
		draw_rect(Rect2(76,y,3,82),accent)
		draw_texture_rect(game.art[{"ema":"face_e","haruka":"face_h","luna":"face_l"}[id]],Rect2(85,y+8,65,65),false)
		t(159,y+27,"%d   %s  /  %s"%[i+1,spec.name,spec.skill],16,accent)
		t(159,y+50,spec.desc,12,PAPER)
		t(160,y+71,"CD   %.1f s"%spec.cd,15,MUTE,TECH)
		if active: t(395,y+70,"已选",12,MINT)
		if not k.locked: bind(Rect2(76,y,378,82),KEY_1+i)
		var item_id:String=["med","ward","cell"][i]
		var item:Dictionary=k.ITEMS[item_id]
		var by:=152+67*i
		icon(item_id,Rect2(503,by,53,53))
		t(565,by+22,item.name+"  ×%d"%k.stock[item_id],16,PAPER)
		t(565,by+45,item.desc,13,MUTE)
		action_button(Rect2(770,by+8,111,31),"%s   −%d"%[["J","K","L"][i],item.price],[KEY_J,KEY_K,KEY_L][i],GOLD)
	icon("module",Rect2(503,358,53,53))
	t(565,378,"同步模块",16,PAPER)
	t(565,401,"双刀命中额外回充 %.2f 秒"%k.MODULE_RECHARGE,13,MUTE)
	action_button(Rect2(770,362,111,31),"已强化" if k.tuned else "U   −%d"%k.MODULE_PRICE,KEY_U,MUTE if k.tuned else GOLD)
	action_button(Rect2(674,434,207,36),"ENTER   确认整备",KEY_ENTER,MINT)

const CATEGORIES = ["全部","便携","回收","情报","装备"]
const GROUPS = [["med","ward","cell","parts","intel","chip","module","credits"],["med","ward","cell"],["parts","credits"],["intel","chip"],["module"]]
const CATALOG = {
	"med":["急救针","FIELD INJECTOR","一次性注射器。使用后恢复 50 点生命。"],
	"ward":["应急屏障","PULSE BARRIER","生成一层随身屏障，抵消下一次受到的伤害。"],
	"cell":["支援电池","LINK CELL","为小队频道供电，支援冷却缩短 4 秒。"],
	"parts":["回收零件","SALVAGED PARTS","从故障机械上回收的零件。返回分部结算时每件兑换 3 信用点。"],
	"intel":["封签 07","FIELD INTELLIGENCE","隔离公告记录了市政补给箱编号。掌握反制情报后，红光打断会延长敌人的失衡时间。"],
	"chip":["黑色芯片","SEALED EVIDENCE","在污染核心附近发现的芯片。按雷欧的命令列为保密物证。"],
	"module":["同步模块","SYNC MODULE","在军需台强化后，双刀命中将额外缩短支援冷却。"],
	"credits":["信用点","BUREAU CREDIT","治安局认可的结算货币，可在分部补充便携品或强化同步模块。"]
}
var category := 0
var selected := 0

func item_count(id: String) -> int:
	var k = game.kit
	match id:
		"parts": return k.parts
		"intel": return int(k.intel)
		"chip": return int(k.chip)
		"module": return int(k.tuned)
		"credits": return k.credits
		_: return k.stock[id]

func icon(id: String,rect: Rect2,tint:=Color.WHITE) -> void:
	draw_texture_rect(game.icons[id],rect,false,tint)

func bag_input(key: int) -> void:
	var entries: Array = GROUPS[category]
	if key in [KEY_R,KEY_T]:
		game.use_item(game.kit.quick[0 if key==KEY_R else 1])
		return
	if key==KEY_X:
		game.kit.quick.reverse()
		game.notify("快捷栏位置已交换")
		return
	if key>=1000 and key<1005:
		category=key-1000
		selected=0
	elif key>=1100 and key<1100+entries.size(): selected=key-1100
	elif key in [KEY_Q,KEY_E]:
		category=posmod(category+(1 if key==KEY_E else -1),GROUPS.size())
		selected=0
	elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
		var delta := 1 if key in [KEY_RIGHT,KEY_D] else (-1 if key in [KEY_LEFT,KEY_A] else (4 if key in [KEY_DOWN,KEY_S] else -4))
		selected=clampi(selected+delta,0,entries.size()-1)
	else:
		var id: String=entries[selected]
		if game.kit.ITEMS.has(id):
			if key in [KEY_1,KEY_2]:
				var slot := 0 if key==KEY_1 else 1
				var other := 1-slot
				if game.kit.quick[other]==id: game.kit.quick[other]=game.kit.quick[slot]
				game.kit.quick[slot]=id
			elif key in [KEY_ENTER,KEY_F]: game.use_item(id)
	if key!=0: game.sound("ui")

func inventory() -> void:
	var k=game.kit
	var entries: Array=GROUPS[category]
	var id: String=entries[selected]
	var record: Array=CATALOG[id]
	terminal()
	t(48,56,"外勤背包",28,PAPER,HEAD)
	t(205,55,"INVENTORY   /   FIELD KIT",18,RED,TECH)
	icon("credits",Rect2(777,32,28,28))
	t(812,54,"%06d"%k.credits,20,GOLD,TECH)
	draw_line(Vector2(47,72),Vector2(911,72),RED,1)
	for i in CATEGORIES.size():
		var r:=Rect2(49+i*88,100,80,28)
		draw_rect(r,MINT if i==category else Color("#30212f"))
		t(r.position.x+17,120,CATEGORIES[i],14,DEEP if i==category else PAPER)
		bind(r,1000+i)
	t(52,151,"Q / E    FILTER",13,MUTE,TECH)
	for i in 12:
		var r:=Rect2(50+(i%4)*106,165+floori(i/4.0)*89,98,81)
		draw_rect(r,Color("#392332") if i<entries.size() else Color("#201824"))
		draw_rect(r,Color("#68424e"),false,1)
		if i>=entries.size():
			t(r.position.x+44,r.position.y+44,"·",20,Color("#553342"))
			continue
		var tag: String=entries[i]
		var count:=item_count(tag)
		icon(tag,Rect2(r.position+Vector2(19,2),Vector2(63,63)),Color.WHITE if count>0 or i==selected else Color("#9c8998"))
		t(r.end.x-28,r.end.y-6,"%02d"%count,15,PAPER,TECH)
		if tag in k.quick: t(r.position.x+5,r.position.y+16,["R","T"][k.quick.find(tag)],13,GOLD,TECH)
		if i==selected: draw_rect(r,MINT,false,2)
		bind(r,1100+i)
	draw_line(Vector2(502,100),Vector2(502,434),Color("#613247"),1)
	t(537,121,"CATALOGUE   /   %02d"%int(GROUPS[0].find(id)+1),16,MUTE,TECH)
	draw_arc(Vector2(718,211),75,0,TAU,64,Color("#432438"),1)
	icon(id,Rect2(642,133,151,151))
	t(539,313,record[0],27,PAPER,HEAD)
	t(539,338,record[1],17,MINT,TECH)
	draw_line(Vector2(539,349),Vector2(909,349),RED,1)
	rows(record[2],539,359,357,15,18,MUTE)
	if k.ITEMS.has(id):
		t(540,428,"持有   %d / %d"%[k.stock[id],k.ITEMS[id].limit],16,GOLD)
		action_button(Rect2(51,457,127,31),"1  装入 R",KEY_1,MINT)
		action_button(Rect2(185,457,127,31),"2  装入 T",KEY_2,MINT)
		action_button(Rect2(319,457,147,31),"F  使用物品",KEY_F,GOLD)
	else: t(540,428,"持有   %d"%item_count(id),16,GOLD)
	action_button(Rect2(774,457,134,31),"I   返回现场",KEY_I,MUTE)


func map_panel() -> void:
	field_panel("中横街通行图")
	var origin:=Vector2(105,280)
	var unit:=Vector2(30,11)
	draw_rect(Rect2(origin+Vector2(0,-5)*unit,Vector2(20,15)*unit),Color("#423144"))
	draw_rect(Rect2(origin+Vector2(0,.1)*unit,Vector2(20,6.7)*unit),Color("#29232f"))
	for i in range(10):
		draw_rect(Rect2(origin+Vector2(2*i,3.4)*unit,Vector2(28,2)),GOLD)
	for marker in [[6,-5,"分部"],[13.68,-5,"梯厅"],[17.4,-5,"光学商店"],[19.9,-2.1,"黑市"]]:
		var point:=origin+Vector2(marker[0],marker[1])*unit
		draw_circle(point,4,MINT)
		t(point.x-12,point.y-13,marker[2],14,PAPER)
	if game.kit.intel:
		var cache:=origin+Vector2(10.7,-4.13)*unit
		draw_circle(cache,4,GOLD)
		t(cache.x-21,cache.y+23,"封签箱",13,GOLD)
	var pos: Vector3=game.city.hero.position
	var loc:=origin+Vector2(pos.x,pos.z)*unit
	draw_circle(loc,8,RED)
	draw_circle(loc,3,PAPER)
	t(78,447,"●　律     /     M  返回街道",16,RED)

func result() -> void:
	var k = game.kit
	var r: Dictionary = k.result
	field_panel("第 %02d 次出勤结算" % k.sortie)
	icon("chip",Rect2(78,116,48,48))
	t(139,149,"黑色芯片已移交雷欧，按保密物证归档。",18,GOLD)
	t(78,207,"战果",16,MINT)
	t(78,247,"击败   %d       红光反制   %d" % [r.kills,r.counters],23,PAPER)
	t(78,299,"随行支援   %s" % k.ASSISTS[k.assist].name,17,MUTE)
	t(490,207,"本次收入",16,MINT)
	t(490,245,"现场回收                     +%d" % r.field,18,PAPER)
	t(490,280,"委托津贴                     +%d" % k.CONTRACT_PAY,18,PAPER)
	t(490,315,"零件上交  ×%d               +%d" % [r.parts,r.parts*k.PART_VALUE],18,PAPER)
	t(78,393,"剩余便携品已留存    ·    急救针 ×%d    屏障 ×%d    支援电池 ×%d" % [k.stock.med,k.stock.ward,k.stock.cell],16,MUTE)
	action_button(Rect2(78,422,270,32),"ENTER　返回治安局整备",KEY_ENTER,MINT)
