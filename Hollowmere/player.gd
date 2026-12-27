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
var parry=0.
var counter=0.
var strike=0.
var recovery=0.
var charge=0.
var guarding=false
var combo=0
var combo_time=0.
var draw=false
var special=0.
var spell=0.
var dash=0.
var dodge_cd=0.
var launch=Vector3.ZERO
var grapple=0.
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
var aim=false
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
	kind=bag.weapon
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
	lamp.light_energy=1.27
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
	if bag.count(0)<4: bag.give(0,4-bag.count(0))

func drink(i):
	if sip>0 or bag.count(i)<1 or i>4: return false
	match i:
		0:
			if hp>=bag.max_hp(): return false
			hp=minf(hp+45.,bag.max_hp())
		1:
			if stamina>=100 and mp>=100: return false
			mp=minf(mp+55.,100)
			stamina=minf(stamina+55.,100)
		2:
			web=0.
			venom=0.
			cold=0.
			hp=minf(bag.max_hp(),hp+18.)
		3: fury=25.
		4: game.area(global_position,8,12,3.)
	bag.take(i)
	sip=1.12
	heal=.36
	game.sound("drink")
	return true

func hurt(amount,attacker=null,element="",force=false):
	if hp<=0 or (shield>0 and not force): return
	if absorb>0 and element!="":
		hp=minf(bag.max_hp(),hp+amount*.45)
		return
	if attacker!=null and is_instance_valid(attacker) and guarding and forward().dot(global_position.direction_to(attacker.global_position))>.05 and stamina>9:
		stamina-=10.
		if kind==3 and parry>0:
			attacker.stun=1.5
			counter=1.25
			shield=.35
			game.sound("clash")
			game.toast(game.l("Парирування · контрудар","Parry · riposte"),1.1)
			return
		amount*=.19
		game.sound("clash")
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
	var cost=16 if 6 in bag.abilities or kind==4 else 23
	if stamina<cost: return
	if air: air_dodge=true
	dash=.178
	dodge_cd=.93 if kind==4 else 1.2
	shield=maxf(shield,.245)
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
	if grapple>0:
		velocity=launch*16.
		impact_speed=0.
		if grapple<=dt: velocity.y=minf(velocity.y,1.12)
	elif dash>0:
		velocity.x=launch.x*15
		velocity.z=launch.z*15
		velocity.y-=19.8*dt
	else:
		velocity.x=move_toward(velocity.x,axis.x*speed,dt*39.)
		velocity.z=move_toward(velocity.z,axis.z*speed,dt*39.)
		velocity.y-=19.8*dt
	impact_speed=maxf(impact_speed,-velocity.y)
	move_and_slide()
	if game.world.index==0 and is_on_floor() and global_position.z> -9 and not game.world.depths.on_bridge(position):
		var id=game.world.depths.locate(position)
		if id in game.world.depths.cells and position.distance_to(game.world.depths.point(id))<2.25: last_bank=position+U*.24
	if global_position.y< -3.2 or (game.world.index==0 and game.world.near_pit(position)):
		hurt(30,null,"fall",true)
		if hp>0:
			global_position=last_bank
			dash=0.
			grapple=0.
			velocity=Vector3.ZERO
			impact_speed=0.
	if game.world.index!=0 and abs(global_position.z-8.)<3.4 and global_position.y<-.19:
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
	if kind!=0: return
	for child in view.get_node("Arms").get_children():
		if child is MeshInstance3D: child.visible=on

func hook(travel):
	if cable.active or hook_cd>0 or dash>0 or recovery>0 or stamina<16: return
	var from=cam.global_position
	var best=.949
	var pick=null
	for p in game.world.hooks:
		var a=from.direction_to(p).dot(forward())
		if a>best and p.distance_to(from)<=12. and p.distance_to(from)>1.7 and game.clear(from,p):
			best=a
			pick=p
	if not travel:
		var foe=game.under_cross(12.,.974)
		if foe!=null and from.direction_to(foe.center()).dot(forward())>best: pick=null
	if (pick==null and travel) or (air_hook and not is_on_floor()):
		game.toast(game.l("Золоті кільця в межах 12 м","Aim at a gold ring within 12 m"),1.15)
		return
	draw=false
	swinging=false
	charge=0.
	stamina-=16.
	regen=.67
	hook_cd=4.
	recovery=.48
	cable.cast(3 if travel else 1,17.*bag.power(),pick)

func attack(power):
	if recovery>0 or cable.active or windup>0 or dash>0: return
	if kind==1 and mp<8.: return
	if stamina<data[5]: return
	if kind==1 and game.channel():
		mp-=8
		recovery=.4
		strike=.4
		return
	stamina-=data[5]
	regen=.47
	combo=(combo+1)%3 if combo_time>0 else 0
	combo_time=1.05
	recovery=data[4]*(1.+power*.19 if kind>=3 else 1.)
	strike=data[4]
	var amount=data[2]*bag.power()*(1.2 if fury>0 else 1.)
	match kind:
		0:
			cable.cast(0,amount)
			return
		1,2:
			if kind==1: mp-=8.
			var typ="magic" if kind==1 else ["arrow","fire","frost"][arrow]
			if typ in ["fire","frost"]:
				if mp>=8: mp-=8
				else: typ="arrow"
			game.shoot(cam.global_position,forward(),typ,amount*(1.+power*1.48),null)
		3:
			var riposte=counter>0.
			amount*=2.17 if riposte else 1.+power*.87+(.37 if combo==2 else 0.)
			counter=0.
			game.sweep(data[3],amount,.86 if riposte else .2+power*.54,false)
		4:
			game.sweep(data[3],amount*(1.35 if combo==2 else 1.),.09,true)
		5:
			pending_hit=amount*(1.+power*.78)
			windup=.17+.123*power
			strike=0.
			heavy=power
	game.sound(["hook","spell","bow","sword","knives","axe"][kind])

func speciality():
	if special>0 or recovery>0. or stamina<20. or cable.active or dash>0: return
	if kind==4 and not game.under_cross(4.15,.56):
		game.toast(game.l("Наблизься до ворога","Move closer to a target"),1.)
		return
	charge=0.
	draw=false
	swinging=false
	recovery=.51
	special=[6.,8.,7.,6.,6.,8.][kind]
	stamina-=20.
	regen=.69
	strike=data[4]
	shake=.088
	var scale1=bag.power()
	game.sound("special")
	match kind:
		0: cable.cast(2,43.*scale1)
		1:
			game.area(position,6.8,28.*scale1,.76)
			game.patch(position,5.6,4.,"ice")
		2:
			for j in range(-2,3): game.shoot(cam.global_position,forward().rotated(U,j*.103),"fire",16.*scale1,null)
		3:
			game.area(position,3.95,39.*scale1,.71)
			parry=.34
			shield=maxf(shield,.32)
		4:
			flurry=5
			next_cut=0.
		5:
			pending_hit=47.*scale1
			windup=.38
			strike=0.
			heavy=1.
			recovery=1.15
			rupture=true

func afters(dt):
	cable.tick(dt)
	if windup>0.:
		windup-=dt
		if windup<=0:
			strike=data[4]*.82
			shake=.136
			if rupture:
				game.fracture(pending_hit)
				rupture=false
			else: game.sweep(data[3],pending_hit,.67+heavy*.39,false)
			game.sound("axe",null,-4.)
	if flurry>0:
		next_cut-=dt
		if next_cut<=0:
			next_cut=.11
			flurry-=1
			var victim=game.under_cross(4.15,.54)
			if victim!=null:
				victim.damage(11.*bag.power(),.22)
				game.line(cam.global_position-U*.21+cam.global_basis.x*(.27 if flurry%2 else -.27),victim.center(),Color("ca9df2"),.09)
				game.sound("knives",null,-4.)
			strike=data[4]
			combo+=1

func fighting(dt):
	if Input.is_action_just_pressed("slow") and 3 in bag.abilities and spell<=0:
		slow=3.
		spell=13.
		game.sound("seal")
		game.toast(game.l("Час уповільнено на 65%","Time slowed by 65%"),1.36)
	if Input.is_action_just_pressed("absorb") and 5 in bag.abilities and absorb_cd<=0:
		absorb=5.
		absorb_cd=16.
		game.sound("spell")
	if cable.active or windup>0 or dash>0 or flurry>0:
		guarding=false
		if dash>0:
			charge=0.
			draw=false
			swinging=false
		return
	var down=Input.is_action_pressed("attack")
	var alt=Input.is_action_pressed("guard")
	var right=Input.is_action_just_pressed("guard")
	guarding=alt and kind in [3,5] and stamina>3. and recovery<=0
	aim=alt and kind==2
	if right and kind==3 and guarding: parry=.222
	if right and kind==0:
		hook(false)
		return
	if right and kind==4 and dodge_cd<=0 and stamina>=16 and is_on_floor():
		var e=game.under_cross(6.5,.84)
		if e:
			var back=e.basis.z
			back.y=0
			var p=e.position-back.normalized()*(e.radius+.86)
			var floor_hit=game.ray(p+U*1.05,p-U*1.5)
			if not floor_hit.is_empty():
				var dest=floor_hit.position+U*.07
				var params=PhysicsShapeQueryParameters3D.new()
				params.shape=shell.shape
				params.transform=Transform3D(Basis.IDENTITY,dest+shell.position)
				params.collision_mask=1
				if game.clear(cam.global_position,dest+U) and game.clear(e.center(),dest+U) and get_world_3d().direct_space_state.intersect_shape(params,1).is_empty():
					position=dest
					rotation.y=atan2((dest-e.position).x,(dest-e.position).z)
					stamina-=16.
					dodge_cd=1.82
					shield=.27
					game.sound("dash")
	if Input.is_action_just_pressed("arrow") and kind==2:
		arrow=(arrow+1)%3
		game.toast(game.l(["Звичайні","Вогняні","Крижані"][arrow],["Standard","Fire","Frost"][arrow]),1.2)
	if Input.is_action_just_pressed("grapple") and 2 in bag.abilities:
		hook(true)
		return
	if Input.is_action_just_pressed("special"):
		speciality()
		return
	if kind==1 and (alt or swinging):
		if alt:
			swinging=true
			charge=minf(charge+dt,1.)
		else:
			if mp>=18 and recovery<=0:
				game.shoot(cam.global_position,forward(),"frost",(22.+28.*charge)*bag.power(),null)
				mp-=18
				recovery=.68
				strike=.46
				game.sound("spell")
			swinging=false
			charge=0.
	elif kind in [2,3,5]:
		if down and recovery<=0 and not guarding:
			draw=true
			charge=minf(1.,charge+dt*(.95 if kind==5 else 1.31))
		elif draw and (not down or guarding):
			if not guarding: attack(charge)
			charge=0.
			draw=false
	elif down and not guarding: attack(0.)

func tick(dt):
	clock+=dt
	for prop in ["sip","hook_cd","absorb_cd","shield","flash","shake","heal","cold","web","burn","venom","fury","post","recovery","strike","counter","parry","dash","dodge_cd","grapple","hitmark","combo_time","special","slow","spell","absorb","regen","hazard"]:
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
	afters(dt)
	fighting(dt)
	if Input.is_action_just_pressed("lamp"): lamp.visible=not lamp.visible
	for i in 5:
		if Input.is_action_just_pressed("slot"+str(i+1)): drink(bag.belt[i])
	view.get_node("Arms").swing(kind,clock,maxf(heavy,.63) if windup>0 else charge,1. if guarding else 0.,bob,strike/data[4],combo%2==0)
