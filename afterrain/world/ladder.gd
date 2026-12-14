extends "res://afterrain/world/ritsu.gd"

# Opposing feet and hands stay anchored to their rungs through reversals.
const STEP=.233
var palms:=[Vector3.ZERO,Vector3.ZERO]
var soles:=[Vector3.ZERO,Vector3.ZERO]

func mount(s)->void:
	name="Rungs"
	uniformed=true
	attach(s.hero,s.art.tex("fieldkit"),UNIT,0.)
	bind_depth(true)

func hold(y:float)->void:
	var a=y/(STEP*2.)
	var w=sin(a*TAU)
	var emerge=smoothstep(.89,1.46,y)
	var lean=Vector3(7.*w,-163.+6.*cos(a*TAU*2.)+9.*sin(emerge*PI),.0)
	var back=lean+Vector3(-3.*w,-91.+9.*sin(emerge*PI),-15.-27.*sin(emerge*PI))
	joint("body",lean,back+Vector3(-w*1.8,-6.,.0))
	for j in 2:
		var n=str(j)
		var k=j*2.-1.
		var cycle=a+j*.5
		var t=fposmod(cycle,1.)
		var plant=.13+(floorf(cycle)-.5*j)*2.*STEP
		var moving=smoothstep(.508,.984,t)
		var sole_y=clampf(plant+2.*STEP*moving,.0,1.46)
		sole_y=lerpf(sole_y,1.46,smoothstep(1.33,1.46,y))
		var foot=Vector3(k*36.,(y-sole_y)/UNIT-29.,-27.+sin(PI*moving)*32.)
		var hip=lean+Vector3(k*18.,.0,.0)
		var knee=solve(hip,foot,Vector3(.38*k,.0,-1.),79.,82.)
		leg_depth(n,hip,knee,foot,foot+Vector3(k*2.,28.,-14.))
		soles[j]=world_at(foot+Vector3.DOWN*29.)
		var reach_t=fposmod(cycle+.5,1.)
		var aim=.13+6.*STEP+(floorf(cycle+.5)-.5*j-.5)*STEP*2.
		aim+=STEP*2.*smoothstep(.45,.96,reach_t)
		aim=minf(aim,2.29)
		var shoulder=back+Vector3(k*32.,13.,8.)
		var palm=Vector3(k*54.,(y-aim)/UNIT,-28.-sin(reach_t*PI)*7.)
		palm=palm.lerp(shoulder+Vector3(k*13.,97.,-4.),smoothstep(1.22,1.46,y))
		var elbow=solve(shoulder,palm,Vector3(k,.32,.61),47.,58.)
		arm_depth(n,shoulder,elbow,palm)
		palms[j]=world_at(palm)
	finish()
