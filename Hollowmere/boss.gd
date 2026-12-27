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
	immune=true
	latch=0.
	next_wave=2.4
	summon=5.5
	volley=0
	blizzard=0
	clear_devices()
	if region==1: position=CENTER+U*5.
	var n=3 if region in [0,3] or phase==3 else 2
	for i in n:
		var a=TAU*i/n+(.26*phase if n==3 else 0.)
		var p=CENTER+Vector3(cos(a)*6.,.09,sin(a)*7.+1.)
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
		m.rod(U*.39,U*11,.059,.042,Color("e7ccff"))
		m.rod(U*5.,Vector3(-p.x,6.,CENTER.z-p.z),.062,.03,Color("fee3ff"))
		m.rod(U*.91,Vector3(-p.x,6.,CENTER.z-p.z),.034,.064,Color("d9cefc"))
	elif region==4:
		m.rod(U*.83,U*1.22,.21,.59,Color("d3803d"))
	elif region==5:
		m.ring(U*1.33,.64,.11,Color("76caff"),12)
		m.rod(-Vector3.RIGHT*.7+U*1.33,Vector3.RIGHT*.7+U*1.33,.07,.07,Color("76caff"))
		m.rod(U*1.33,Vector3(-p.x,1.33,CENTER.z-p.z),.18,.17,Color("456274"))
	elif region==2:
		m.rod(U*1.33,Vector3(sign(p.x)*7.,6.,0.),.078,.078,c)
	elif region==0 or region==3:
		for j in 6:
			m.gem(Vector3(cos(j)*.32,1.26,sin(j)*.32),Vector3(.29,.18,.29),game.world.flora)
		m.rod(U*.1,Vector3(-p.x,.16,CENTER.z-p.z),.129,.19,Color("866341"))
	m.finish()
	var y=1.45 if region!=6 else 0.
	m.gem(U*y,Vector3(.36,.58,.39),c,6)
	m.ring(U*y,.88,.047,Color("fff2b3"),4)
	m.finish(1.66)
	devices.append({"p":p+U*y,"m":m,"id":i})

func clear_devices():
	for a in devices:
		if is_instance_valid(a.m): a.m.queue_free()
	devices.clear()

func trigger(a):
	if not a in devices: return
	if region==6 and game.player.position.y<.83:
		game.toast(game.l("Підстрибни до печатки","Jump up to the seal"))
		return
	devices.erase(a)
	a.m.queue_free()
	game.spark(a.p,game.world.aura)
	game.sound("seal",a.p)
	if region==2: game.line(a.p,center(),game.world.aura,.69)
	if region==5: game.line(a.p,center(),Color("50cafa"),1.5)
	if region==4:
		game.player.cold=0.
		game.patch(a.p-U*1.3,3.4,12.,"warm")
	if devices.is_empty():
		immune=false
		shield_mesh.visible=false
		stun=3.9 if region==1 else 1.8
		wind=0.
		if region==1: position=CENTER+U*.1
		exposed=10.
		game.toast(game.l("Захист знято · атакуй","Defences down · strike"),2.1)

func damage(amount,interrupt=0.,element=""):
	if immune:
		if region==0: amount*=.13
		else:
			game.sound("clash",position,-6)
			return
	amount*=1. if stun<=0 else 1.12
	# Preserve phase timing even with stacked equipment and a charged axe.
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
			game.patch(p,2.76,6.1,"web")
			game.shoot(center(),center().direction_to(pl.position+U),"poison",9,self)
			if volley%2==1 and game.mobs.size()<10:
				hatch(CENTER+Vector3(sin(t)*4,.1,cos(t)*4.))
		2:
			game.beam(center(),pl.position+U)
			if volley%2==0:
				game.obstacle(CENTER+Vector3(cos(t)*3.,0.,sin(t)*4.),Vector3(4.,2.7,.64),6.)
		3:
			game.patch(p,3.3,7.,"poison")
			game.patch(CENTER+Vector3(cos(t)*6.,0.,sin(t)*6.),2.4,4.,"root")
			if volley%2: game.clone(11,CENTER+Vector3(sin(t)*5.,0.,cos(t)*5.))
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

func tick(dt):
	if dead: return
	var pl=game.player
	if pl.position.z> -37.5: return
	t+=dt
	update_status(dt)
	if dead: return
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
			position=CENTER+Vector3(sin(t*.66)*12.2,7.-absf(sin(t*.66))*2.25,-cos(t*.66)*3.9)
			body.rotation.z=PI+sin(t*.66)*1.48
			rotation.y=atan2(pl.position.x-position.x,pl.position.z-position.z)
			if next_wave<=0: skill(pl)
			return
	var d=pl.position-position
	d.y=0.
	var gap=d.length()
	var dir=d.normalized()
	if stun>0: dir=Vector3.ZERO
	elif wind>0:
		wind-=dt
		dir=Vector3.ZERO
		if wind<=0:
			if absf(pl.position.y-position.y)<2. and gap<4.08 and game.clear(center(),pl.cam.global_position):
				pl.hurt(dmg,self,"frost" if region==4 else "fire" if region==5 else "")
			cd=1.55 if region!=4 else .92
	elif gap<3.46 and cd<=0:
		max_wind=.99 if region in [0,5] else .63
		wind=max_wind
		game.sound("wind",position)
	if next_wave<=0 and stun<=0: skill(pl)
	if region==3:
		rotation.y=atan2(d.x,d.z)
		dir=Vector3.ZERO
	if position.distance_to(CENTER)>13. and dir.dot(position-CENTER)>0: dir=position.direction_to(CENTER)
	approach(dir,pace*(1.+.13*phase) if gap>2.5 else 0.,dt)
