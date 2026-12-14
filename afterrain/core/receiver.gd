extends RefCounted
# Frequency is stored as tenths of a MHz. Three channels are audible.
const STATIONS=[906,964,1053]
const STORIES=["station_id","letter","forecast"]
const LABELS=["中横交通台","私人留声带","城市天气台"]
var g
var value:=920
var held:=0.
var next_step:=0.
var axis:=0
var warning:=0.
var preset:=-1
var drag:=false
var noise:=0.

func open(game)->void:
	g=game
	g.change("radio")
	held=0.
	next_step=0.
	axis=0
	warning=0.
	preset=-1
	drag=false
	g.audio.tuning(true)
	tune(value)

func nearest()->int:
	var i=0
	for j in STATIONS.size():
		if abs(value-STATIONS[j])<abs(value-STATIONS[i]): i=j
	return i

func strength()->float:
	return 1.-smoothstep(0.,19.,absf(value-STATIONS[nearest()]))

func tune(n:int)->void:
	value=clampi(n,880,1080)
	warning=0.
	var channel=nearest()
	var found=absi(STATIONS[channel]-value)<=1
	if found and preset!=channel: g.snd("found",-3.)
	elif not found and value%4==0: g.snd("tick",-3.)
	preset=channel if found else -1
	g.audio.signal_mix(strength())

func mouse(x:float)->void:
	tune(880+roundi(clampf((x-243.)/794.,0.,1.)*200.))

func command(cmd:String)->void:
	match cmd:
		"back":
			g.audio.tuning(false)
			g.change("play")
		"left","right":
			axis=-1 if cmd=="left" else 1
			held=0.
			next_step=.31
			tune(value+axis)
		"scan","support","up","down":
			var dir=-1 if cmd=="down" else 1
			for j in 3:
				var idx=j if dir==1 else 2-j
				if (STATIONS[idx]-value)*dir>1:
					tune(STATIONS[idx])
					return
			tune(STATIONS[0 if dir==1 else 2])
		"ok":
			if preset<0:
				warning=2.1
				g.snd("back")
				return
			g.audio.tuning(false)
			g.snd("seal")
			g.speak(STORIES[preset])

func tick(dt:float)->void:
	warning=maxf(0.,warning-dt)
	noise+=dt
	var x:float=g.stick().x
	if absf(x)<.32:
		held=0.
		axis=0
		next_step=0.
		return
	var dir=1 if x>0 else -1
	if axis!=dir:
		held=0.
		axis=dir
		next_step=0.
	held+=dt
	next_step-=dt
	if next_step<=0.:
		tune(value+dir)
		next_step=.28 if preset>=0 else .038 if held<.83 else .019
