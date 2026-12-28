extends CharacterBody3D
const DB=preload("res://content.tres")
const Model=preload("res://models.gd")
const U=Vector3.UP
var game
var bag
var opts
var cam
var lamp
var view
var shell
var arms
var kind=0
var data
var hp=100.
var mp=100.
var stamina=100.
var shield=0.
var venom=0.
var web=0.
var burn=0.
var cold=0.
var fury=0.
var slow=0.
var absorb=0.
var flash=0.
var shake=0.
var heal=0.
var strike=0.
var recovery=0.
var combo=0
var combo_time=0.
var travel_cd=0.
var swap=0.
var marked=null
var mark_time=0.
var link_stage=0
var burst=0.
var guarding=false
var draw=false
var aim=false
var charge=0.
var hook_hint=0
var ring_target=null
var spell=0.
var dash=0.
var dodge_cd=0.
var launch=Vector3.ZERO
var grapple=0.
var flight_time=0.
var flight_lift=0.
var jump_count=0
var grace=.18
var clock=0.
var bob=0.
var steps=0.
var post=0.
var arrow=0
var impact_speed=0.
var hitmark=0.
var target=null
var noise=0.
var land=0.
var hazard=0.
var regen=0.
var timer=0.
var swinging=false
var float_platform
var last_bank=Vector3.ZERO
var cable
var hook_cd=0.
var air_dodge=false
var air_hook=false
var windup=0.
var heavy=0.
var pending_hit=0.
var flurry=0
var next_cut=0.
var rupture=false
var absorb_cd=0.
var sip=0.
var damage_dir=Vector3.ZERO

func setup(g):
	game=g
	bag=g.bag
	opts=g.opts
	kind=0
	data=DB.weapons[kind]
	collision_layer=4
	collision_mask=1
	shell=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=.34
	capsule.height=1.78
	shell.shape=capsule
	shell.position.y=.89
	add_child(shell)
	floor_snap_length=.38
	floor_max_angle=1.03
	cam=Camera3D.new()
	add_child(cam)
	cam.near=.035
	cam.fov=opts.fov
	cam.position=U*1.56
	lamp=OmniLight3D.new()
	cam.add_child(lamp)
	lamp.position=Vector3(-.15,-.22,-.31)
	lamp.light_color=Color("ffbb74")
	lamp.omni_range=7.6
	lamp.light_energy=1.75
	lamp.visible=false
	lamp.shadow_enabled=opts.shadow
	lamp.shadow_bias=.095
	lamp.shadow_normal_bias=1.6
	hp=bag.max_hp()
	# A separate near camera prevents the weapon clipping through walls.
	var holder=SubViewportContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.stretch=true
	holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
	view=SubViewport.new()
	view.transparent_bg=true
	view.own_world_3d=true
	view.size=Vector2i(1280,720)
	holder.add_child(view)
	add_child(holder)
	arms=holder
	var eye=Camera3D.new()
	view.add_child(eye)
	eye.near=.02
	eye.fov=69
	var ambient=Environment.new()
	ambient.background_mode=Environment.BG_COLOR
	ambient.background_color=Color(0,0,0,0)
	ambient.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color=Color("e4edf5")
	ambient.ambient_light_energy=.65
	eye.environment=ambient
	var light=DirectionalLight3D.new()
	view.add_child(light)
	light.rotation_degrees=Vector3(-40,29,0)
	light.light_color=Color("ffdbb2")
	light.light_energy=1.07
	outfit()
	cable=preload("res://tether.gd").new()
	g.world.add_child(cable)
	cable.setup(self)

func outfit():
	if is_instance_valid(view.get_node_or_null("Arms")):
		var obj=view.get_node("Arms")
		view.remove_child(obj)
		obj.queue_free()
	var m=Model.new()
	m.name="Arms"
	view.add_child(m)
	m.weapon(kind,bag.equipped[0]-13)
	for child in m.find_children("*","MeshInstance3D",true,false):
		child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func face(e):
	if e is InputEventMouseMotion:
		rotation.y-=e.relative.x*opts.sense*(.57 if aim else 1.)
		cam.rotation.x=clampf(cam.rotation.x-e.relative.y*opts.sense*(.57 if aim else 1.),-1.5,1.47)

func forward(): return -cam.global_basis.z

func refill():
	hp=bag.max_hp()
	stamina=100.
	mp=100.
	web=0.
	venom=0.
	cold=0.
	burn=0.
	shield=1.
	heal=.4
	if bag.count(0)<bag.flask_floor(): bag.give(0,bag.flask_floor()-bag.count(0))

func drink(i):
	if sip>0 or bag.count(i)<1 or i>4: return false
	match i:
		0:
			if hp>=bag.max_hp(): return false
			hp=minf(hp+38.,bag.max_hp())
		1:
			if stamina>=100 and mp>=100: return false
			mp=minf(mp+55.,100)
			stamina=minf(stamina+55.,100)
		2:
			burn=0.
			web=0.
			venom=0.
			cold=0.
			hp=minf(bag.max_hp(),hp+18.)
		3: fury=25.
		4: game.area(global_position,8,12,3.)
	bag.take(i)
	sip=2.15 if i==0 else 1.19
	heal=.36
	game.sound("drink")
	return true

func hurt(amount,attacker=null,element="",force=false):
	if hp<=0 or (shield>0 and not force): return
	if absorb>0 and element!="":
		hp=minf(bag.max_hp(),hp+amount*.45)
		return
	if element=="web": web=2.25
	if element=="poison": venom=3.7
	if element=="frost": cold=minf(7.,cold+2.7)
	if element=="fire": burn=2.6
	if 6 in bag.equipped: amount*=.8
	hp=maxf(0.,hp-amount)
	shield=.54
	damage_dir=global_position.direction_to(attacker.global_position) if is_instance_valid(attacker) else Vector3.ZERO
	flash=.39
	shake=.23
	game.sound("hurt")
	if hp<=0: game.die()

func jump_or_dodge(axis):
	if grapple>0: return
	if Input.is_action_just_pressed("jump") and dash<=0.:
		if grace>0 or (1 in bag.abilities and jump_count<2):
			var first=grace>0.
			jump_count=1 if first else 2
			grace=0.
			# 60% of the first jump's height, no fresh impulse on a third input.
			velocity.y=7.58 if first else 5.88
			impact_speed=0.
			game.sound("jump")
	if not Input.is_action_just_pressed("dodge") or dodge_cd>0 or windup>0: return
	var air=not is_on_floor() or velocity.y>1.
	if air and (0 not in bag.abilities or air_dodge): return
	var cost=16 if 6 in bag.abilities else 23
	if stamina<cost: return
	if air: air_dodge=true
	dash=.178
	dodge_cd=1.02
	shield=maxf(shield,.31)
	launch=axis.normalized() if axis.length()>.1 else -basis.z
	stamina-=cost
	regen=.61
	if 9 in bag.equipped and not air: game.patch(global_position,2.65,3.6,"ice")
	game.sound("dash")

func move(dt):
	var crouch=Input.is_action_pressed("crouch")
	if not crouch and shell.shape.height<1.7:
		crouch=not game.ray(global_position+U,global_position+U*1.82).is_empty()
	shell.shape.height=1.13 if crouch else 1.78
	shell.position.y=shell.shape.height*.5
	var inp=Input.get_vector("left","right","forward","back")
	var axis=basis*Vector3(inp.x,0,inp.y)
	var run=Input.is_action_pressed("run") and stamina>1.5 and not crouch and not guarding and not draw and inp.length()>.1
	var speed=7.7 if run else 4.8
	if crouch: speed=2.25
	if game.world.index==0 and is_on_floor() and game.world.depths.wading(position): speed*=.77
	if web>0 or cold>0 or guarding or draw or aim or windup>0: speed*=.59
	if run:
		stamina=maxf(0.,stamina-14.*dt)
		regen=.53
	if regen<=0: stamina=minf(100.,stamina+20.*dt)
	grace=maxf(0.,grace-dt)
	if is_on_floor() and grapple<=0.:
		air_dodge=false
		air_hook=false
		grace=.105
		jump_count=0
		if impact_speed>13.6: hurt((impact_speed-12.)*4.)
		impact_speed=0.
	jump_or_dodge(axis)
	var flying=grapple>0.
	if flying and Input.is_action_just_pressed("jump"):
		grapple=0.
		cable.pause=0.
		velocity=launch*6.+U*2.5
		flying=false
	if flying:
		# Sample a shallow arc so the capsule clears the lip of higher islands.
		var step=minf(grapple,dt)
		velocity=launch*(16.*step/dt)
		if flight_time>0. and flight_lift>0.:
			var from=grapple/flight_time
			var to=(grapple-step)/flight_time
			velocity.y+=4.*flight_lift*(to*(1.-to)-from*(1.-from))/dt
		grapple-=step
		impact_speed=0.
	elif dash>0:
		velocity.x=launch.x*15
		velocity.z=launch.z*15
		velocity.y-=19.8*dt
	else:
		var grip=12. if game.world.index in [4,6] and game.world.depths!=null and game.world.depths.slip else 39.
		velocity.x=move_toward(velocity.x,axis.x*speed,dt*grip)
		velocity.z=move_toward(velocity.z,axis.z*speed,dt*grip)
		velocity.y-=19.8*dt
	impact_speed=maxf(impact_speed,-velocity.y)
	move_and_slide()
	if flying and (grapple<=0. or is_on_wall() or is_on_ceiling()):
		grapple=0.
		cable.pause=0.
		velocity=Vector3.ZERO
		impact_speed=0.
	if game.world.depths!=null and is_on_floor() and global_position.z> -9:
		var id=game.world.depths.locate(position)
		var bank=game.world.depths.wild.footing(position)
		if bank!=null: last_bank=bank
		elif not game.world.depths.on_bridge(position) and id in game.world.depths.cells and position.distance_to(game.world.depths.point(id))<2.25: last_bank=position+U*.24
	if global_position.y< -3.2 or game.world.near_pit(position):
		hurt(30,null,"fall",true)
		if hp>0:
			global_position=last_bank
			dash=0.
			grapple=0.
			if cable.active: cable.reel()
			velocity=Vector3.ZERO
			impact_speed=0.
	if game.world.depths==null and abs(global_position.z-8.)<3.4 and global_position.y<-.19:
		if 4 in bag.abilities and game.world.index in [1,2,3,5]:
			if hazard<=0 and is_on_floor():
				game.ice_step(global_position)
				hazard=.17
		elif game.world.index==5 and hazard<=0:
			hurt(15.,null,"fire")
			hazard=.9
	var walk=axis.length()>.05 and is_on_floor()
	noise=12. if walk and run else 2. if crouch else 6. if walk else 1.5
	if walk:
		steps+=dt*speed*1.95
		if post<=0:
			post=.32 if run else .47
			game.sound("step",global_position,-9. if crouch else -2.)
	bob=lerpf(bob,.029*sin(steps) if walk and opts.bob else 0.,dt*10)
	cam.position.y=lerpf(cam.position.y,(.98 if crouch else 1.56)+bob,minf(1.,dt*16))
	cam.rotation.z=(shake*sin(clock*65.)*.15 if opts.shake else 0.)
	cam.fov=lerpf(cam.fov,opts.fov+(-24 if aim else 6 if run else 0),minf(1.,dt*11))

func set_grip(on):
	view.get_node("Arms/Left/Head").visible=on

func aim_hook(rings_only=false):
	hook_hint=0
	ring_target=null
	var origin=cam.global_position
	var foe=null if rings_only else game.under_cross(12.,.987)
	var best=.965
	if foe!=null and origin.distance_to(foe.center())<=12.:
		best=origin.direction_to(foe.center()).dot(forward())
		hook_hint=1 if cable.heavy(foe) else -1
	for p in game.world.hooks:
		var a=origin.direction_to(p).dot(forward())
		var dist=p.distance_to(origin)
		if a>best and dist<=12. and dist>2.1 and game.clear(origin,p):
			best=a
			ring_target=p
			hook_hint=2

func hook(travel):
	if cable.active or dash>0 or grapple>0: return
	aim_hook(travel)
	var pick=ring_target
	if travel and pick==null:
		game.toast(game.l("Наведися на кільце в межах 12 м","Aim at a ring within 12 m"),1.)
		return
	if pick!=null:
		if travel_cd>0 or air_hook or stamina<18.: return
		travel_cd=.78 if 2 in bag.abilities else 1.15
		stamina-=18.
	else:
		if hook_cd>0 or stamina<9.: return
		hook_cd=1.18
		stamina-=9.
	regen=.45
	cable.cast(3 if pick!=null else 1,7.*bag.power(),pick)

func link(m):
	marked=weakref(m)
	mark_time=1.32
	link_stage=1

func blade_hit(m):
	if mark_time<=0 or marked==null or marked.get_ref()!=m: return 1.
	if link_stage==1:
		link_stage=2
		mark_time=.62
		game.sound("clash",m.center(),-3.)
		return 1.67
	mark_time=0.
	link_stage=0
	game.sound("special",m.center(),-4.)
	game.spark(m.center(),Color("ffd596"))
	return 2.15

func light_pulse():
	if mp<24 or recovery>0: return
	mp-=24
	recovery=.56
	strike=.31
	burst=.35
	game.sound("spell")
	for m in game.mobs.duplicate():
		if m.dead or m.position.distance_to(position)>7.: continue
		if forward().dot(cam.global_position.direction_to(m.center()))<.52 or not game.clear(cam.global_position,m.center()): continue
		if not m.is_boss:
			m.stun=maxf(m.stun,1.75 if m.kind in [23,24,25] else 1.18)
			m.block=0.
			m.hanging=false
			m.wind=0.
			m.cd=maxf(m.cd,.55)
		elif m.region not in [1,2,3]: m.illuminate()
		game.spark(m.center(),Color("ffdb7f"))
	if is_instance_valid(game.boss) and game.boss.region in [1,2,3]:
		game.boss.illuminate()
	if game.world.depths!=null:
		if not game.world.depths.locks.hit(game,cam.global_position,forward(),6.4,"flash") and game.world.index>0:
			game.world.depths.tool(game,cam.global_position,forward(),6.4,.59,"flash")
	for field in game.fields:
		if field.type in ["web","poison"] and field.m.position.distance_to(position)<5. and field.ttl<60.: field.ttl=0.

func attack(_power=0.):
	if recovery>0 or dash>0 or swap>0: return
	if lamp.visible:
		light_pulse()
		return
	if stamina<data[5]: return
	stamina-=data[5]
	regen=.44
	combo=(combo+1)%3 if combo_time>0 else 0
	combo_time=.78
	recovery=data[4]+(.13 if combo==2 else 0.)
	strike=data[4]
	var amount=data[2]*bag.power()*(1.2 if fury>0 else 1.)
	game.sweep(data[3],amount*(1.28 if combo==2 else 1.),.075,true)
	game.sound("knives",null,-3.)

func fighting(_dt):
	if Input.is_action_just_pressed("slow") and 3 in bag.abilities and spell<=0:
		slow=3.
		spell=13.
		game.sound("seal")
		game.toast(game.l("Час уповільнено на 65%","Time slowed by 65%"),1.36)
	if Input.is_action_just_pressed("absorb") and 5 in bag.abilities and absorb_cd<=0:
		absorb=5.
		absorb_cd=16.
		game.sound("spell")
	if Input.is_action_just_pressed("lamp") and swap<=0:
		lamp.visible=not lamp.visible
		swap=.145
		strike=0.
		game.sound("clash",null,-11.)
	if Input.is_action_just_pressed("guard"): hook(false)
	if Input.is_action_just_pressed("grapple") and 2 in bag.abilities: hook(true)
	if Input.is_action_just_pressed("attack") or (not lamp.visible and Input.is_action_pressed("attack")): attack()

func tick(dt):
	clock+=dt
	for prop in ["sip","hook_cd","absorb_cd","shield","flash","shake","heal","cold","web","burn","venom","fury","post","recovery","strike","travel_cd","swap","mark_time","burst","dash","dodge_cd","hitmark","combo_time","slow","spell","absorb","regen","hazard"]:
		set(prop,maxf(0.,get(prop)-dt))
	if venom>0 or burn>0:
		timer-=dt
		if timer<=0:
			timer=1.05
			hurt(3,null,"dot")
	if hp<=0: return
	mp=minf(100.,mp+dt*(19 if 12 in bag.equipped else 10.))
	move(dt)
	if hp<=0: return
	cable.tick(dt)
	aim_hook()
	fighting(dt)
	lamp.light_energy=1.75+burst*10.
	for i in 5:
		if Input.is_action_just_pressed("slot"+str(i+1)): drink(bag.belt[i])
	view.get_node("Arms").swing(clock,bob,strike/data[4],combo%2==0,cable.active,lamp.visible,swap/.145)
