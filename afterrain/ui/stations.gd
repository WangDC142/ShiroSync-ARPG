extends "res://afterrain/ui/desks.gd"

func tune_panel()->void:
	var won=g.steps.size()==4
	var bad=g.issue>0 and not won
	var active=g.play_seq>=0.
	var need_hint=g.flag("name") or g.mistakes>=1
	var c=PINK if bad else GOLD if need_hint and not won else SEA
	rect(0,0,1280,720,Color("031122cf"))
	draw_texture_rect(veil,Rect2(0,0,1280,468),false)
	draw_texture_rect(foot,Rect2(0,300,1280,420),false)
	page_title("回拨","phone")
	close_link()
	var copy="听完四个音，按亮起的顺序回拨。" if active else "按顺序回拨四个音"
	if bad:copy="频率不符，再试一次"
	elif won:copy="接通了"
	elif need_hint:copy="低　·　高　·　中　·　低"
	center(640,170,copy,23,c if won or bad or need_hint else IVORY,Bold)
	var y=304.
	if active:meterwave(266,303,748,51,Color(CYAN,.25),111)
	for i in 4:
		var x=310.+i*220.
		var r=Rect2(x-84,y-88,168,200)
		var lit=g.band==i and g.blink>.0
		var on=g.cursor==i or hover==g.CODE[i]
		var hue=SEA if lit else PINK if bad else IVORY if on else FAINT
		var pivot=Vector2(x,y)
		draw_circle(pivot,64.,CYAN if lit else Color("05121efa"),true,-1.,true)
		if lit or on:
			draw_arc(pivot,72.+(5.*wave(7.) if lit else 0.),-.4,4.69,56,hue,2.3,true)
			draw_circle(pivot+Vector2(39,59),3.3,hue,true,-1,true)
		draw_arc(pivot,64.,.0,TAU,62,hue,1.2,true)
		for j in 5:
			var h=(8.+i*4.+j*3.)*(.70+absf(sin(j*.92+1.2))*.63)
			if lit:h*=1.25+.32*wave(19.,j)
			var a=Vector2(x-21.+10.5*j,y-h*.5)
			draw_line(a,a+Vector2(0.,h),PAPER if lit else hue,4.,true)
		center(x,y+112,["低","次低","中","高"][i],19,IVORY if on or lit else GRAY,Bold)
		if not g.uses_pad:keycap(x-12,y-102,str(i+1),hue,lit)
		bind(r,g.CODE[i])
	for i in 4:
		var x=553.+i*58.
		var done=i<g.steps.size()
		var label=str(g.PUZZLE[i]+1) if done or need_hint else ""
		var a=Vector2(x,493)
		draw_arc(a,15.,0.,TAU,36,SEA if done else c if need_hint else FAINT,1.6,true)
		if done:draw_circle(a,15.,SEA,true,-1,true)
		if label!="":center(x,500,label,20,PAPER if done else c,Latin)
		else:draw_circle(a,2.9,FAINT,true,-1,true)
	if g.mistakes>=2:button(Rect2(497,572,285,53),"请绘茉接通","auto",true,false,key_name("K","Y"))
	shortcut(81,663,key_name("A / D","左右"),"选音",GRAY)
	shortcut(252,663,key_name("F","A"),"回拨",GRAY)
	button(Rect2(777,636,179,48),"重听","replay",false,false,key_name("R","LB"))
	button(Rect2(1007,636,184,48),"挂断","back",false,false,key_name("ESC","B"))

func receiver_panel()->void:
	var rec=g.receiver
	var lit=rec.preset>=0
	var power:float=rec.strength()
	var ivory=Color("ffe2ac")
	var amber=Color("f8a55e")
	var c=SEA if lit else amber
	rect(0,0,1280,720,Color("2111198f"))
	draw_texture_rect(foot,Rect2(0,118,1280,602),false)
	draw_texture_rect(veil,Rect2(0,0,1280,378),false)
	page_title("调频","radio")
	close_link()
	var x=243.+(rec.value-880)*3.97
	var channel="寻找信号" if not lit else rec.LABELS[rec.preset]
	if g.flag("laundry_bill"):
		icon("tag",909,78,23.,ivory)
		txt(933,85,"取衣单   96.4 MHz",18,ivory)
	wash(131,162,1055,322,Color("090f1bef"),-.014)
	halftone(Vector2(956,294),524,Color(amber,.13))
	latin(226,256,"%05.1f"%(rec.value*.1),68,c)
	latin(382,252,"MHz",20,ivory)
	right(1039,245,channel,22,ivory,Bold)
	for j in 59:
		var a=sin(j*.52-rec.noise*5.)*sin(j*1.56+rec.noise*2.4)
		var mag=2.5+absf(a)*(7.+power*24.)
		rect(480.+j*5.9,237.-mag,2.8,mag*2.,Color(c,.47+.45*power))
	for i in 101:
		var dx=243.+i*7.94
		var high=i%5==0
		var h=25 if high else 10
		rect(dx,306,1.6,h,ivory if high else Color("9d825a"))
		if i%10==0:center(dx,358,str(88+i/5),20,ivory,Latin)
	rule(243,299,794,Color(amber,.51))
	for freq in rec.STATIONS:
		var dx=243.+(freq-880)*3.97
		kite(Vector2(dx,380),6.5,SEA if absi(freq-rec.value)<=1 else amber,2)
	rect(x-1.5,284,3.,105,VERMILION)
	slab([x-7,280,x+7,280,x,294],VERMILION)
	bind(Rect2(230,282,820,112),"dial")
	for i in 2:
		var r=Rect2(153.+i*920.,302,54,54)
		var command="left" if not i else "right"
		arrow(r.get_center().x,r.get_center().y,15.,CYAN if hover==command else ivory,i*2-1)
		bind(r,command)
	var hint="信号已锁定" if lit else "将指针对准信号" if rec.warning>0 else "按住方向键连续调频"
	center(640,439,hint,18,SEA if lit else ivory)
	button(Rect2(239,531,236,48),"自动搜台","scan",not lit,false,key_name("C","LB"))
	button(Rect2(528,531,222,48),"收听","ok",lit,false,key_name("F","A"))
	button(Rect2(813,531,209,48),"放下","back",false,false,key_name("ESC","B"))

func workshop()->void:
	rect(0,0,1280,720,Color("050e1ddd"))
	draw_texture_rect(foot,Rect2(0,311,1280,409),false)
	page_title("周伯的回礼","gear")
	close_link()
	center(640,150,"给小白装一枚回路，本次出勤有效。",18,GRAY)
	for i in 2:
		var x=390.+500.*i
		var on=g.cursor==i
		var cmd="pick_%d"%i
		var r=Rect2(x-206.,184,412,349)
		var at=Vector2(x,292)
		var tint=GOLD if not i else CYAN
		halftone(at,427.,Color(tint,.31 if on else .08))
		if on or hover==cmd:
			draw_arc(at,104.,-1.12,3.52,59,tint,2.,true)
			draw_arc(at,111.,2.62,4.7,36,IVORY,1.16,true)
		var d=174. if on else 141.
		item([4,2][i],x-d*.5,292.-d*.5+wave(1.7,i)*4.,d)
		center(x,454,["守夜回路","回流电路"][i],26,tint if on else IVORY,Bold)
		center(x,495,["致命伤时恢复 36 生命，仅一次。","每次反制成功，恢复 8 生命。"][i],18,GRAY)
		bind(r,cmd)
	button(Rect2(194,567,232,49),"稍后决定","back",false,false,key_name("Esc","B"))
	button(Rect2(737,567,332,49),"安装"+["守夜回路","回流电路"][g.cursor],"ok",true,false,key_name("F","A"))

func gate_screen()->void:
	rect(0,0,1280,720,Color("030d19d0"))
	draw_texture_rect(veil,Rect2(0,0,1280,420),false)
	draw_texture_rect(foot,Rect2(0,328,1280,392),false)
	page_title("回声实验室","door")
	close_link()
	var total=Design.memories(g.v.flags)
	right(1115,87,"录音　%d / 3"%total,19,SEA if total==3 else GOLD,Bold)
	center(640,200,"进入后，闸门将封闭",30,IVORY,Bold)
	center(640,242,"找回录音能削弱回声锁，也会改变江满醒来后的对话。",18,GRAY)
	for i in 3:
		var x=303.+337.*i
		var m=Design.MEMORIES[i]
		var own=g.flag(m[0])
		if own:item(5,x-56,282.,112.)
		else:icon("tape",x,335.,73.,FAINT)
		if own:icon("ok",x+56.,365.,23.,SEA)
		center(x,424,m[1],22,IVORY,Bold)
		center(x,460,"已归档" if own else m[3],17,SEA if own else GOLD)
	if g.flag("letter") and not g.flag("delivery"):center(640,512,"留言还没交给周伯。",17,GOLD)
	button(Rect2(271,546,341,55),"进入实验室","pick_0",g.cursor==0)
	button(Rect2(665,546,341,55),"乘检修梯回旧站","pick_1",g.cursor==1)
	footer([["A / D","左右","选择"],["ENTER","A","确认"]],"留在检修道")

func fallen()->void:
	rect(0,0,1280,720,Color("1c061bb2"))
	draw_texture_rect(shade,Rect2(0,0,1040,720),false)
	var dx=-63.*(1.-arrival())
	halftone(Vector2(176.,269.),754.,Color("ff354539"))
	icon("phone",122.+dx,197.,38.,CORAL)
	meterwave(161+dx,195.,89.,29.,CORAL,19)
	lean_text(92.+dx,298.,"连接中断",66,IVORY,.141,-.062)
	stroke_line(92.,323.,377.,VERMILION,5.,-19.)
	txt(97.,381.,Design.PLACES[g.v.room][0],23.,IVORY,Bold)
	txt(97.,418.,"本轮训练可以重新开始。" if g.drill.on else "从检查点继续，物资恢复至战前状态。",17.,GRAY)
	button(Rect2(87,487,244,52),"重新接入","ok",true,false,key_name("R","A"))
	button(Rect2(355,487,218,52),"选择招式" if g.drill.on and g.drill.kind==3 else "选择训练" if g.drill.on else "返回标题","back",false,false,key_name("ESC","B"))

func coda_screen()->void:
	var clock=g.film_time
	tex("morning",CANVAS)
	draw_texture_rect(foot,Rect2(0,431,1280,289),false)
	var full=g.v.ending=="home"
	icon("sun",86,519,23.,GOLD)
	latin(108,526,"05:42",19,GOLD)
	lean_text(70,596,"第二张凳子" if full else "再下一碗",46)
	shadow_text(72,652,"窗外第一趟早班车开过七号站，照常鸣了一声笛。" if full else "他没想起回家的路。好在那盏灯，一直没灭。",20,IVORY)
	if clock>1.:button(Rect2(1021,621,187,47),"结案","ok",true,false,key_name("F","A"))
	if clock<.8:rect(0,0,1280,720,Color(BLACK,1.-clock/.8))

func results()->void:
	tex("morning",CANVAS)
	draw_texture_rect(shade,Rect2(0,0,1052,720),false)
	draw_texture_rect(foot,Rect2(0,431,1280,289),false)
	slab([0,0,643,0,493,720,0,720],Color("080f1d87"))
	var v=g.v
	var r=v.result
	icon("sun",99,85.,28.,GOLD)
	txt(126,93,"出勤结束",19,GOLD,Bold)
	lean_text(79,183,"第二张凳子" if v.ending=="home" else "再下一碗",51,IVORY,.096,-.041)
	txt(87,235,"被困者全部获救，黑色芯片已封存。",18,IVORY)
	var fields=[["blade","击破",v.kills],["pulse","反制",v.parries],["dash","连击",v.best]]
	for i in 3:
		var x=98.+i*159.
		icon(fields[i][0],x,297.,22.,CYAN)
		txt(x+19.,304,fields[i][1],16,GRAY)
		lean_text(x-9.,355,"%02d"%fields[i][2],44,IVORY,.14,-.02,Latin)
	var stats=[["clock",format_time(v.time)],["tape","%d / 3"%Design.memories(v.flags)],["sync",Design.SUPPORT[v.support][0]]]
	for i in stats.size():
		var x=99.+i*158.
		icon(stats[i][0],x,414,20.,GRAY)
		txt(x+24,421,stats[i][1],18,IVORY)
	icon("credits",100,488,25.,GOLD)
	txt(125,495,"收入 +%d　奖励 +%d"%[v.income,r.pay],17,GRAY)
	right(550,498,"%d CR"%v.credits,28,GOLD,Latin)
	button(Rect2(78,576,287,51),"保留物资，再次出勤","pick_0",g.cursor==0)
	button(Rect2(386,576,189,51),"返回标题","pick_1",g.cursor==1)
