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
var rain=0.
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
		if region==6: p.y=3.35+phase*.27
		build_node(p,i)
	shield_mesh.visible=region in [2,3,4,5,6]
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
	if region==5: game.line(a.p,center(),Color("50cafa"),1.5)
	if region==4:
		game.player.cold=0.
		game.patch(a.p-U*1.3,3.4,12.,"warm")
	if devices.is_empty():
		immune=false
		shield_mesh.visible=false
		stun=3.9 if region==1 else 1.8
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
			game.patch(p,3.46,8.,"frost")
			if volley%2==1:
				blizzard=3.
				game.clone(15,CENTER+Vector3(cos(t)*5.,0.,sin(t)*5.))
		5:
			var a=volley*2.36
			game.patch(CENTER+Vector3(cos(a),0,sin(a))*(8.-minf(volley*.34,5.)),2.4+phase*.43,26.,"fire")
			if phase==2: game.patch(p,2.,2.7,"fire")
		6:
			if phase==1 or phase==3:
				game.patch(p,3.,4.,"void")
				pl.velocity.y=6.5
			if phase>=2:
				position=CENTER+Vector3(sin(t)*6.,.2,cos(t)*6.)
				game.obstacle(CENTER+Vector3(cos(t)*4.,0.,sin(t)*4.),Vector3(2.6,1.31,2.6),7.)
			if phase==3: game.beam(center(),pl.position+U)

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
	elif ring_age>.75 and absf(Vector2(pl.position.x-position.x,pl.position.z-position.z).length()-r)<.41:
		if pl.is_on_floor() and pl.grapple<=0 and absf(pl.position.y-position.y)<.46:
			pl.hurt(13,self,"poison" if region==3 else "")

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
		game.env.fog_density=.084 if blizzard>0 else (.025 if game.opts.fog else 0.)
		if immune: pl.cold=minf(4.,pl.cold+dt*1.15)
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
