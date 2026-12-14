extends RefCounted

# The laboratory boss can disconnect from damage, never from the clock.
# Each arc fixes its landing at charge time and never follows the player.
var arena
var boss
var pending:=false
var linked:=false
var count:=0
var charge:=0.
var phase_time:=0.
var starts:=0
var strikes:Array=[]
var center:=10.50
var unbound:=false
var last_x:=0.

func _init(world):
	arena=world

func enter(unit)->void:
	boss=unit
	pending=true
	linked=true
	charge=2.21
	arena.invulnerable=maxf(.78,arena.invulnerable)
	unit.state="link"
	unit.boss.rig.history_clear()
	unit.parried=false
	unit.timer=0.
	unit.exposed=0.
	unit.stun=0.
	unit.flash=0.
	unit.transforming=true
	unit.recoil=0.
	unit.view.fade(.82)
	last_x=unit.pos.x
	unit.visual(.01667)

func connect_anchors()->void:
	pending=false
	arena.bolts.clear()
	var anchors=[4.62,16.38]
	if arena.g.archive.prefs.difficulty==2: anchors.insert(1,10.50)
	count=anchors.size()
	for x in anchors:
		arena.spawn("node",x,Vector2(x,x))
		arena.fx("phase",Vector3(x,.96,3.3),1,.71)
	arena.g.snd("shift")
	arena.g.snd("wings",-1.)
	if arena.g.District.memories(arena.data.flags)>0:
		arena.g.note("已用录音校准频率　·　回声锁耐久降低",2.48)

func sever(e)->void:
	count-=1
	arena.g.snd("crash",-2.)
	arena.fx("shatter",e.pos+Vector3.UP,1,1.14)
	arena.fill(22.)
	arena.s.rumble=maxf(arena.s.rumble,.54)
	arena.popup("断开",e.pos+Vector3.UP*1.66,Color("95fff0"),1.)
	arena.time_stop=.058
	if count>0: return
	linked=false
	unbound=true
	charge=3.1
	strikes.clear()
	boss.transforming=false
	boss.view.fade(1.)
	boss.pos=Vector3(boss.pos.x,.07,boss.pos.z)
	boss.interrupt(.83)
	boss.exposed=.96
	boss.count=0
	boss.boss.invuln_stagger=2.36
	boss.boss.retreat_cd=.0
	boss.boss.pressure=55.
	arena.g.snd("cascade",-2.)
	arena.fx("super",boss.pos+Vector3.UP*1.2,1,1.3)
	arena.g.note("回声锁已全部断开　·　螳螂失衡",2.20)

func tick(dt:float)->void:
	if boss==null or boss.dead: return
	if pending: connect_anchors()
	phase_time+=dt
	if linked:
		var ratio=smoothstep(0.,1.13,phase_time)
		boss.pos=Vector3(lerpf(last_x,center,ratio),ratio*(.85+.092*sin(phase_time*3.1)),boss.pos.z)
		boss.face=1 if arena.hero.position.x>boss.pos.x else -1
		boss.age+=dt
		boss.visual(dt)
	charge-=dt
	if charge<=0.:
		var diff:int=arena.g.archive.prefs.difficulty
		var delay:float=[1.54,1.16,.94][diff] if linked else [1.44,1.05,.89][diff]
		var p:float=arena.hero.position.x
		strikes.append([p,delay,delay,false])
		if linked and starts%2==1 and diff>0:
			var side=2.32 if p<center else -2.32
			strikes.append([p+side,delay+.32,delay+.32,false])
		arena.g.snd("coil",-3.)
		starts+=1
		charge=[3.5,2.55,2.06][diff] if linked else [6.24,4.8,3.6][diff]
	for i in range(strikes.size()-1,-1,-1):
		var column=strikes[i]
		column[1]-=dt
		if column[1]<=0. and not column[3]:
			column[3]=true
			var at:Vector3=Vector3(column[0],.42,arena.s.LANE)
			arena.s.rumble=maxf(arena.s.rumble,.69)
			arena.g.snd("beam",-2.)
			arena.fx("splinters",at,1,1.)
			if absf(arena.hero.position.x-column[0])<.91:
				arena.damage(15,-1 if arena.hero.position.x<center else 1)
		if column[1]<-.33: strikes.remove_at(i)
