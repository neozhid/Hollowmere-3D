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
var block=0.
var guard_cd=0.
var breakaway=0.
var combo=0
var combo_ttl=0.
var hanging=false
var glare=0.
var jump_cd=0.
var flee_time=0.
var flee_lock=0.
var flinch=0.
const Beast=preload("res://bestiary.gd")
const VOICES=["chirp","drip","growl","chirp","knives","fizz","chirp","growl","stone","pick","spell","spores","fizz","spores","drip","clash","wind","growl","stone","fire","fizz","fizz","axe","spell","growl","clash"]
const PITCH=[.77,.65,.97,1.34,1.43,.74,.52,.69,1.3,1.46,1.31,1.25,1.6,.84,1.38,.71,1.44,1.36,.81,1.27,.57,1.18,.71,.57,.52,1.28]

func voice():
	if is_instance_valid(game.soundscape): game.soundscape.fx(VOICES[kind],center(),-1.,PITCH[kind])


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
	if kind==21: height=.45
	if kind==13: height=.62
	if kind==24: flies=true
	hanging=kind==6
	radius=.63
	spawn(d[5],Color(d[6]),p)

func spawn(shape,c,p):
	tint=c
	if shape in ["king","dragon","night"]: body=preload("res://sovereigns.gd").new()
	else: body=preload("res://guardians.gd").new() if is_boss else Beast.new()
	add_child(body)
	if is_boss: body.critter(shape,c)
	else: body.make(kind,c)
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
	position=p+U*(3.54 if hanging else .05)
	if hanging:
		var roof=game.ray(p+U*1.38,p+U*8.)
		if not roof.is_empty(): position.y=minf(p.y+4.2,roof.position.y-1.29)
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
	if not is_boss and amount>2.:
		hanging=false
		asleep=false
		last_pos=player.position
		seek_time=2.2
		flinch=.17
		var front=basis.z.dot(position.direction_to(player.position))>.18
		if block>0. and front:
			amount*=.26
			interrupt=0.
			game.sound("clash",center())
			if species=="knight":
				block=0.
				prepare(player,3.24,.52)
				cd=1.5
		elif block>0. or (resting_time>0. and species=="giant"):
			block=0.
			amount*=1.5
			game.sound("special",center(),-4.)
		combo=combo+1 if combo_ttl>0. else 1
		combo_ttl=.94
		if wind<=0. and rush<=0. and resting_time<=0. and guard_cd<=0.:
			if species in ["giant","knight"] and front:
				block=1.18 if species=="giant" else .84
				guard_cd=3.1
				posture="guard"
				game.sound("clash",center())
			elif combo>=2 and kind not in [1,12]:
				sidestep=-sidestep
				breakaway=.34
				guard_cd=1.83
				cd=.31
				combo=0
	hp=maxf(0.,hp-amount)
	if not is_boss:
		push=player.position.direction_to(position)*minf(4.,amount*.093) if block<=0. else Vector3.ZERO
		push.y=0
		stun=maxf(stun,interrupt)
		if interrupt>.38:
			block=0.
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
	game.sound("hit",null,1.)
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
			var drop=not flies and is_on_floor() and game.ray(next+U*.68,next-U*1.66).is_empty()
			if drop and kind==21 and jump_cd<=0. and not blocked and active:
				var pad=position+axis.normalized()*4.6
				if not game.ray(pad+U*1.4,pad-U*2.25).is_empty():
					velocity.y=6.14
					velocity+=axis.normalized()*6.1
					jump_cd=1.27
					drop=false
			if blocked or drop or game.world.near_pit(next):
				var choice=Vector3.ZERO
				for angle in [.82,-.82,1.48,-1.48]:
					var way=axis.normalized().rotated(U,angle*sidestep)
					var test=position+way*1.31
					if game.clear(position+U*.68,test+U*.68) and (flies or not game.ray(test+U*.68,test-U*1.54).is_empty()):
						choice=way
						break
				axis=choice
	var v=axis.normalized()*speed+push
	velocity.x=move_toward(velocity.x,v.x,dt*31.)
	velocity.z=move_toward(velocity.z,v.z,dt*31.)
	push=push.move_toward(Vector3.ZERO,dt*21)
	if flies:
		velocity.y=clampf((game.world.floor_y(position.x,position.z)+1.03+.31*sin(clock*3)-position.y)*4.,-5.,5.)
	elif hanging: velocity.y=0.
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
	if not is_boss: voice()
	posture="windup"

func impact(pl,element):
	var axis=pl.position-position
	var dy=axis.y
	axis.y=0.
	game.sound("axe" if is_boss else "sword",center(),1. if is_boss else -4.)
	if dy>height+.62 or dy< -1.82 or axis.length()>reach_now: return
	if axis.length()>.55 and axis.normalized().dot(heading)<.59: return
	if game.clear(center(),pl.cam.global_position): pl.hurt(dmg,self,element)

func reactions(dt,pl,distance):
	if kind in [11,12]:
		flee_lock=maxf(0.,flee_lock-dt)
		flee_time=maxf(0.,flee_time-dt)
		# A sundew needs space to spit. The cap retreats after its melee swing.
		if active and stun<=0. and wind<=0. and flee_lock<=0. and (distance<4.35 if kind==12 else distance<2.64 and cd>.45):
			flee_time=1.13 if kind==12 else .86
			flee_lock=2.73
			resting_time=0.
	guard_cd=maxf(0.,guard_cd-dt)
	combo_ttl=maxf(0.,combo_ttl-dt)
	breakaway=maxf(0.,breakaway-dt)
	flinch=maxf(0.,flinch-dt)
	jump_cd=maxf(0.,jump_cd-dt)
	if block>0.:
		block=maxf(0.,block-dt)
		if block<=0. and species=="giant" and distance<3.5:
			prepare(pl,3.45,.77)
		elif block<=0.: cd=0.
	if kind in [23,24,25]:
		var seen=pl.lamp.visible and distance<8. and pl.forward().dot(pl.cam.global_position.direction_to(center()))>.78 and game.clear(center(),pl.cam.global_position)
		glare=move_toward(glare,1. if seen else 0.,dt*(3. if seen else 1.7))
		if glare>.78 and guard_cd<=0. and kind!=25:
			breakaway=.6
			guard_cd=2.8
			wind=0.
			game.spark(center(),Color("bd8afc"))
	body.pose(clock,wind/max_wind,block>0.,hanging,glare>.5)
	body.position.z-=flinch*.96

func escape_direction(threat):
	var away=position-threat
	away.y=0.
	away=away.normalized() if away.length_squared()>.001 else -basis.z
	# Fan out on a blocked retreat. Do not turn straight into a wall or pit.
	for a in [.0,.66,-.66,1.23,-1.23,1.64,-1.64]:
		var dir=away.rotated(U,a*sidestep)
		var edge=position+dir*1.34
		if game.world.near_pit(edge) or not game.clear(position+U*.71,edge+U*.71): continue
		var ground=game.ray(edge+U*.72,edge-U*1.34)
		if not ground.is_empty() and absf(ground.normal.y)>.54: return dir
	flee_time=0.
	return Vector3.ZERO

func taking_turn():
	for ally in game.mobs:
		if not is_instance_valid(ally) or ally==self or ally.dead or ally.is_boss: continue
		if position.distance_squared_to(ally.position)>42.: continue
		if ally.wind>.04 and (ally.mode==1)==(mode==1) and ally.max_wind-ally.wind<.36: return false
	return true

func ground_mark(at_point,r,life,element):
	var hit=game.ray(at_point+U*.87,at_point-U*2.1)
	if not hit.is_empty() and absf(hit.normal.y)>.56:
		game.patch(hit.position+U*.04,r,life,element)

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
	if distance>42.:
		active=false
		return
	update_status(dt)
	if dead: return
	reactions(dt,pl,distance)
	alert-=dt
	search-=dt
	var dir=delta.normalized()
	var near_fire=game.safe(pl.position)
	if search<=0.:
		search=.16
		var sense=14.7 if pl.lamp.visible else 8.4
		if asleep or ambush: sense=10.1 if pl.lamp.visible else 6.9
		var detect=(distance<sense and (basis.z.dot(dir)>-.29 or distance<7.6 or active)) or distance<pl.noise
		if not near_fire and detect and game.clear(center(),pl.cam.global_position):
			last_pos=pl.position
			seek_time=2.1
			if not active:
				game.spotted(self)
				if hanging:
					hanging=false
					velocity.y=-4.
					cd=.38
					ground_mark(pl.position,1.45,2.84,"web")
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
	var speed=pace*(.46 if chill>0 else 1.)*(1.+.037*game.world.index)
	if mode!=1 and distance>3.: speed*=1.19
	if hanging and active: hanging=false
	if active and glare>.55: speed*=.59
	if active and stun<=0.:
		var reach=7. if kind==21 else 12. if mode==1 else 2.15 if species in ["wolf","knight","giant"] else 1.86
		var toward=last_pos-position
		toward.y=0
		if flee_time>0.:
			posture="retreat"
			axis=escape_direction(pl.position)
			speed=pace*1.32*(.53 if chill>0 else 1.)
		elif block>0.:
			posture="guard"
		elif breakaway>0.:
			posture="evade"
			axis=-dir.rotated(U,sidestep*(.4 if glare>.55 else 1.12))
			speed=6.85
		elif rush>0:
			posture="leap"
			rush=maxf(0.,rush-dt)
			axis=heading
			speed=rush_speed
			if rush<=0. or distance<1.65:
				rush=0.
				reach_now=2.
				impact(pl,"poison" if kind in [7,13] else "frost" if kind==17 else "fire" if kind==21 else "")
				if kind==13: ground_mark(position,1.52,3.1,"poison")
				resting_time=.75
				cd=2.05
		elif wind>0:
			wind-=dt
			if wind<=0.:
				cd=(2.18 if mode==1 else 1.48)-.056*game.world.index
				resting_time=.56
				if kind==21 and reach_now>3.:
					rush=.41
					rush_speed=14.
					velocity=heading*rush_speed+U*5.35
					resting_time=0.
					game.sound("dash",center())
				elif mode==1:
					var el="poison" if kind in [5,12,14] else "fire" if kind in [19,21] else "frost" if kind==16 else "enemy"
					var aim=center().direction_to(attack_point)
					game.shoot(center(),aim,el,dmg,self)
					if kind==5: game.shoot(center(),aim.rotated(U,.21*sidestep),el,dmg,self)
					game.sound("fizz",center())
				elif kind in [2,3,4,7,13,17,22,24] and reach_now>3.:
					rush=.33
					rush_speed=14.
					velocity=heading*rush_speed
					resting_time=0.
					game.sound("dash",center())
				elif kind==6:
					var web_pos=attack_point-U*.91
					ground_mark(web_pos,1.55,3.3,"web")
					if distance<2.05: impact(pl,"web")
				else:
					if kind in [11,13]: ground_mark(position,1.87,3.9,"poison")
					if kind in [8,18,20]: ground_mark(position+heading*1.7,1.6,1.33,"fire" if kind==20 else "frost" if kind==18 else "root")
					impact(pl,"poison" if kind in [7,13] else "frost" if kind in [15,17,18] else "fire" if kind==20 else "")
		elif resting_time>0:
			posture="recover"
		elif cd<=0 and (distance<=reach or (kind in [2,3,4,6,7,13,17,22,24] and distance<5.45)) and game.clear(center(),pl.cam.global_position) and taking_turn():
			var leap=(kind in [2,3,4,7,13,17,22,24] and distance>2.49) or (kind==21 and distance<5.84)
			var delay=.71 if leap or species in ["giant","knight"] else .48 if species=="wolf" else .62
			if kind in [23,24]: delay+=glare*.48
			prepare(pl,5.5 if leap or kind==6 else 1.25 if mode==1 else reach+.41,delay-.023*game.world.index)
		elif seek_time<1.6 and toward.length()<1.3:
			posture="search"
			rotation.y+=dt*sidestep*1.7
		elif kind in [2,7,17,24] and distance>3.3 and distance<10.:
			posture="flank"
			axis=toward.rotated(U,sidestep*(.72 if distance>5.1 else .37))
		elif (mode==1 and kind!=21 and distance<4.4) or (cd>.51 and distance<2.35):
			posture="retreat"
			axis=-dir.rotated(U,.44*sidestep)
			speed*=.7
		elif distance>reach*.81 or (kind==21 and distance>3.5):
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
	else:
		if not active or stun>.25: wind=0.
	axis.y=0
	approach(axis,speed,dt)
