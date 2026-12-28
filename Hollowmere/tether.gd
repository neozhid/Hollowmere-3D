extends Node3D
## One swept hook head. Paying out, attaching and reeling are mutually exclusive.
const Model=preload("res://models.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var pl
var g
var head
var mode=0
var force=0.
var start
var dir
var aim
var span=14.
var along=0.
var retract=false
var anchor=false
var device_span=0.
var pause=0.
var clock=0.
var struck=false
var chain=[]
var active=false

func setup(hero):
	pl=hero
	g=hero.game
	head=Model.new()
	add_child(head)
	var steel=Color("b3e9ed")
	var gold=Color("da9248")
	head.rod(Z*.4,-Z*.22,.082,.079,gold)
	for i in 3:
		var d=X.rotated(Z,i*TAU/3.)
		var a=-Z*.18
		for j in 7:
			var ang=(j+1.)*.48
			var b=d*(.212-.201*cos(ang))-Z*(.18+.32*sin(ang))
			head.rod(a,b,.071-j*.006,.069-j*.006,steel)
			a=b
		head.rod(a,a-d*.108+Z*.134,.039,0.,gold,5)
	head.finish()
	head.gem(-Z*.29,Vector3(.127,.127,.19),Color("7bffde"))
	head.finish(1.66)
	var link=Model.new()
	add_child(link)
	for j in 8:
		var a=j*TAU/8.
		var b=(j+1)*TAU/8.
		link.rod(Vector3(.054*cos(a),.0,.104*sin(a)),Vector3(.054*cos(b),.0,.104*sin(b)),.017,.017,Color("c29b6e"),4)
	link.finish()
	for i in 40:
		var obj=link if i==0 else link.duplicate()
		if i!=0: add_child(obj)
		chain.append(obj)
	visible=false

func grip():
	return pl.cam.global_position+pl.cam.global_basis*Vector3(-.27,-.19,-.56)

func cast(which,power,point=null):
	mode=which
	force=power
	start=pl.cam.global_position
	dir=pl.forward()
	anchor=point!=null
	span=12.
	device_span=0.
	if anchor:
		aim=point
		span=minf(span,start.distance_to(point))
		dir=start.direction_to(point)
	else:
		var foe=g.under_cross(span,.987)
		var device=g.device(start,dir,span-.8,.989)
		if device!=null and (foe==null or dir.dot(start.direction_to(device.p))>=dir.dot(start.direction_to(foe.center()))-.012):
			# A precise shot at a visible mechanism threads past nearby summons.
			if dir.dot(start.direction_to(device.p))>.996:
				device_span=start.distance_to(device.p)
			dir=start.direction_to(device.p)
		elif foe!=null and start.distance_to(foe.center())<=span: dir=start.direction_to(foe.center())
		aim=start+dir*span
	along=0.
	retract=false
	pause=0.
	clock=0.
	struck=false
	active=true
	head.position=start
	visible=true
	g.sound("hook")
	pl.set_grip(false)

func heavy(m):
	return m.is_boss or m.species in ["knight","giant","forge","mush","plant"] or m.kind==22

func contact(m):
	struck=true
	retract=true
	pause=.092
	var big=heavy(m)
	m.damage(force,.0 if big else .46)
	if m.dead: return
	pl.link(m)
	if big:
		# Pull to melee reach, not into the enemy collider or its feet.
		var delta=m.position-pl.position
		var back=Vector3(delta.x,0,delta.z)
		if back.length()>1.8:
			var dest=m.position-back.normalized()*maxf(1.5,m.radius+.81)
			dest.y=maxf(pl.position.y,dest.y+.14)
			fly(dest)
	else: pull(m)
	g.sound("clash",m.center(),-3.)

func pull(m):
	m.drag=.61
	m.stun=maxf(m.stun,.84)
	m.wind=0.
	m.push=Vector3.ZERO

func latch(p):
	if not pl.is_on_floor() and pl.air_hook: return
	var d=pl.cam.global_position.distance_to(p)
	if d<2.1 or d>12.15 or not g.clear(pl.cam.global_position,p): return
	# Rings sit above a stable landing. Aim for the ground beneath the
	# ring with enough lift to clear the edge, including on uphill paths.
	fly(p-U*2.04)

func fly(dest):
	if pl.air_hook or pl.dash>0.: return
	var distance=dest.distance_to(pl.position)
	if distance<.25 or distance>13.: return
	var lift=clampf(.91+(dest.y-pl.position.y)*.34,.82,2.1) if anchor else 0.
	var prev=pl.position+U*1.28
	for k in range(1,6):
		var t=k*.2
		var q=pl.position.lerp(dest,t)+U*(1.28+4.*lift*t*(1.-t))
		if not g.clear(prev,q): return
		prev=q
	struck=true
	pl.air_hook=true
	pl.launch=pl.position.direction_to(dest)
	pl.grapple=distance/16.
	pl.flight_time=pl.grapple
	pl.flight_lift=lift
	pl.dodge_cd=maxf(pl.dodge_cd,.18)
	pl.grace=0.
	pl.velocity=Vector3.ZERO
	pl.impact_speed=0.
	retract=true
	pause=pl.grapple
	g.sound("dash")

func reel():
	active=false
	visible=false
	if not struck: pl.hook_cd=maxf(pl.hook_cd,.39)
	pl.set_grip(true)

func tick(dt):
	if not active: return
	clock+=dt
	var a=head.position
	if pause>0:
		pause-=dt
	elif retract:
		head.position=a.move_toward(grip(),dt*33.)
		if head.position.distance_to(grip())<.35:
			reel()
			return
	else:
		along=minf(span,along+dt*30.)
		var b=start+dir*along
		var wall=g.ray(a,b)
		if not wall.is_empty():
			b=wall.position
			retract=true
			g.spark(b,Color("e5bc6a"))
		head.position=b
		if not anchor:
			if g.strike_node(a,dir,a.distance_to(b),.955,"hook"):
				struck=true
				retract=true
			elif along>device_span:
				for m in g.mobs.duplicate():
					if not is_instance_valid(m) or m.dead or (m.is_boss and m.region in [3,5,6]) or start.distance_to(m.center())>span+m.radius: continue
					var near=Geometry3D.get_closest_point_to_segment(m.center(),a,b)
					var u=m.center()+U*clampf(near.y-m.center().y,-m.height*.76,m.height*.84)
					if near.distance_to(u)<m.radius+.18 and g.clear(start,u):
						contact(m)
						break
		if along>=span:
			if anchor and not retract: latch(aim)
			retract=true
	var end=head.position
	var delta=end-grip()
	if delta.length()<.03: return
	var basis1=Basis.looking_at(-delta.normalized(),U if absf(delta.normalized().y)<.99 else X)
	head.basis=basis1*Basis(U,PI)*Basis(Z,clock*9.)
	var count=clampi(ceili(delta.length()/.34),1,chain.size())
	for j in chain.size():
		var link=chain[j]
		link.visible=j<count
		if j<count:
			link.position=grip().lerp(end,(j+.5)/count)
			link.basis=basis1*Basis(Z,PI*.5*(j%2)+clock*2.)*Basis.from_scale(Vector3(1.,1.,maxf(.21,delta.length()/count/.158)))

