extends "res://afterrain/ui/menus.gd"

const BASICS=[
	[["moves","W A S D","左摇杆","移动"],["run","SHIFT","RB","快跑"],["talk","F","A","交谈或调查"],["scan","C","LS","扫描附近"],["map","M","View","地图"],["bag","I","Y","背包"],["tape","L","十字键下","档案"],["pause","ESC","Menu","暂停"]],
	[["moves","A / D","左摇杆","左右移动"],["jump","SPACE","A","轻按小跳，按住高跳"],["dash","SHIFT","RB","冲刺"],["blade","J","X","连续挥击"],["pulse","K","Y","脉冲反制"],["sync","Q","LB","队友支援"],["double","E","RS","全队合击"],["med","R / T","LT / RT","快捷物品"]]
]
const MoveDemo=preload("res://afterrain/ui/move_demo.gd")
var demo
const MOVES=[
	["blade","三段连击","按住 J","按住 X","斜切、反挑，再压低身位交叉斩击。","命中后可以跳起，也可以接冲刺。"],
	["rise","上挑","W + J","↑ + X","挑起电缆鼠或外骨骼。","趁对手滞空时继续连击。"],
	["fall","下坠重击","S + J","↓ + X","腾空后向下挥击。","落差越高，落地冲击越强。"],
	["pulse","脉冲反制","K","Y","看对手的肩和手臂。","在对手蓄力将尽时命中，可打断进攻。"],
	["dash","精准闪避","SHIFT","RB","与攻击擦身而过。","短暂减慢敌人，恢复同步值并缩短支援冷却。"],
	["double","全队合击","E","RS","同步值满时呼叫全队。","命中、反制、支援和精准闪避都能积累同步值。"],
	["jump","越过断口","SPACE + SHIFT","A + RB","按住跳跃，再向前冲刺。","空中可冲刺一次，落地后恢复。"]
]

func controls()->void:
	on_screen_title("操作","CONTROLS")
	var advanced=g.selection==1
	var a_id="next"
	var next_page=Rect2(898,57,237,48)
	icon("back",913,81,19,GRAY)
	center(1014,88,"基础操作" if not advanced else "进阶动作",19,CYAN if hover==a_id else IVORY,Bold)
	icon("next",1116,81,19,GRAY)
	bind(next_page,a_id)
	if advanced:
		advanced_moves()
		return
	for j in 2:
		var x=90.+j*592.
		icon("home" if not j else "blade",x+13,166,28.,CORAL if j else CYAN)
		lean_text(x+42,174,"探索" if not j else "战斗",27)
		stroke_line(x+123,166,351.,Color(GRAY,.26),1.)
		for i in 8:
			var row=BASICS[j][i]
			var y=223.+i*47.
			icon(row[0],x+15,y,20.,CORAL if j else CYAN)
			txt(x+48,y+7.,row[3],18,IVORY)
			var label=key_name(row[1],row[2])
			keycap(x+347,y-12,label,CREAM,false,16)
	var tip=key_name("W / S 攀梯　　F 继续对话　　Esc 跳过本段","左摇杆上下攀梯　　B 调查战斗场景　　Y 跳过对话")
	txt(92,616,tip,16,GRAY)
	footer([["A / D","左右","进阶动作"]])

func advanced_moves()->void:
	var index=clampi(g.cursor,0,MOVES.size()-1)
	for j in MOVES.size():
		var row=MOVES[j]
		var y=176.+j*66.
		var tag="move_%d"%j
		var on=index==j
		if on:wash(69,y-28,431,54.,VERMILION,-.024)
		icon(row[0],107,y,28.,IVORY if on else SEA)
		txt(147,y+8.,row[1],23 if on else 20,IVORY if on or hover==tag else GRAY,Bold if on else Body)
		keycap(335,y-11,key_name(row[2],row[3]),IVORY,on,16)
		bind(Rect2(70,y-32,422,64),tag)
	var move=MOVES[index]
	if demo!=null:demo.paint(self)
	center(880,471,move[4],24,IVORY,Bold)
	center(880,510,move[5],18,GRAY)
	footer([["W / S","上下","选择动作"],["A / D","左右","基础操作"]])

func preview_step(dt:float)->void:
	if g.mode!="help" or g.selection!=1 or DisplayServer.get_name()=="headless":
		if demo!=null:demo.sleep_stage()
		return
	if demo==null:
		demo=MoveDemo.new()
		add_child(demo)
		demo.setup(g.art)
	demo.advance(clampi(g.cursor,0,MOVES.size()-1),g.archive.prefs.motion,dt)

func medallion(id:String,at:Vector2,r:float,accent:Color,on:=true,light:=1.)->void:
	var ink=Color(accent,light)
	draw_circle(at,r+2.,Color(PAPER,.90),true,-1.,true)
	draw_circle(at,r,Color(accent,.19 if on else .09),true,-1.,true)
	if on:
		draw_arc(at,r+1.,-.89,4.64,48,ink,2.6,true)
		draw_arc(at,r+4.,2.72,4.52,19,ink,1.37,true)
	else:draw_arc(at,r,.0,TAU,48,Color(GRAY,.32),1.25,true)
	# A circle fan cuts the portrait at the edges, even when highlights extend
	# beyond the glass. Sample the parent atlas once for all five faces.
	var cut=g.art.cut("face_"+PROFILE[id])
	var c:Vector4=cut.crop
	var pts=PackedVector2Array()
	var uvs=PackedVector2Array()
	for j in 44:
		var dir=Vector2.from_angle(TAU*j/44.)
		pts.append(at+dir*(r-1.8))
		uvs.append(Vector2(c.x,c.y)+Vector2(c.z,c.w)*(.5*dir+Vector2(.5,.5)))
	draw_polygon(pts,PackedColorArray([Color(1.,1.,1.,light) if on else Color(.76,.83,.9,.84*light)]),uvs,cut.source)

func loadout()->void:
	var shop=g.buy_kind=="scrap"
	on_screen_title("旧件铺" if shop else "出勤整备","SALVAGE" if shop else "DISPATCH","",true)
	var k:int=g.support_pick
	var active=Design.SUPPORT[k]
	var glow=ROLE_TINT[k] if not shop else GOLD
	var off=(1.-arrival())*54.
	var pivot=Vector2(288.-off,342.)
	halftone(pivot,671.,Color(glow,.40))
	draw_circle(pivot,180.,Color(glow,.15),true,-1.,true)
	draw_arc(pivot,170.,-.72,3.43,80,Color(glow,.65),2.,true)
	draw_arc(pivot,190.,3.72,5.52,44,Color(glow,.74),3.,true)
	if not shop:
		var offset=23.*(1.-brush_phase)*change_direction if g.cursor<3 else 0.
		var w=398. if k==2 else 375.
		portrait(active[3],Rect2(pivot.x-w*.5+offset,117,w,393.))
		draw_texture_rect(foot,Rect2(34,357,537,153),false)
		for i in 3:
			var p=Vector2(553,204+i*111.)
			var tag="pick_%d"%i
			var on=i==k
			medallion(Design.SUPPORT[i][3],p,41 if on else 32,ROLE_TINT[i],on or hover==tag)
			if on:
				draw_circle(p+Vector2(27.,26.),12.,CYAN,true,-1.,true)
				icon("ok",p.x+27.,p.y+26.,15.,PAPER)
			bind(Rect2(p-Vector2(48,49),Vector2(96,98)),tag)
		wash(73,464,346.,50.,PAPER,-.038)
		lean_text(94,504,active[0],37,IVORY,.11,-.048)
		var x=112.+font_width(active[0],37,Bold)
		txt(x,499,active[1],21,glow,Bold)
		icon("clock",x+117.,491.,17.,GRAY)
		latin(x+132.,499.,"%d s"%active[5],19,GRAY)
		txt(91,555,["干扰附近敌人，回复 18 点生命。","击碎最近目标的护甲并造成重创。","星光扫过战线，打击成群的敌人。"][k],19,IVORY)
	else:
		portrait("zhou",Rect2(81.,139.,385.,415.))
		draw_texture_rect(foot,Rect2(30,390,537,168),false)
		lean_text(98,526,"周伯",37,IVORY)
		txt(98,573,"都是还能用的旧东西，挑挑看。",19,GRAY)
	lean_text(666,172,"补给",25,IVORY)
	right(1197,172,"持有",15,GRAY)
	var focus=clampi(g.cursor-3,0,3)
	if hover.begins_with("pick_") and int(hover.trim_prefix("pick_")) in [3,4,5,6]:focus=int(hover.trim_prefix("pick_"))-3
	for i in 4:
		var id=[0,1,2,4][i]
		var info=Design.ITEMS[id]
		var y=226.+i*78.
		var cmd="pick_%d"%(i+3)
		var selected=g.cursor==i+3
		var on=hover==cmd or selected
		if selected:wash(654,y-27.,503.,54.,Color("294b53"),-.019)
		if on:arrow(644.,y,10.,SEA)
		item(id,668,y-32,64)
		txt(752,y+7,info[1],20,IVORY if not on else SEA,Bold)
		var num=g.count(id)
		var maximum:int=info[5]
		var done=num>=maximum
		var caption="已强化" if id==4 and done else "已满" if done else "%d CR"%info[4]
		right(1081,y+7,caption,18,FAINT if done else GOLD if g.v.credits>=info[4] else CORAL,Body if done else Latin)
		right(1196,y+8,"%d / %d"%[num,maximum],20,GRAY,Latin)
		bind(Rect2(656,y-36.,551.,72.),cmd)
	if g.cursor in [3,4,5,6] or hover in ["pick_3","pick_4","pick_5","pick_6"]:
		icon(["hp","shield","sync","double"][focus],693.,529.,23.,CYAN)
		txt(722,536,["恢复 45 点生命","抵消一次伤害","同步 +35，支援冷却缩短 5 秒","近战命中时积累更多同步值"][focus],17,GRAY)
	else:txt(668,535,"出发前可以随时返回，更换支援队友。",16,GRAY)
	button(Rect2(858,566,354,54),"离开" if shop else "与"+active[0]+"出勤","pick_7",true,g.cursor==7,key_name("SPACE","Menu"))
	var hints=[["W / S","上下","补给"],["ENTER","A","购买"]] if shop else [["W / S","上下","选择"],["A / D","左右","支援 / 补给"],["ENTER","A","确认"]]
	footer(hints)

func inventory()->void:
	on_screen_title("背包","INVENTORY","",true)
	var entries=g.GROUPS[g.tab]
	var id:int=entries[g.card]
	var spec=Design.ITEMS[id]
	var amount:int=g.count(id)
	for i in 4:
		var x=80.+145.*i
		var tag="tab_%d"%i
		var ink=SEA if i==g.tab else IVORY if hover==tag else GRAY
		icon(["all","med","gear","case"][i],x+11,179,21.,ink)
		txt(x+32.,186,["全部","便携品","装备","情报"][i],18,ink,Bold if i==g.tab else Body)
		if i==g.tab:stroke_line(x-1.,202.,105.,SEA,3.,-5.)
		bind(Rect2(x-10.,153,135.,56.),tag)
	for i in entries.size():
		var item_id:int=entries[i]
		var qty:int=g.count(item_id)
		var p=Vector2(135.+(i%4)*148.,286.+floori(i/4.)*143.)
		var selected=g.card==i
		var tag="card_%d"%i
		var on=selected or hover==tag
		if selected:
			draw_circle(p,54.,Color("ff472d"),true,-1.,true)
			draw_arc(p,60.,2.36,6.87,50,IVORY,2.,true)
		elif on:draw_circle(p,52.,Color("225159"),true,-1.,true)
		else:draw_circle(p,47.,Color("d4f4fe0c"),true,-1.,true)
		var w=(94. if on else 79.)-8.*(1.-brush_phase) if selected else (87. if on else 78.)
		item(item_id,p.x-w*.5,p.y-w*.5,w,Color.WHITE if on or qty>0 else Color(.68,.74,.83,.59))
		if item_id in g.v.slots:keycap(p.x-58.,p.y-47.,[key_name("R","LT"),key_name("T","RT")][g.v.slots.find(item_id)],SEA,true,15)
		shadow_text(p.x+29,p.y+48,str(qty),21,IVORY if qty>0 else GRAY,Latin)
		bind(Rect2(p-Vector2(66.,65.),Vector2(132.,130.)),tag)
	icon("hp",92,534,22.,CYAN)
	stripe(120.,530.,384.,8.,GRID)
	if g.v.hp>0:stripe(120.,530.,3.84*g.v.hp,8.,CYAN if g.v.hp>30 else PINK)
	right(626,541,"%d / 100"%g.v.hp,19,IVORY,Latin)
	if id<3:
		button(Rect2(72,568,162,43),key_name("装入 R","装入 LT"),"one",false,false,key_name("1","X"))
		button(Rect2(244,568,162,43),key_name("装入 T","装入 RT"),"two",false,false,key_name("2","Y"))
		button(Rect2(427,568,196,43),"使用","ok",true,false,key_name("F","A"),amount<=0)
	else:
		icon("lock",96,595,16.,GRAY)
		txt(119,601,"仅便携品可装入快捷栏",16,GRAY)
	var move=(1.-brush_phase)*change_direction
	var p=Vector2(938.+22.*move,294.)
	halftone(p,646,Color("a3c8f036"))
	draw_arc(p,147.,2.79,6.06,88,Color(IVORY,.46),1.25,true)
	draw_arc(p,153.,-.46,1.57,48,VERMILION,3.4,true)
	var sprite_size=249.-absf(move)*23.
	item(id,p.x-sprite_size*.5,p.y-sprite_size*.5+wave(1.75)*4.,sprite_size)
	lean_text(709,503,spec[1],34,IVORY)
	right(1185.,500.,"× %d"%amount,27,GOLD,Latin)
	var description:String=spec[3]
	if id==4:description=description.replace(" E ",key_name(" E "," RS "))
	paragraph(710,550,477,description,19,Color("cedde0"),-1,31)
	footer([["Q / E","LB / RB","分类"],["WASD","十字键","选择"],["X","LT / RT","交换快捷栏" if not g.uses_pad else "快捷使用"]])

func docket()->void:
	on_screen_title("档案","CASE FILE","录音　%d / 3"%Design.memories(g.v.flags))
	var cx=264.
	lean_text(84.,185.,"末班来电",30,IVORY)
	icon("flag",97,231,20.,GOLD)
	txt(121,238,g.objective(),18,GOLD)
	var focus:int=g.log_focus
	for i in 3:
		var m=Design.MEMORIES[i]
		var owned=g.flag(m[0])
		var y=324.+i*107.
		var cmd="voice_%d"%i
		var active=focus==i or hover==cmd
		if active:wash(70,y-38.,488,75.,Color("1d3646"),-.028)
		if owned:
			item(5,87,y-37.,76)
			icon("play",511.,y,19.,CYAN)
		else:
			draw_circle(Vector2(125,y),29,Color("162431"),true,-1,true)
			icon("lock",125,y,22,FAINT)
		txt(185.,y-3.,m[1] if owned else "录音 0%d"%(i+1),21,IVORY if owned else GRAY,Bold)
		txt(185.,y+27.,m[2].split("。")[0] if owned else m[3],16,GRAY if owned else GOLD)
		if not g.uses_pad:latin(465.,y-1.,"0%d"%(i+1),16,FAINT)
		bind(Rect2(73,y-48.,490,97.),cmd)
	lean_text(682,181,"调查记录",26,IVORY)
	var records:Array=g.v.log
	var n=records.size()
	right(1190,180,"%02d / %02d"%[g.logged+1 if n else 0,n],19,GRAY,Latin)
	if n>0:
		var begin=clampi(g.logged-1,0,maxi(0,n-4))
		var count=mini(n,4)
		var index=clampi(g.logged,0,n-1)
		var x=684.
		rect(x,228,1.5,(count-1)*54.,Color("63829777"))
		for j in count:
			var y=229.+j*54.
			var id=begin+j
			var active=id==index
			var tag="entry_%d"%id
			draw_circle(Vector2(x,y),9.,PAPER,true,-1.,true)
			draw_circle(Vector2(x,y),6.6 if active else 3.8,VERMILION if active else OFF,true,-1.,true)
			if active and focus<0:draw_arc(Vector2(x,y),12.,.0,TAU,22,CORAL,1.7,true)
			txt(x+32.,y+7,records[id][0],20 if active else 17,IVORY if active or hover==tag else GRAY,Bold if active else Body)
			bind(Rect2(x-22.,y-24,529.,48.),tag)
		stroke_line(682,433,86,VERMILION)
		paragraph(684,481,508,records[index][1],19,IVORY,-1,31)
	else:
		icon("note",919.,327.,69.,Color(GRAY,.46))
		center(919,416,"还没有调查记录",18,GRAY)
	footer([["A / D","左右","切换"],["W / S","上下","选择"],["1 / 2 / 3","A","查看抄本"]])

func read_transcript()->void:
	var index=g.transcript
	var info=Design.MEMORIES[index]
	var source=[["中横街 · 面摊",["余姨","小满，汤归汤，面归面。妈这回分开装了。你慢慢走，别摔着。"]],
		["旧七号站 · 检修工牌",["工牌背面","广播试音。低、高、中、低。"],["江满","试音，试音……好，妈，别笑了！我听得见。"]],
		["溢流井 · 旧式录音机",["江满","十个，十一个。都接上了……好了。你们跟着我念，别睡。"],["江满","中横街，红灯笼，第二张凳子。再往前走，就是我家。"]]][index]
	on_screen_title("录音抄本","AUDIO TRANSCRIPT","0%d / 03"%(index+1))
	halftone(Vector2(262.,352.),671.,Color("6effe829"))
	item(5,106,164.+3.*wave(1.94),307)
	lean_text(103,524,info[1],33,IVORY)
	txt(111,564,source[0],17,GRAY)
	meterwave(568,178,565,54,Color(SEA,.62),88,index*.54)
	for j in range(1,source.size()):
		var y=284.+(j-1)*162.
		txt(563,y,source[j][0],19,SEA,Bold)
		paragraph(563,y+47,606,source[j][1],22,IVORY,-1,37)
	footer([["F","A","返回档案"]])

const SHORT={
	"porch":"周伯","leave":"出口","washer":"洗衣机","radio":"收音机","scarf":"围巾","exit":"舱门","cat":"麻团","pc":"终端","window":"窗台","lift":"住舱","soup":"面摊","office":"第七分部","archive":"封签箱","scrap":"旧件铺","soda":"饮料机","dream":"沉浸舱","train":"旧站","door":"出口","board":"公告板","leo":"雷欧","shop":"军需台","luna":"露娜","haruka":"悠","ema":"绘茉","west":"中横街","ticket":"工牌","phone":"公用电话","machine":"售货机","hatch":"检修梯","relay":"配电箱","fuse":"录音机","gate":"闸门","workman":"江满","out":"出口","trace":"芯片","finish":"面摊","team":"小队"}
const LANDMARK={
	"porch":"talk","leave":"door","washer":"inspect","radio":"radio","scarf":"inspect","exit":"door","cat":"cat","pc":"phone","window":"eye","lift":"home","soup":"soup","office":"trainers","archive":"lock","scrap":"shop","soda":"credits","dream":"moon","train":"train","door":"door","board":"note","leo":"talk","shop":"shop","luna":"moon","haruka":"talk","ema":"talk","west":"door","ticket":"tag","phone":"phone","machine":"inspect","hatch":"ladder","relay":"power","fuse":"tape","gate":"door","workman":"talk","out":"door","trace":"inspect","finish":"soup","team":"talk"}

func citymap()->void:
	var s=g.city
	var room:String=g.v.room
	rect(0,0,1280,720,Color("020b15db"))
	draw_texture_rect(veil,Rect2(0,0,1280,425),false)
	draw_texture_rect(foot,Rect2(0,465,1280,255),false)
	halftone(Vector2(1089.,601.),865.,Color("70bbd313"))
	page_title("地图","map")
	icon("pin",927,81,21.,CYAN)
	txt(949,88,Design.PLACES[room][0],20,IVORY,Bold)
	close_link()
	var places=["home","street","office","platform","market","shaft","core"]
	var names=["住舱","中横街","分部","七号站","黑市","溢流井","实验室"]
	var current=places.find("street" if room in ["return","laundry"] else room)
	if room=="laundry":names[1]="洗衣房"
	rule(136,181,1007,Color("7a99ae77"),2.)
	for i in places.size():
		var x=136.+i*167.8
		var c=CYAN if i==current else GRAY
		draw_circle(Vector2(x,182.),11.,BLACK,true,-1,true)
		draw_circle(Vector2(x,182.),7. if i==current else 4.,c,true,-1,true)
		if i==current:draw_arc(Vector2(x,182.),12.,.0,TAU,36,c,1.7,true)
		center(x,161,names[i],17,c,Bold if i==current else Body)
	var width=1090.
	var ratio:float=width/s.stage_width
	var x0=95.
	if room=="shaft":
		for edge in s.decor.LEDGES:
			var x1=clampf(x0+edge[0]*ratio,x0,x0+width)
			var x2=clampf(x0+edge[1]*ratio,x0,x0+width)
			var y=415.-edge[2]*41.
			rect(x1,y,x2-x1,23.,Color("274657"))
			rule(x1,y,x2-x1,CYAN,3.)
		icon("ladder",x0+s.decor.RAIL_X*ratio,385.,29.,IVORY)
	else:
		slab([78,330,1176,319,1201,430,104,442],Color("193c4bc7"))
		stroke_line(79,329,1098,Color("5897a9"),2.,-10.)
		stroke_line(101,443,1099,Color("5897a9"),2.,-12.)
		for i in 33:rule(121.+i*32.,405.-i*.36,15.,Color("80a5af68"),2.)
	var j=0
	for point in Design.SPOTS[room]:
		var id:String=point[0]
		if not s.visible_spot(id) or (id=="archive" and not g.flag("notice")):continue
		var x=x0+point[1]*ratio
		var y=323.+point[2]*24.0 if room!="shaft" else (343. if id=="fuse" else 401.)
		var dest=id==g.current_id() and g.v.fight.is_empty()
		var c=GOLD if dest else IVORY
		var h=257. if j%2==0 else 493.
		var above=1. if j%2==0 else -1.
		draw_line(Vector2(x,y),Vector2(x,h+above*25.),Color(c,.51),1.55,true)
		draw_circle(Vector2(x,y),5.,c,true,-1.,true)
		draw_circle(Vector2(x,h),20.,GOLD if dest else PAPER,true,-1.,true)
		icon(LANDMARK.get(id,"inspect"),x,h,24.,BLACK if dest else c)
		center(x,h+38.,SHORT[id],16,c,Bold)
		j+=1
	var p:Vector3=s.hero.position
	var at=Vector2(x0+p.x*ratio,323.+p.z*24. if room!="shaft" else 403.-p.y*41.)
	draw_arc(at,15.+wave(4.)*3.,0.,TAU,34,Color(CORAL,.81),2.,true)
	draw_circle(at,10.,VERMILION,true,-1.,true)
	arrow(at.x,at.y,7.,IVORY,g.v.face)
	icon("flag",94.,596.,24.,GOLD)
	txt(122.,603.,g.objective(),21.,IVORY,Bold)
	draw_circle(Vector2(924,597),6.,VERMILION,true,-1.,true)
	txt(940,603,"律",16,IVORY)
	icon("pin",1000,596,17,GOLD)
	txt(1016,603,"目的地",16,GOLD)
	icon("inspect",1116,596,17,IVORY)
	txt(1132,603,"调查点",16,IVORY)
	footer([["M","View","关闭地图"],["L","十字键下","案件档案"]])
