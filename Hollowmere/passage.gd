extends RefCounted
## The last nine metres have a unique crossing in each realm. The platform
## and its visible support share a transform and only exist together.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GOLD=Color("ffd680")
const BRASS=Color("a66c42")
var cover
var opened
var car
var platform
var motion=0.
var ride=0
var locked=false
var ready=false
var chapter
var lift_y=4.6
var base=Vector3(0,0,-9)

func build(d):
	chapter=d.chapter
	var a=d.w.get_ref()
	var m=d.part(base)
	cover=d.part(base)
	opened=d.part(base)
	var h=d.cells[Vector2i.ZERO].h
	var dark=a.rock.darkened(.42)
	var high=9.8 if chapter==1 else 6.2
	for s in [-1,1]:
		var p=X*2.18*s
		var q=Vector3(a.span(-18,s),0,-9)
		var toe=Vector3(2.18*s,0,-4.2)
		m.quad(p-U*9.,toe-U*9.,toe+U*high,p+U*high,a.rock)
		m.quad(toe-U*9.,q-U*9.,q+U*high,toe+U*high,dark)
		m.quad(p+U*(h+3.85),U*(h+4.16),U*high,p+U*high,dark)
		m.quad(p+U*h,p-U*9.,-U*9.,U*h,dark)
		m.floor_quad(toe,-Z*4.2,-Z*9.,q,a.floor_tint)
		for j in 6:
			var v=toe.lerp(q,j/6.)+X*s*.27
			m.gem(v+U*2.1,Vector3(.7,3.6,.9),d.tint(a.rock),6,.14)
	m.box(-Z*4.5+U*(high+.5),Vector3(25.,1.,9.),dark)
	m.box(-Z*4.42-U*9.5,Vector3(16.,1.,9.),dark)
	m.box(-Z*4.41-U*4.57,Vector3(4.37,9.1,.42),dark)
	if chapter==1:
		# The upper shaft has no exit. Walking forward during the descent
		# meets stone until the landing at the bottom is level with the car.
		m.box(-Z*4.38+U*6.36,Vector3(4.37,6.96,.33),dark)
		for j in 6:
			var q=-Z*4.19+U*3.24+X*(j-2.5)*.72
			m.rod(q,q+U*5.8,.11,.14,BRASS,6)
	m.finish(0,true,1.,d.stone)
	a.add_light(base-Z*2.+U*3.7,a.aura,8.,2.2)
	# Block the full entrance up to the vault during the trial.
	cover.solid(U*(h+1.99)-Z*.08,Vector3(4.4,4.41,.19))
	if chapter==1:
		car=d.part(base-Z*2.1+U*h)
		for j in 11:
			car.box(X*(j-5)*.385-U*.136,Vector3(.38,.27,4.19),BRASS.darkened(.35+.06*(j%2)))
		for s in [-1,1]:
			for j in 7:
				var q=X*s*1.88+Z*((j-3)*.61)
				car.rod(q-U*.17,q+U*3.44,.045,.047,BRASS)
				if j==0 or j==6: car.rod(q+U*3.37,q+U*11.,.071,.064,GOLD)
			car.rod(X*s*1.88+U*3.4+Z*2.,X*s*1.88+U*3.4-Z*2.,.12,.12,BRASS)
			cover.rod(X*s*2.+U*(h+3.2),X*(-s)*2.+U*h,.068,.079,a.aura)
		car.finish()
		platform=AnimatableBody3D.new()
		a.add_child(platform)
		platform.position=car.position
		var cs=CollisionShape3D.new()
		cs.shape=BoxShape3D.new()
		cs.shape.size=Vector3(4.35,.32,4.2)
		cs.position=-U*.16
		platform.add_child(cs)
		car.ring(U*.029,.78,.046,GOLD,10,true)
		car.finish(1.4)
	else:
		var slabs=opened if chapter in [2,5,6] else m
		for j in 14:
			var mid=-Z*((j+.5)*.3)
			var w=1.71+.14*sin(j*1.83) if slabs==opened else 2.18
			slabs.box(mid-U*.126,Vector3(w*2.,.252,.3),a.floor_tint.lerp(a.aura,.22 if chapter==2 else .048*(j%3)))
			for s in [-1,1]:
				opened.rod(mid+X*w*s+Z*.15,mid+X*w*s-Z*.15,.045,.045,a.aura)
		# Single continuous collision matches the deck and hides tile seams.
		slabs.solid(-Z*2.1-U*.15,Vector3(3.24 if slabs==opened else 4.36,.3,4.2))
		if chapter in [2,5,6]:
			var pool=d.part(base-Z*2.1-U*(.44 if chapter==5 else 4.5))
			pool.box(Vector3.ZERO,Vector3(4.35,.11,4.18),Color("ff5316") if chapter==5 else Color("14648a") if chapter==2 else Color("100c23"))
			pool.finish(1.34)
			for j in 12:
				var p=Vector3(sin(j*7.1)*1.68,1.6+1.52*sin(j*1.46),-.3-j*.28)
				cover.gem(p,Vector3(.26,.58,.27),a.aura if j%3 else a.sun,5,.29)
		if chapter in [3,4]:
			for j in 16:
				var p=X*(j-7.5)*.29-Z*.24
				var b=p+U*(3.72+.54*cos(j*1.4))
				if chapter==3:
					cover.rod(p,b,.26,.14,a.flora,6)
					cover.gem(p+U*(1.65+sin(j)),Vector3(.28,.44,.33),a.sun,6,.23)
				else:
					cover.rod(p,b,.34,.05,a.aura.lerp(a.rock,.23*(j%3)),6)
					cover.rod(b,b-U*1.36,.21,.002,Color("cdf9ff"),5)
		m.finish()
	opened.finish(1.1 if chapter==2 else 0.)
	cover.finish(1.03 if chapter!=3 else 0.)
	sync(false)

func sync(value):
	ready=value
	for pair in [[cover,not ready],[opened,ready]]:
		pair[0].visible=pair[1]
		for body in pair[0].bodies: body.collision_layer=1 if pair[1] else 0

func update(g,dt):
	if chapter!=1 or not ready: return
	var pl=g.player
	var dist=pl.position-car.position
	var aboard=absf(dist.x)<1.79 and absf(dist.z)<1.36 and absf(dist.y)<.29
	if ride==0:
		if locked and aboard: return
		if not aboard: locked=false
		if aboard and pl.is_on_floor():
			ride=1 if motion<.5 else -1
			g.sound("stone",car.position)
		elif absf(dist.z)>2.45 and absf(dist.z)<6. and absf(dist.x)<2.3:
			if pl.position.y>lift_y-.4 and motion>.99: ride=-1
			if pl.position.y<.35 and motion<.01: ride=1
		else: return
	motion=clampf(motion+ride*dt*.58,0.,1.)
	car.position.y=lift_y*(1.-smoothstep(0.,1.,motion))
	platform.position=car.position
	if motion<=0. or motion>=1.:
		ride=0
		locked=aboard
		if aboard:
			pl.last_bank=Vector3(0.,car.position.y+.19,-8.1 if motion==0. else -14.2)
			g.sound("seal",car.position)
