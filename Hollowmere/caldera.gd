extends "res://sanctum.gd"

const BASALT=Color("4a3841")
const FLAME=Color("ff632c")
var shelves=[]
var covers=[]
var sigils=[]
var flame
var guide
var bank=1
var from
var lock
var turn=0.
var move_id=0
var burn_cd=0.
var hit=false
var quake
var blood

func build():
	dice.seed=612
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://magma.gdshader")
	floor_quad(C-X*22-Z*14-U*2.47,C+X*22-Z*14-U*2.47,C+X*22+Z*14-U*2.47,C-X*22+Z*14-U*2.47,FLAME)
	finish(1.,false,1.,mat)
	island(C,7.62,24,BASALT,FLAME)
	causeway(7.62,BASALT,FLAME)
	for s in [-1,1]:
		var p=C+Vector3(7.86*s,3.27,3.97)
		var top=island(p,2.16,9,BASALT,HONEY)
		var hook=eye(top,U*2.78)
		shelves.append({"p":p,"hook":hook})
		for i in 19:
			var q=C+Vector3(s*dice.randf_range(10.6,14.4),-3.,dice.randf_range(-10.,9.8))
			var height=dice.randf_range(2.61,11.7)
			rod(q,q+U*height,.82,.66,BASALT,6)
			rod(q+U*height,q+U*(height+.15),.662,.65,FLAME,6)
		for j in 2:
			var q=C+Vector3(3.24*s,0.,-2.16 if j else 2.25)
			var post=at(q)
			for k in 7:
				var a=Z.rotated(U,k*PI/3.)*.689 if k else Vector3.ZERO
				var h=3.86-.911*a.length()+.51*cos(k*2.)
				post.rod(a-U*.26,a+U*h,.534,.465,BASALT.lightened(.016*k),6)
				post.rod(a+U*h,a+U*(h+.08),.465,.45,Color("d07643"),6)
			post.finish()
			post.solid(U*1.669,Vector3(1.92,3.38,1.87))
			covers.append(post)
		beam(self,C+X*s*8.-U*.53,FLAME,11.,4.23)
		var ring1=at(C)
		ring1.ring(Vector3.ZERO,.47,.048,HONEY,12)
		ring1.ring(Vector3.ZERO,.61,.029,HONEY,4)
		ring1.finish(1.74)
		sigils.append(ring1)
		ring1.hide()
	finish()
	flame=at(C)
	for i in 24:
		var p=(X*cos(i*2.4)+U*sin(i*2.4))*(.036*i)
		flame.rod(Vector3.ZERO,Z*(.67+.31*absf(sin(i*4.1)))+p,.061,.128 if i%3 else .037,FLAME if i>9 else HONEY,5)
	flame.finish(1.65,false,.69)
	flame.hide()
	guide=at(C)
	guide.rod(Vector3.ZERO,Z,.036,.046,HONEY,6)
	guide.finish(1.81)
	guide.hide()
	quake=at(C)
	quake.ring(U*.053,6.81,.064,FLAME,42,true)
	quake.ring(U*.055,2.3,.039,FLAME,24,true)
	quake.finish(1.71)
	quake.hide()
	blood=at(C)
	blood.ring(Vector3.ZERO,.83,.036,MINT,8)
	blood.finish(1.5)
	blood.hide()

func begin():
	if b.phase==1:
		b.position=C+Vector3(-4.8,3.63,-5.3)
		enter("approach",2.55)
		cue("Сховайся за базальтом. З уступу зачепи крило.","Take cover. Hook a wing from the high ledge.",4.)
	else:
		for a in sigils: a.hide()
		guide.hide()
		flame.hide()
		from=b.position
		enter("land",1.46)
		g.sound("roar",b.position)
		cue("Перестрибни хвіст. Після видиху бий у груди.","Jump the tail. Cut the chest after the breath.")

func on_high(i):
	var pl=g.player
	var delta=pl.position-shelves[i].p
	return pl.is_on_floor() and absf(delta.y)<.23 and flat(delta).length()<=2.22

func trigger(a,method,power):
	if mode=="bank" and method=="hook":
		if not on_high(a.id):
			cue("Потрібна опора на верхньому уступі","Brace on the upper ledge first",1.52)
			return false
		b.body.torn=a.id+1
		g.spark(a.p,HONEY)
		g.sound("clash",a.p)
		b.wound(b.top*.5)
		return true
	if mode=="open" and method=="blade" and not g.player.lamp.visible:
		g.spark(a.p,MINT)
		b.wound(clampf(power*2.15,27.,63.))
		return true
	return false

func shatter():
	# One bank falls per sweep. The second pair protects one more cycle.
	for p in covers:
		if p.visible and (move_id>4 or p.position.x*(b.body.torn-1.5)>0.):
			p.hide()
			for h in p.bodies: h.collision_layer=0
			g.spark(p.position+U*1.74,FLAME)
			g.sound("stone",p.position)
			for i in 5:
				var d=Z.rotated(U,i*2.4)
				gem(p.position+d*.86,Vector3(.5,.239,.5),BASALT,5,.31)
	finish()

func breathe_at(dest,blast):
	var p=b.body.jaw.to_global(Z*1.19)
	var fx=flame if blast else guide
	var hitwall=g.ray(p,dest)
	var end=dest if hitwall.is_empty() else hitwall.position
	var dist=p.distance_to(end)
	if dist<.04: return
	fx.position=p
	fx.visible=true
	fx.basis=Basis.looking_at(p.direction_to(end),X if absf(p.direction_to(end).y)>.98 else U,true)
	if blast:
		fx.rotate_object_local(Z,b.t*5.)
		var width=1.23+.16*dist
		fx.scale=Vector3(width,width,dist)
		var pl=g.player
		var center=pl.position+U*.9
		var point=Geometry3D.get_closest_point_to_segment(center,p,dest)
		if burn_cd<=0. and center.distance_to(point)<.46+1.39*p.distance_to(point)/maxf(.1,p.distance_to(dest)) and g.clear(p,center):
			pl.hurt(14,b,"fire")
			burn_cd=.91
	else: fx.scale=Vector3(1,1,dist)

func next_move():
	var attack=["rake","bite","tail","draw"][move_id%4]
	move_id+=1
	enter(attack,[1.41,1.64,2.03,1.67][(move_id-1)%4])
	from=b.position
	lock=g.player.position+U*.83
	hit=false
	g.sound("roar" if attack=="draw" else "danger",b.position)
	quake.visible=attack=="tail"
	if attack in ["bite","rake"]:
		var v=flat(lock-b.position).normalized()
		b.rotation.y=atan2(v.x,v.z)
		g.line(b.position+U*.22,b.position+v*(6.4 if attack=="bite" else 4.35)+U*.22,HONEY,duration*.63)

func tick(dt):
	var pl=g.player
	age+=dt
	burn_cd-=dt
	var f=clampf(age/duration,0.,1.)
	meter=0.
	var heat=.08
	var low=.21
	var snap=0.
	var rake=0.
	var lash=0.
	guide.hide()
	flame.hide()
	if mode=="approach":
		b.position=C+Vector3(-4.8*bank*(1.-f),3.63-.36*f,-5.3)
		turn=clampf((pl.position.x-b.position.x)*.18,-.98,.98)
		heat=f
		meter=f
		if f>=1.:
			lock=pl.position+U*.61
			from=b.position
			enter("pass",2.56)
			g.sound("fire",b.position,3.)
	elif mode=="pass":
		b.position=from+Z*f*5.61+X*bank*sin(f*PI)*2.65
		turn=bank*(f-.5)*1.72
		heat=1.
		low=1.
		if f>=1.:
			enter("bank",7.38)
			for i in 2:
				b.devices.append({"p":b.body.wingtip(i),"tool":"hook","id":i})
				sigils[i].show()
	elif mode=="bank":
		b.position=C+U*(3.27+.15*sin(b.t*2.1))+Z*.31
		turn=.39*sin(b.t*1.8)
		meter=1.-f
		if f>=1.:
			from=b.position
			enter("wheel",2.06)
			b.devices.clear()
			for a in sigils: a.hide()
			bank=-bank
	elif mode=="wheel":
		b.position=from.lerp(C+Vector3(-bank*4.8,3.63,-5.3),f)+U*2.9*sin(PI*f)
		b.rotation.y=TAU*bank*f
		if f>=1.:
			b.rotation.y=0.
			enter("approach",2.55)
	elif mode=="land":
		b.position=from.lerp(C-Z*1.72,f*f)
		low=f
		if f>=1.:
			g.sound("stone",b.position,4.)
			next_move()
	elif mode in ["rake","bite","tail"]:
		var a=smoothstep(.54,.86,f)
		meter=clampf(f/.61,0.,1.)
		if mode=="tail":
			lash=-TAU*a
			quake.visible=f<.8
			if not hit and f>=.676:
				shatter()
				hit=true
				g.sound("axe",C,3.)
				if flat(pl.position-C).length()<6.81 and pl.position.y<.79: pl.hurt(19,b)
		else:
			var bite=mode=="bite"
			low=1.72*a
			snap=sin(PI*a) if bite else 0.
			rake=sin(PI*a) if not bite else 0.
			b.position=from+b.basis.z*(2.14 if bite else 1.7)*sin(PI*a)
			if f>.638 and f<.808 and not hit:
				var delta=flat(pl.position-b.position)
				if delta.length()<(4.45 if bite else 3.4) and delta.normalized().dot(b.basis.z)>(.73 if bite else .02) and pl.position.y<2.73 and g.clear(b.position+U*2.,pl.position+U):
					pl.hurt(21 if bite else 15,b)
					hit=true
		if f>=1.: next_move()
	elif mode=="draw":
		if f<.64:
			lock=pl.position+U*.75
			var aim=flat(lock-b.position)
			b.rotation.y=atan2(aim.x,aim.z)
		heat=f
		turn=sin(PI*f)*.51
		meter=f
		if f>=1.:
			g.sound("fire",b.position)
			enter("blast",1.64)
	elif mode=="blast":
		low=1.15
		heat=1.
		if f>=1.:
			enter("open",5.95)
			b.immune=false
			blood.show()
			b.devices.append({"p":b.body.heart.global_position,"id":2,"tool":"blade"})
			g.sound("clash",b.position)
	elif mode=="open":
		low=.92
		turn=.86
		meter=1.-f
		heat=1.
		if f>=1.:
			b.immune=true
			b.devices.clear()
			blood.hide()
			next_move()
	accent=MINT if mode=="open" else HONEY if mode=="bank" else FLAME
	b.body.breathe(b.t,b.phase==1,turn,low,heat,snap,rake,lash)
	if mode=="bank":
		for i in 2:
			b.body.wings[i].rotation.z=(i*2-1)*(.045+.099*sin(b.t*2.13))
		b.body.skull.rotation.x=.77
	if mode=="approach": breathe_at(pl.position+U*.61,false)
	if mode=="draw": breathe_at(lock,false)
	if mode=="pass": breathe_at(lock+X*bank*(f-.5)*9.64,true)
	if mode=="blast": breathe_at(lock,true)
	if mode=="bank":
		for i in 2:
			var p=b.body.wingtip(i)
			sigils[i].position=p
			sigils[i].rotation.z=b.t
			b.devices[i].p=p
	if mode=="open":
		blood.position=b.body.heart.global_position+b.basis.z*.35
		blood.rotation.y=b.rotation.y
		b.devices[0].p=blood.position

func clue():
	match mode:
		"pass","approach","draw","blast": return g.l("Видих · сховайся за базальтом","Breath · shelter behind basalt")
		"bank":
			if on_high(0) or on_high(1): return key("guard")+g.l(" · Зачепи золоту мітку на крилі"," · Hook the gold wing joint")
			return key("guard")+g.l(" · На верхній уступ, потім за крило"," · Hook the ledge, then the wing")
		"tail": return key("jump")+g.l(" · Перестрибни хвіст"," · Jump the tail")
		"open": return g.l("Груди відкриті · бий кинджалом","Chest exposed · strike with the dagger")
		"bite": return g.l("Укус · ухилися вбік","Bite · dodge sideways")
		"rake": return g.l("Пазурі · відступи","Claws · back away")
	return g.l("Спускайся на базальт","Return to the basalt")

func close():
	for item in sigils+[blood,guide,quake,flame]: item.hide()
