extends CharacterBody3D
const DB=preload("res://content.tres")
const Model=preload("res://models.gd")
const U=Vector3.UP
var game
var body
var kind
var species
var hp
var top
var pace
var dmg
var is_boss=false
var size1=1.
var active=false
var dead=false
var alert=0.
var stun=0.
var wind=0.
var max_wind=.55
var cd=1.
var start
var last_pos
var attack_point
var mode=0
var flies=false
var ambush=false
var clock=0.
var dizzy=0.
var pulse=0.
var poison=0.
var chill=0.
var push=Vector3.ZERO
var drag=0.
var telegraph
var search=0.
var sidestep=1.
var asleep=false
var uid=""
var height=.57
var radius=.61
var tint=Color.WHITE
var lead=0.
var bark=0.
var resting=false
var far_model
var summoned=false
var phase=0
var resting_time=0.
var heading=Vector3.FORWARD
var reach_now=0.
var seek_time=0.
var rush=0.
var rush_speed=0.
var posture="patrol"


func init(g,id,p,key):
	game=g
	kind=id
	uid=key
	var d=DB.creatures[id]
	species=d[5]
	hp=float(d[2])
	top=hp
	pace=d[3]
	dmg=d[4]
	mode=d[7]
	flies=species in ["bat","ghost","shard","jelly"]
	ambush=mode==2
	asleep=kind in [0,1,2,8,12,18,22]
	start=p
	last_pos=p
	sidestep=1 if hash(key)%2 else -1
	clock=abs(hash(key)%100)*.061
	height=1.1 if species in ["giant","knight","mush","plant","forge","void"] else .57
	if species=="wolf": height=.77
	radius=.63
	spawn(d[5],Color(d[6]),p)

func spawn(shape,c,p):
	tint=c
	body=Model.new()
	add_child(body)
	body.critter(shape,c)
	body.scale=Vector3.ONE*size1
	if not is_boss:
		far_model=Model.new()
		add_child(far_model)
		far_model.gem(U*height,Vector3(.43,height,.53),c,5)
		far_model.finish()
		far_model.visible=false
	var hull=CollisionShape3D.new()
	var cap=CapsuleShape3D.new()
	cap.radius=.337*size1
	cap.height=maxf(1.04*size1,height*1.65)
	hull.position.y=cap.height*.5
	hull.shape=cap
	add_child(hull)
	collision_layer=2
	collision_mask=1|4
	floor_snap_length=.45
	floor_max_angle=1.04
	position=p+U*(3.9 if ambush else .05)
	telegraph=Model.new()
	# The windup points in the locked attack direction.
	for i in range(-6,6):
		var a=Vector3.BACK.rotated(U,i*.155)
		var b=Vector3.BACK.rotated(U,(i+1)*.155)
		telegraph.rod(a,b,.017,.017,Color("ff8a47"),4)
		telegraph.quad(a*.94,b*.94,b,a,Color("ff5c41"))
		if i in [-6,0,5]: telegraph.rod(a*.35,a,.009,.011,Color("ffe095"),4)
	telegraph.position.y=.18
	telegraph.finish(1.6)
	add_child(telegraph)
	telegraph.visible=false

func center(): return global_position+U*height
func title(): return DB.creatures[kind][game.opts.lang]

func damage(amount,interrupt=0.,element=""):
	if dead: return
	var player=game.player
	hp=maxf(0.,hp-amount)
	if not is_boss:
		push=player.position.direction_to(position)*minf(6.,amount*.14)
		push.y=0
		stun=maxf(stun,interrupt)
		if interrupt>.38:
			wind=0.
			rush=0.
			resting_time=.46
	if element=="frost": chill=2.8
	if element=="fire": poison=2.5
	pulse=.14
	alert=7.
	active=true
	player.hitmark=.165
	game.target=self
	game.target_time=2.6
	game.spark(center(),tint)
	game.sound("hit",position)
	if hp<=0:
		dead=true
		game.killed(self)
		queue_free()

func approach(axis,speed,dt):
	if not is_boss:
		for other in game.mobs:
			if other==self or not is_instance_valid(other) or other.dead: continue
			var d=position-other.position
			d.y=0.
			if d.length_squared()<1.54: axis+=d.normalized()*.83
		if axis.length()>.1:
			var next=position+axis.normalized()*1.15
			var blocked=not game.clear(position+U*.68,next+U*.68)
			if blocked or game.world.near_pit(next) or (game.world.depths==null and position.z>4.4 and position.z<11.6 and absf(next.x)>1.4):
				axis=axis.rotated(U,1.36*sidestep)
			if game.world.depths==null and absf(next.z-8)<3.85 and absf(next.x)>1.4:
				axis=Vector3(-sign(position.x),0,0)
	var v=axis.normalized()*speed+push
	velocity.x=move_toward(velocity.x,v.x,dt*31.)
	velocity.z=move_toward(velocity.z,v.z,dt*31.)
	push=push.move_toward(Vector3.ZERO,dt*21)
	if flies:
		velocity.y=clampf((game.world.floor_y(position.x,position.z)+1.03+.31*sin(clock*3)-position.y)*4.,-5.,5.)
	elif ambush and not active: velocity.y=0.
	else: velocity.y-=dt*19.8
	if drag>0:
		drag-=dt
		if not game.clear(center(),game.player.cam.global_position): drag=0.
		var toward=game.player.position-position
		toward.y=0.
		var tug=toward.normalized()*clampf((toward.length()-1.33)*11.,0.,22.) if drag>0. else Vector3.ZERO
		velocity.x=tug.x
		velocity.z=tug.z
	# move_and_slide uses the engine tick. Scale actual displacement too.
	var factor=.35 if game.player.slow>0 else 1.
	velocity*=factor
	move_and_slide()
	velocity/=factor
	if position.y< -2.3 or game.world.near_pit(position): position=start+U*.1
	if axis.length_squared()>.04 and wind<=0: rotation.y=lerp_angle(rotation.y,atan2(axis.x,axis.z),dt*7.)

func update_status(dt):
	clock+=dt
	cd=maxf(0.,cd-dt)
	chill=maxf(0.,chill-dt)
	pulse=maxf(0.,pulse-dt)
	stun=maxf(0.,stun-dt)
	bark-=dt
	if poison>0:
		poison-=dt
		if int(poison*3)!=int((poison+dt)*3): damage(1.5)
	telegraph.visible=wind>0.
	telegraph.scale=Vector3.ONE*maxf(.01,reach_now)
	telegraph.rotation.y=atan2(heading.x,heading.z)-rotation.y
	resting_time=maxf(0.,resting_time-dt)
	seek_time=maxf(0.,seek_time-dt)
	body.walk(clock,minf(1.,velocity.length()*.43),wind/max_wind)
	if resting_time>0:
		body.rotation.x+=.19*resting_time
		body.position.z=minf(.43,resting_time*.64)
	else: body.position.z=0.
	body.rotation.z=sin(clock*39.)*.12 if stun>0 else pulse*1.25
	body.scale=Vector3.ONE*size1*(1.-pulse*.47)

func prepare(pl,reach,delay):
	max_wind=delay
	wind=delay
	attack_point=pl.position+U*.96
	heading=position.direction_to(Vector3(pl.position.x,position.y,pl.position.z))
	rotation.y=atan2(heading.x,heading.z)
	reach_now=reach
	game.sound("wind",position,1.)
	posture="windup"

func impact(pl,element):
	var axis=pl.position-position
	var dy=axis.y
	axis.y=0.
	game.sound("axe" if is_boss else "sword",center(),1. if is_boss else -4.)
	if dy>height+.62 or dy< -1.82 or axis.length()>reach_now: return
	if axis.length()>.55 and axis.normalized().dot(heading)<.59: return
	if game.clear(center(),pl.cam.global_position): pl.hurt(dmg,self,element)

func tick(dt):
	if dead: return
	var pl=game.player
	var delta=pl.position-position
	var distance=delta.length()
	if distance>23. and not active:
		far_model.visible=true
		body.visible=false
		telegraph.visible=false
		return
	far_model.visible=false
	body.visible=true
	if distance>42.: active=false; return
	update_status(dt)
	if dead: return
	alert-=dt
	search-=dt
	var dir=delta.normalized()
	var near_fire=game.safe(pl.position)
	if search<=0.:
		search=.16
		var sense=14.7 if pl.lamp.visible else 8.4
		if asleep or ambush: sense=9.1 if pl.lamp.visible else 4.9
		var detect=(distance<sense and (basis.z.dot(dir)>-.29 or distance<7.6 or active)) or distance<pl.noise
		if not near_fire and detect and game.clear(center(),pl.cam.global_position):
			last_pos=pl.position
			seek_time=2.1
			if not active:
				game.spotted(self)
				for other in game.mobs:
					if other!=self and not other.is_boss and other.position.distance_to(position)<6.:
						other.alert=3.
						other.last_pos=pl.position
			seek_time=2.1
			alert=5.
			asleep=false
		active=alert>0. and not near_fire
		if not active and position.distance_to(start)>2.: last_pos=start
	var axis=Vector3.ZERO
	var speed=pace*(.46 if chill>0 else 1.)
	if active and stun<=0.:
		var reach=12. if mode==1 else 2.15 if species in ["wolf","knight","giant"] else 1.86
		var toward=last_pos-position
		toward.y=0
		if rush>0:
			posture="leap"
			rush=maxf(0.,rush-dt)
			axis=heading
			speed=rush_speed
			if rush<=0. or distance<1.65:
				rush=0.
				reach_now=2.
				impact(pl,"poison" if kind==7 else "")
				resting_time=.75
				cd=2.05
		elif wind>0:
			wind-=dt
			if wind<=0.:
				cd=2.24 if mode==1 else 1.62
				resting_time=.56
				if mode==1:
					var el="poison" if kind in [5,12,14] else "fire" if kind in [19,21] else "frost" if kind==16 else "enemy"
					var aim=center().direction_to(attack_point)
					game.shoot(center(),aim,el,dmg,self)
					if kind==5: game.shoot(center(),aim.rotated(U,.21*sidestep),el,dmg,self)
					game.sound("fizz",center())
				elif kind in [4,7] and reach_now>3.:
					rush=.33
					rush_speed=14.
					velocity=heading*rush_speed
					resting_time=0.
					game.sound("dash",center())
				elif kind==6:
					var web_pos=attack_point-U*.91
					game.patch(web_pos,1.55,3.3,"web")
					if distance<2.05: impact(pl,"web")
				else: impact(pl,"poison" if kind in [7,13] else "frost" if kind in [17,18] else "")
		elif resting_time>0:
			posture="recover"
		elif cd<=0 and game.clear(center(),pl.cam.global_position) and (distance<=reach or (kind in [4,6,7] and distance<5.4)):
			var leap=kind in [4,7] and distance>2.5
			prepare(pl,5.45 if leap or kind==6 else 1.25 if mode==1 else reach+.43,.94 if leap or species in ["giant","knight"] else .58 if species=="wolf" else .74)
		elif seek_time<1.6 and toward.length()<1.3:
			posture="search"
			rotation.y+=dt*sidestep*1.7
		elif (mode==1 and distance<4.4) or (cd>.51 and distance<2.35):
			posture="retreat"
			axis=-dir.rotated(U,.44*sidestep)
			speed*=.7
		elif distance>reach*.81:
			posture="pursue"
			axis=toward
		else:
			axis=dir.rotated(U,sidestep*1.3)
			speed*=.43
		if species=="slime" and is_on_floor() and distance>2.2: velocity.y=4.7
	elif stun<=0 and not asleep and not ambush:
		posture="patrol"
		wind=0.
		rush=0.
		var wander=start+Vector3(sin(clock*.52)*2.,0,cos(clock*.63)*1.54)-position
		wander.y=0
		if wander.length()>.62: axis=wander
		speed=pace*.39
	else: wind=0.
	axis.y=0
	approach(axis,speed,dt)
