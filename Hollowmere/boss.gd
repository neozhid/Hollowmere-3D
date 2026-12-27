extends "res://foe.gd"
const CENTER=Vector3(0,0,-54)
var region
var t=0.
var devices=[]
var immune=false
var exposed=0.
var next_wave=0.
var eggs=[]
var latch=0.
var summon=0.
var volley=0
var spin=0.
var shield_mesh
var phase_cap=2
var danger=0.
var motif=""
var blizzard=0.
var warning_mesh
var arrival=Vector3.ZERO
var forge_shell=[]
var frost_tick=0.
var ring_center=Vector3.ZERO
var pull_clock=0.
var lit=0.
var pulse_ring
var ring_age=0.
var ring_speed=0.
var breath=0.
var signpost=""
var locked=0.
var warning=0.
var dive=Vector3.ZERO
var aim_point=Vector3.ZERO
var anchors=[]


func awaken(g):
	game=g
	is_boss=true
	region=g.world.index
	kind=26+region
	active=true
	size1=[2.05,2.52,1.92,2.46,1.96,2.11,1.89][region]
	hp=float([355,298,364,390,429,468,513][region])
	top=hp
	dmg=[17,13,15,11,13,20,16][region]
	pace=[2.3,3.3,2.47,0.,3.78,1.96,3.4][region]
	species=["tree","spider","giant","mush","knight","forge","void"][region]
	height=(.58 if region==1 else 1.02)*size1
	radius=.86*size1
	phase_cap=3 if region==6 else 2
	start=CENTER
	spawn(species,[Color("925837"),Color("d1549e"),Color("53ddee"),Color("e88846"),Color("8accfe"),Color("de4a1f"),Color("a367f7")][region],CENTER)
	shield_mesh=Model.new()
	add_child(shield_mesh)
	shield_mesh.gem(U*height,Vector3(1.,1.24,1.)*size1*1.16,game.world.aura,12)
	shield_mesh.finish(1.,false,.14)
	wave()

func title(): return DB.biomes[region][2+game.opts.lang]

func wave():
	phase+=1
	wind=0.
	stun=0.
	resting_time=0.
	next_wave=2.4
	warning=0.
	locked=0.
	frost_tick=0.
	pull_clock=0.
	reset_cast()
	lit=0.
	for a in anchors: a.queue_free()
	anchors.clear()
	if is_instance_valid(pulse_ring): pulse_ring.queue_free()
	pulse_ring=null
	for a in game.fields:
		if a.ttl<60 and a.type!="ice": a.ttl=0.
	if region==1 and phase>1:
		# Silk only exists until the initial fall. She hunts freely thereafter.
		clear_devices()
		immune=false
		hatch(CENTER+Vector3(-4.,.15,2.))
		hatch(CENTER+Vector3(4.,.15,-2.))
		game.toast(game.l("Полювання · спалах знищує яйця","Hunt · flash the eggs before they hatch"))
		game.sound("roar",center())
		return
	immune=true
	latch=0.
	next_wave=2.4
	summon=5.5
	volley=0
	blizzard=0
	clear_devices()
	if region==1: position=CENTER+U*5.
	elif region in [2,3]: position=CENTER+U*.2
	var n=3 if region in [0,3] or phase==3 else 2
	for i in n:
		var a=TAU*i/n+(.26*phase if n==3 else 0.)
		var p=CENTER+Vector3(cos(a)*6.,.09,sin(a)*7.+1.)
		if region==2: p.z+=(-1. if i==0 else 1.)*phase*2.1
		if region>=4 and phase>1: p=CENTER+(p-CENTER).rotated(U,phase*.68)
		if region==6: p.y=3.24+phase*.22
		build_node(p,i)
	shield_mesh.visible=region in [2,3,4,6]
	if region==5: armour()
	if region in [4,5,6]:
		position=CENTER+U*.17
		velocity=Vector3.ZERO
	game.toast(DB.biomes[region][11+game.opts.lang],5.)
	game.sound("roar",position)

func build_node(p,i):
	var m=Model.new()
	game.world.add_child(m)
	m.position=p
	var c=game.world.sun
	if region!=6:
		m.rod(-U*.31,U*.22,.79,.57,game.world.rock.lightened(.27))
		m.rod(U*.2,U*1.14,.25,.19,Color("b28c58"))
	if region==1:
		for k in 6:
			var v=Vector3.RIGHT.rotated(U,k*PI/3.)
			m.rod(v*.76,v*.28+U*1.35,.037,.017,Color("dfc4fc"),5)
		m.ring(U*1.15,.36,.05,Color("e4c6ff"),10,true)
	elif region==4:
		m.rod(U*.83,U*1.22,.21,.59,Color("d3803d"))
		for j in 5:
			var icicle=Vector3.RIGHT.rotated(U,j*TAU/5.)*.46
			m.rod(icicle+U*1.15,icicle*1.37+U*1.96,.163,.01,Color("afdbfb"),5)
	elif region==6:
		for j in 3:
			m.ring(U*(.27*j-.31),1.03+j*.19,.033,Color("ae91ef"),9,true)
			m.gem(Vector3.RIGHT.rotated(U,j*TAU/3.)*.91,Vector3(.13,.26,.13),c,5)
		m.rod(-U*(p.y-.07),-U*.43,.037,.017,Color("77ddfc"),5)
		m.ring(-U*(p.y-.07),1.06,.04,Color("77ddfc"),7,true)
	elif region==5:
		m.ring(U*1.33,.64,.11,Color("76caff"),12)
		m.rod(-Vector3.RIGHT*.7+U*1.33,Vector3.RIGHT*.7+U*1.33,.07,.07,Color("76caff"))
		m.ring(U*1.33,.39,.048,Color("cf9045"),8)
	elif region==2:
		m.ring(U*1.34,.53,.053,Color("70dbfc"),6,true)
	elif region==0 or region==3:
		for j in 6:
			m.gem(Vector3(cos(j)*.32,1.26,sin(j)*.32),Vector3(.29,.18,.29),game.world.flora)
		if region==3:
			for k in 3:
				var v=Vector3.RIGHT.rotated(U,k*2.09)*.39
				m.rod(v*.2,v+U*.95,.12,.041,game.world.flora)
	m.finish()
	var y=1.45 if region!=6 else 0.
	m.gem(U*y,Vector3(.36,.58,.39),c,6)
	m.ring(U*y,.88,.047,Color("fff2b3"),4)
	m.finish(1.66)
	var a={"p":p+U*y,"m":m,"id":i,"turns":1,"silk":null,"beam":null}
	devices.append(a)
	if region==1:
		# Each strand belongs to its own knot. The local Z axis is stretched
		# between the socket and the moving abdomen, never across the room.
		a.silk=m.at(U*y)
		for k in 3:
			var off=Vector3.RIGHT.rotated(Vector3.BACK,TAU*k/3.)*.047
			for j in 10:
				var b=off.rotated(Vector3.BACK,j*1.2)-Vector3.BACK*j*.1
				var end=off.rotated(Vector3.BACK,(j+1)*1.2)-Vector3.BACK*(j+1)*.1
				a.silk.rod(b,end,.026,.023,Color("efceff") if k==1 else Color("ad90cb"),5)
		a.silk.finish(1.12)
		tension(a)
	elif region==2:
		a.turns=1+((phase+i)%2)
		a.beam=m.at(U*y)
		a.beam.rod(Vector3.ZERO,Vector3.FORWARD*5.6,.046,.023,game.world.aura,6)
		a.beam.finish(1.62)
		orient(a)
	elif region==3:
		a.shroud=m.at(U*y)
		a.shroud.gem(Vector3.ZERO,Vector3(.68,.83,.68),Color("8444af"),9,.15)
		a.shroud.finish(1.1,false,.67)

func orient(a):
	var v=a.p.direction_to(center())
	a.beam.look_at(a.p+v.rotated(U,a.turns*.81),U)

func tension(a):
	var end=center()+Vector3(sign(a.p.x)*1.01,.16,.0)
	var delta=end-a.p
	a.silk.basis=Basis.looking_at(delta.normalized(),U)*Basis.from_scale(Vector3(1,1,delta.length()))

func illuminate():
	var pl=game.player
	lit=3.2
	if region==1:
		for egg in eggs.duplicate():
			var q=egg.p+U*.63
			if pl.cam.global_position.distance_to(q)<7. and pl.forward().dot(pl.cam.global_position.direction_to(q))>.44:
				egg.m.queue_free()
				eggs.erase(egg)
				game.spark(q,Color("ffd481"))
		if not immune and breath<=0:
			stun=.95
			wind=0.
			breath=6.
	elif region==2:
		if immune and not devices.is_empty():
			for a in devices: game.line(a.p,center(),Color("ffd389"),1.4)
		elif breath<=0:
			stun=1.36
			breath=6.
			wind=0.
	elif region==3:
		for a in devices: a.shroud.visible=false
		game.toast(game.l("Спори розсіяні · ріж вузли","Spores dispersed · cut the nodes"),1.25)

	elif region==4:
		pl.cold=0.
		blizzard=0.
	elif region==5 and not immune:
		resting_time=maxf(resting_time,.79)
	elif region==6:
		pull_clock=0.
		if motif=="rift": warning=minf(1.45,warning+.35)

func release(a):
	if not a in devices: return
	devices.erase(a)
	a.m.hide()
	a.m.queue_free()
	game.spark(a.p,game.world.aura)
	game.sound("seal",a.p)


func clear_devices():
	for a in devices:
		if is_instance_valid(a.m):
			a.m.hide()
			a.m.queue_free()
	devices.clear()

func trigger(a):
	if not a in devices: return
	if region==6 and game.player.position.y<.83:
		game.toast(game.l("Підстрибни до печатки","Jump up to the seal"))
		return
	if region==2:
		a.turns-=2 if lit>0 else 1
		if a.turns>0:
			orient(a)
			game.sound("clash",a.p)
			game.toast(game.l("Ще один поворот","One more turn"),.85)
			return
		game.line(a.p,center(),game.world.aura,.84)
	if region==3 and lit<=0:
		game.toast(game.l("Спалахи ліхтаря знімуть покрив","Flash your lantern to remove the veil"),1.5)
		return
	release(a)
	if region==5:
		game.sound("stone",a.p)
		for j in 6:
			var offset=Vector3.RIGHT.rotated(U,TAU*j/6.)*.37
			game.line(a.p+offset,center()+offset,Color("50cafa"),1.25)
		for j in forge_shell.size():
			if j%2==a.id: forge_shell[j].hide()
		game.player.burn=0.
	if region==6:
		pull_clock=0.
		game.player.stamina=minf(100.,game.player.stamina+18.)
	if region==4:
		game.player.cold=0.
		game.patch(a.p-U*1.3,3.4,22.,"warm")
		var fire=Model.new()
		add_child(fire)
		fire.top_level=true
		fire.global_position=a.p-U*1.46
		fire.rod(Vector3.ZERO,U*.66,.48,.28,Color("99634c"))
		fire.rod(U*.66,U*.88,.28,.74,Color("ea9038"))
		fire.finish()
		for i in 6:
			var spark1=Vector3.RIGHT.rotated(U,i*TAU/6.)*.4
			fire.rod(spark1+U*.83,spark1+U*(1.47+.55*sin(i)),.23,.01,Color("ffbf57"),5)
		fire.finish(1.87)
		anchors.append(fire)
	if devices.is_empty():
		immune=false
		shield_mesh.visible=false
		reset_cast()
		locked=0.
		blizzard=0.
		pull_clock=0.
		stun=3.9 if region==1 else 2.45 if region==5 else 1.8
		wind=0.
		if region==1:
			position=CENTER+U*.1
			body.rotation.z=0.
			game.sound("stone",position)
		exposed=10.
		next_wave=stun+1.6
		game.toast(game.l("Захист знято · атакуй","Defences down · strike"),2.1)

func damage(amount,interrupt=0.,element=""):
	if dead: return
	if immune:
		if region==0: amount*=.13
		else:
			game.sound("clash",position,-6)
			return
	amount*=1. if stun<=0 else 1.12
	if region==5 and lit>0.: amount*=1.14
	# Preserve phase timing across upgrades and timed finishers.
	amount=minf(amount,top*.162)
	if phase<phase_cap:
		var stop=top*(1.-float(phase)/phase_cap)
		amount=minf(amount,maxf(0,hp-stop))
	super.damage(amount,0.,element)
	if not dead and phase<phase_cap and hp<=top*(1.-float(phase)/phase_cap)+.1:
		wave()

func hatch(p):
	var a=Model.new()
	game.world.add_child(a)
	a.position=p
	a.gem(U*.57,Vector3(.42,.66,.42),Color("e4b4ff"))
	a.finish(1.1)
	eggs.append({"m":a,"p":p,"time":3.7})

func skill(pl):
	volley+=1
	next_wave=maxf(1.86,4.1-.55*phase)
	var p=pl.position
	p.y=.16
	match region:
		0:
			game.patch(p,2.22,3.,"root")
			if phase==2:
				game.patch(p+Vector3(2,0,1),2.,4.,"root")
				game.shatter()
		1:
			if immune or volley%2:
				if eggs.size()<2: hatch(CENTER+Vector3(sin(t)*5.,.16,cos(t)*5.))
				game.sound("spores",center())
				game.shoot(center(),center().direction_to(pl.position+U),"poison",9,self)
			else:
				warning=.94
				aim_point=CENTER+(p-CENTER).limit_length(9.4)
				aim_point.y=.18
				game.sound("danger",position)
				game.patch(aim_point,1.67,2.25,"web")
		2:
			game.sound("spell",center())
			var aim=pl.position+U
			game.beam(center(),aim)
			if phase>=2:
				for s in [-1,1]: game.beam(center(),center()+(aim-center()).rotated(U,.43*s))
			resting_time=1.31
		3:
			if volley%2:
				shockwave(4.6+phase*.88)
			else:
				game.sound("spores",center())
				for j in range(-phase,phase+1):
					game.shoot(center(),center().direction_to(pl.position+U).rotated(U,j*.3),"poison",8,self)
				if phase==2 and not has_minion(): game.clone(13,CENTER+Vector3(sin(t)*5.,0.,cos(t)*5.))
		4:
			if volley%2==1:
				var dir=Vector3(p.x-position.x,0,p.z-position.z).normalized()
				aim_point=CENTER+(position+dir*12.-CENTER).limit_length(10.76)
				aim_point.y=.14
				cast("charge",1.13 if phase==1 else .93,Color("96eefc"))
			else:
				aim_point=pl.position+U*.89
				blizzard=2.28 if phase==2 else 1.64
				cast("shards",.91,Color("96eefc"))
			next_wave=4.37-.38*phase
		5:
			aim_point=Vector3(p.x,.14,p.z)
			if volley%2==1: cast("hammer",1.12,Color("ffbd57"))
			else: cast("vents",1.32,Color("ff813f"))
			next_wave=5.1-phase*.45
		6:
			if volley%2==1:
				arrival=CENTER+(CENTER-p).rotated(U,.49*phase).normalized()*7.62
				arrival.y=.15
				aim_point=pl.position+U
				cast("rift",1.02,Color("dd8aff"))
			else:
				aim_point=CENTER+(p-CENTER).limit_length(8.31)
				aim_point.y=.18
				cast("pull",1.31,Color("c9a7ff"))
			next_wave=4.58-.32*phase

func armour():
	if forge_shell.is_empty():
		for j in 8:
			var m=Model.new()
			add_child(m)
			var d=Vector3.RIGHT.rotated(U,j*TAU/8.)
			var base=d*1.52+U*height
			m.rod(base-U*.96-d*.24,base+U*.72,.44,.71,Color("663232"),6)
			m.rod(base+U*.72,base+U*.98,.71,.48,Color("bf6e41"),6)
			m.finish()
			m.rod(base+d*.57-U*.36,base+d*.69+U*.58,.056,.081,Color("ff962f"),5)
			m.finish(1.67)
			forge_shell.append(m)
	for part in forge_shell: part.show()

func reset_cast():
	if is_instance_valid(warning_mesh): warning_mesh.queue_free()
	warning_mesh=null
	warning=0.
	motif=""

func cast(key,seconds,col):
	reset_cast()
	warning=seconds
	motif=key
	var m=Model.new()
	warning_mesh=m
	add_child(m)
	m.top_level=true
	m.global_transform=Transform3D.IDENTITY
	var p=Vector3(position.x,.13,position.z)
	var axis=Vector3(aim_point.x-p.x,0,aim_point.z-p.z).normalized()
	if axis.length()<.1: axis=Vector3.FORWARD
	rotation.y=atan2(axis.x,axis.z)
	body.rotation.x=-.27
	game.sound("danger",center())
	match key:
		"charge":
			var flank=axis.cross(U)*1.32
			for sign1 in [-1,1]:
				m.rod(p+flank*sign1,aim_point+flank*sign1,.049,.062,col,6)
				for j in 5:
					var a=p.lerp(aim_point,(j+1)*.18)
					m.rod(a-flank*sign1*.52-axis*.52,a,.048,.024,col,5)
		"shards","vents":
			for j in range(-phase,phase+1):
				var dir=axis.rotated(U,j*(.29 if key=="shards" else .52))
				var end=CENTER+(p+dir*18.-CENTER).limit_length(12.)+U*.15
				m.rod(p,end,.041,.066,col,5)
				if key=="vents":
					for k in [-1,1]:
						var side=p.direction_to(end).cross(U)*k*.74
						m.rod(p+side,end+side,.032,.032,col,5)
		"hammer":
			m.ring(p,1.85,.08,col,21,true)
			m.ring(p,2.28,.035,col,21,true)
		"rift":
			m.ring(arrival,1.84,.06,col,18,true)
			for j in 5:
				var d=Vector3.RIGHT.rotated(U,TAU*j/5.)
				m.rod(arrival+d*1.55,arrival+d*.98+U*2.6,.044,.023,col,5)
			m.rod(arrival+U*height,aim_point,.055,.096,col,5)
		"pull":
			m.ring(aim_point,3.45,.063,col,19,true)
			for j in 8:
				var d=Vector3.RIGHT.rotated(U,j*PI/4.)
				m.rod(aim_point+d*3.44,aim_point+d.rotated(U,.53)*.86,.032,.012,col,5)
	m.finish(1.57)

func finish_cast(pl):
	var key=motif
	reset_cast()
	match key:
		"charge":
			dive=position.direction_to(aim_point)
			dive.y=0.
			locked=maxf(.05,position.distance_to(aim_point)/17.)
			game.sound("dash",center())
		"shards":
			var dir=center().direction_to(aim_point)
			for j in range(-phase,phase+1): game.shoot(center(),dir.rotated(U,j*.29),"frost",10,self)
			game.sound("spell",center())
			resting_time=1.15
		"hammer":
			shockwave(5.6+phase*.99)
			game.sound("stone",position)
			resting_time=2.02
		"vents":
			var dir=Vector3(aim_point.x-position.x,0,aim_point.z-position.z).normalized()
			game.sound("roar",center())
			for j in range(-phase,phase+1):
				var p=Vector3(position.x,.13,position.z)
				var end=CENTER+(p+dir.rotated(U,j*.52)*18.-CENTER).limit_length(12.)+U*.15
				for k in 5:
					var h=U*(.12+.13*k)
					game.line(p+h,end+h,Color("ff8731"),.47)
				var closest=Geometry3D.get_closest_point_to_segment(pl.position,p,end)
				if pl.grapple<=0 and pl.is_on_floor() and pl.position.distance_to(closest)<.81: pl.hurt(15,self,"fire")
			resting_time=1.53
		"rift":
			position=arrival
			velocity=Vector3.ZERO
			game.sound("dash",center())
			game.beam(center(),aim_point)
			if phase==3:
				for j in [-1,1]: game.beam(center(),center()+(aim_point-center()).rotated(U,.47*j))
			resting_time=1.63
		"pull":
			pull_clock=1.55
			game.patch(aim_point,1.35,1.6,"void")
			resting_time=1.57

func warning_text():
	match motif:
		"charge": return game.l("Таран · вийди зі смуги","Charge · sidestep the lane")
		"shards": return game.l("Крижані стріли · стань між променями","Ice volley · move between rays")
		"vents": return game.l("Жар · перестрибни вогняні смуги","Vents · jump over the lanes")
		"hammer": return game.l("Молот · перестрибни кільце","Hammer · jump the ring")
		"rift": return game.l("Розлом · відійди від променя","Rift · evade the ray")
		"pull": return game.l("Вир · ривок назовні","Vortex · dash outward")
	return game.l("Стрибок · відійди від павутини","Leap · move away from the web")

func has_minion():
	for m in game.mobs:
		if m.summoned and not m.dead: return true
	return false

func shockwave(speed):
	if is_instance_valid(pulse_ring): pulse_ring.queue_free()
	ring_age=0.
	ring_speed=speed
	pulse_ring=Model.new()
	add_child(pulse_ring)
	ring_center=Vector3(position.x,.15,position.z)
	pulse_ring.top_level=true
	pulse_ring.global_transform=Transform3D(Basis.IDENTITY,ring_center)
	pulse_ring.ring(U*.016,1.,.021,game.world.sun,40,true)
	pulse_ring.ring(U*.011,.947,.01,game.world.aura,40,true)
	pulse_ring.finish(1.66)
	pulse_ring.position.y=.2
	game.sound("danger",position)

func tick_ring(dt,pl):
	if not is_instance_valid(pulse_ring): return
	ring_age+=dt
	var r=maxf(.96,(ring_age-.55)*ring_speed)
	pulse_ring.scale=Vector3(r,1.,r)
	if r>15.:
		pulse_ring.queue_free()
		pulse_ring=null
	elif ring_age>.75 and absf(Vector2(pl.position.x-ring_center.x,pl.position.z-ring_center.z).length()-r)<.41:
		if pl.is_on_floor() and pl.grapple<=0 and absf(pl.position.y-ring_center.y)<.46:
			pl.hurt(13,self,"poison" if region==3 else "fire")

func tick(dt):
	if dead: return
	var pl=game.player
	if pl.position.z> -37.5: return
	t+=dt
	update_status(dt)
	if dead: return
	lit=maxf(0.,lit-dt)
	breath-=dt
	tick_ring(dt,pl)
	if region==3:
		for a in devices: a.shroud.visible=lit<=0
	next_wave-=dt
	exposed-=dt
	blizzard-=dt
	if region==4:
		game.env.fog_density=(.046 if blizzard>0 else .019) if game.opts.fog else 0.
		if blizzard>0 and lit<=0 and immune:
			frost_tick+=dt
			if frost_tick>.72:
				frost_tick=0.
				pl.cold=maxf(pl.cold,.79)
	if region==6 and pull_clock>0:
		pull_clock-=dt
		var axis=aim_point-pl.position
		axis.y=0.
		if pl.dash<=0 and pl.grapple<=0. and pl.is_on_floor() and axis.length()<3.45:
			pl.velocity+=axis.normalized()*dt*48.
	if region>=4 and warning>0:
		warning-=dt
		body.rotation.x=-.42+.13*sin(t*9.)
		velocity=Vector3.ZERO
		if warning<=0: finish_cast(pl)
		return
	if region==4 and locked>0:
		locked-=dt
		velocity=dive*(17. if pl.slow<=0 else 5.95)
		move_and_slide()
		if position.distance_to(pl.position)<1.56 and pl.position.y<2.4:
			pl.hurt(16,self,"frost")
			locked=0.
		if locked<=0:
			velocity=Vector3.ZERO
			resting_time=1.37
		return
	if region==0 and immune: hp=minf(top*(1.-float(phase-1)/phase_cap),hp+dt*devices.size()*2.3)
	if region==1:
		for j in range(eggs.size()-1,-1,-1):
			var a=eggs[j]
			a.time-=dt
			if a.time<=0:
				a.m.queue_free()
				eggs.remove_at(j)
				game.clone(4,a.p)
		if immune:
			position=CENTER+Vector3(sin(t*.66)*2.6,5.4+sin(t*1.61)*.56,-cos(t*.66)*1.7)
			for strand in devices: tension(strand)
			body.rotation.z=PI+sin(t*.66)*.4
			rotation.y=atan2(pl.position.x-position.x,pl.position.z-position.z)
			if next_wave<=0: skill(pl)
			return
	if warning>0. and region==1:
		warning-=dt
		if warning<=0:
			dive=position.direction_to(aim_point)
			locked=minf(.62,position.distance_to(aim_point)/19.)
			game.sound("dash",position)
		return
	if locked>0 and region==1:
		locked-=dt
		velocity=dive*19.
		move_and_slide()
		if position.distance_to(pl.position)<2.32:
			pl.hurt(13,self)
			locked=0.
		if locked<=0:
			resting_time=.89
			velocity=Vector3.ZERO
		return
	var d=pl.position-position
	d.y=0.
	var gap=d.length()
	var dir=d.normalized()
	if stun>0 or resting_time>0: dir=Vector3.ZERO
	elif wind>0:
		wind-=dt
		dir=Vector3.ZERO
		if wind<=0:
			impact(pl,"frost" if region==4 else "fire" if region==5 else "")
			cd=1.84 if region!=4 else 1.34
			resting_time=.85 if region in [0,2,5] else .61
	elif next_wave<=0:
		skill(pl)
		dir=Vector3.ZERO
	elif gap<3.55 and cd<=0:
		prepare(pl,4.08,1.02 if region in [0,2,5] else .72)
		dir=Vector3.ZERO
	if region==3:
		rotation.y=atan2(d.x,d.z)
		dir=Vector3.ZERO
	if position.distance_to(CENTER)>13. and dir.dot(position-CENTER)>0: dir=position.direction_to(CENTER)
	approach(dir,pace*(1.+.13*phase) if gap>2.5 else 0.,dt)
