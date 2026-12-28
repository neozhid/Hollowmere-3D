extends "res://sculpt.gd"
# One arena controller per boss. Local coordinates are world coordinates.
const C=Vector3(0,0,-54)
const GOLD=Color("ffd074")
const MINT=Color("79ffce")
const RED=Color("ff7353")
const PINK=Color("ff89cc")
const ICE=Color("90faff")
var b
var g
var cast=""
var left=0.
var duration=0.
var mark
var origin
var end
var active=-1
var charge=0.
var facet
var ray_start
var shield_target
var aligned=false
var pulse
var route_index=-1
var trail=[]
var facets=[]

func close():
	if is_instance_valid(mark): mark.queue_free()
	if is_instance_valid(facet): facet.queue_free()
	if is_instance_valid(ray_start): ray_start.queue_free()
	mark=null
	facet=null
	ray_start=null
	cast=""
	left=0.
	active=-1
	charge=0.
	aligned=false
	pulse=null
	trail.clear()
	facets.clear()
	route_index=-1

func begin():
	close()
	b.body.rotation=Vector3.ZERO
	b.next_wave=1.38
	match b.region:
		0:
			b.immune=b.phase==2
			if b.immune: thickets()
		1:
			b.immune=b.phase==1
			if b.immune:
				b.position=C+U*6.
				thread()
			else:
				b.position.y=.17
				b.hatch(C+Vector3(-4,.1,1.5))
				b.hatch(C+Vector3(4,.1,-1.5))
		2:
			b.position=C+U*.27
			b.shield_mesh.show()
			prisms()
	g.toast(clue(),2.8)

func clue():
	var key=g.controls.label("guard")+" · "
	if b.stun>0 or b.resting_time>.14: return g.l("Захист ослаб · атакуй кинджалом","Defence down · strike with the dagger")
	match b.region:
		0:
			if cast=="roots":
				if b.immune and active>=0: return g.l("Коріння спіймає руку · ухились!","Roots will trap the arm · dodge!")
				return g.l("Вийди із золотої смуги","Step outside the golden trail")
			if b.immune: return g.l("Стань у сплетіння і вимани удар","Stand in a root knot to bait a blow")
			return g.l("Стеж за корінням під ногами","Watch the roots underfoot")
		1:
			if b.immune:
				if cast=="drop": return key+g.l("Зірви золоту нитку зараз!","Tear the gold strand now!")
				if cast=="rise": return g.l("Остерігайся павутини","Stay clear of the web")
				return g.l("Стеж за тремтінням ниток","Watch for a vibrating thread")
			if cast=="leap": return g.l("Стрибок · ухились убік","Pounce · sidestep")
			if b.phase==2: return g.l("Спалах ліхтаря оглушує · обійди з боку","Flash to stun her · flank the carapace")
		2:
			if b.immune:
				if route_index>=0: return g.l("Відбиття · стеж за променем","Reflection · follow the beam")
				if aligned:
					return g.l("Дочекайся пострілу Хранителя","Wait for the Keeper’s shot") if b.phase==2 else g.l("Щит поглинає світло","Light is overloading the shield")
				if b.phase==2 and b.devices[0].turns>0: return key+g.l("Спрямуй промінь I на призму II","Aim beam I at prism II")
				return key+g.l("Поверни промінь до золотої грані","Turn the beam toward the gold facet")
			if cast=="burst": return g.l("Промені · вийди з лінії вогню","Rays · leave the line of fire")
	if b.wind>0: return g.l("Замах · ухились убік","Windup · sidestep")
	return g.l("Атакуй боса","Attack the guardian")

func illuminate():
	if b.region==1:
		for egg in b.eggs.duplicate():
			var q=egg.p+U*.63
			var eye=g.cam.global_position
			if eye.distance_to(q)<7. and g.player.forward().dot(eye.direction_to(q))>.44 and g.clear(eye,q):
				egg.m.queue_free()
				b.eggs.erase(egg)
				g.spark(q,GOLD)
	if b.region==2 and b.immune:
		for a in b.devices: g.line(a.p,a.goal,GOLD,1.3)
	if b.region in [1,2] and not b.immune and b.breath<=0 and g.player.position.distance_to(b.center())<7.:
		b.stun=maxf(b.stun,1.4)
		b.wind=0.
		b.breath=6.
		if cast!="": cancel()

func cancel():
	if is_instance_valid(mark): mark.queue_free()
	mark=null
	cast=""
	left=0.
	b.velocity=Vector3.ZERO

func start_cast(kind,time):
	cancel()
	cast=kind
	duration=time
	left=time
	mark=at(Vector3.ZERO)
	origin=b.position
	end=C+(g.player.position-C).limit_length(11.4)
	end.y=.19
	b.rotation.y=atan2(end.x-origin.x,end.z-origin.z)
	g.sound("danger",b.center(),-2.)

func tick(dt):
	if b.region==1: brood(dt)
	if b.region==2 and b.immune: light(dt)
	if cast!="":
		left-=dt
		match cast:
			"roots": roots()
			"drop","rise","leap": pounce()
			"burst":
				if left<=0.:
					g.beam(b.center(),end+U*.86)
					if b.phase==2:
						for s in [-1,1]: g.beam(b.center(),b.center()+(end+U*.86-b.center()).rotated(U,s*.4))
					cancel()
					b.resting_time=1.51 if not b.immune else 0.
					b.next_wave=2.83
		return
	if b.region==1 and b.immune:
		b.position=C+Vector3(sin(b.t)*1.8,6.+.32*sin(b.t*2.),cos(b.t)*1.7)
		b.body.rotation.z=PI
		b.rotation.y=atan2(g.player.position.x-b.position.x,g.player.position.z-b.position.z)
		tension()
		if b.next_wave<=0: dive()
		return
	if b.stun>0 or b.resting_time>0:
		if b.region==1 and b.phase==1: b.body.rotation.z=2.18+.22*sin(b.t*8.)
		return
	if b.region==0 and b.phase==2 and not b.immune:
		b.immune=true
		thickets()
	if b.region==1 and b.phase==1:
		b.immune=true
		thread()
		start_cast("rise",1.15)
		return
	var dir=g.player.position-b.position
	dir.y=0.
	var gap=dir.length()
	if b.wind>0:
		b.wind-=dt
		if b.wind<=0:
			b.impact(g.player,"")
			b.cd=2.2
			b.resting_time=1.02
		return
	if b.region==2 and b.immune and b.phase==2: return
	if b.next_wave<=0:
		b.volley+=1
		match b.region:
			0: begin_roots()
			1: dive()
			2:
				start_cast("burst",.67)
				mark.rod(b.center(),end+U*.86,.029,.056,RED)
				mark.finish(1.4)
		return
	if b.region==2 and b.immune: return
	if gap<3.2 and b.cd<=0 and not b.immune and b.region!=0:
		b.prepare(g.player,3.84,.79)
		return
	if b.position.distance_to(C)>11.7 and dir.dot(b.position-C)>0: dir=C-b.position
	b.approach(dir.normalized(),b.pace if gap>2.23 else 0.,dt)

func thickets():
	for i in 3:
		var p=C+Z.rotated(U,i*TAU/3.)*5.8+U*.18
		var m=at(p)
		for j in 11:
			var v=X.rotated(U,TAU*j/11.)
			m.rod(v*1.63-U*.28,v*1.16+U*.63,.19,.091,Color("975634"))
			m.rod(v*1.16+U*.63,v*.96+U*.96,.107,.007,Color("ffd385"))
		m.finish()
		m.ring(Vector3.ZERO,1.46,.045,MINT,18,true)
		m.ring(U*.047,.84,.035,GOLD,6,true)
		m.finish(1.45)
		b.devices.append({"p":p,"m":m,"id":i,"passive":true})

func begin_roots():
	start_cast("roots",1.37)
	active=-1
	if b.immune:
		for knot in b.devices:
			if end.distance_to(knot.p)<=1.9:
				active=knot.id
				end=knot.p
				break
	var a=Vector3(origin.x,.19,origin.z)
	var d=a.direction_to(end)
	if d.length_squared()<.5: d=Z
	var right=d.cross(U)
	var col=MINT if active>=0 else GOLD
	for s in [-1,1]: mark.rod(a+right*s*.71,end+right*s*.71,.042,.042,col)
	mark.ring(end,1.96,.056,col,21,true)
	mark.finish(1.41)
	g.sound("wind",end,4.)

func roots():
	var f=clampf(1.-left/duration,0.,1.)
	for arm in b.body.parts: arm.rotation.x=-2.47*minf(1.,f*2.)+2.92*smoothstep(.76,1.,f)
	var landed=int(f*14.)
	var a=Vector3(origin.x,.17,origin.z)
	while mark.get_child_count()<=landed and landed:
		var j=mark.get_child_count()
		var v=a.lerp(end,j/14.)
		var r=X.rotated(U,j*2.4)
		mark.rod(v-U*.19,v+U*.31+r*.21,.21,.014,Color("d88946"),5)
		mark.finish()
	if left>0: return
	var p=g.player.position
	var foot=Geometry3D.get_closest_point_to_segment(p,a,end)
	if p.y<1. and (p.distance_to(foot)<.83 or p.distance_to(end)<1.98): g.player.hurt(17,b)
	g.sound("stone",end)
	if active>=0:
		b.clear_devices()
		b.immune=false
		b.stun=5.7
		g.spark(end,MINT)
		g.sound("seal",end)
		g.toast(g.l("Рука застрягла · бий Друїда","Arm trapped · strike the Druid"),1.75)
	else:
		g.patch(end,1.58,2.43,"root")
		b.resting_time=.9 if b.phase==1 else 0.
	cancel()
	b.next_wave=2.19

func thread():
	for i in 3:
		var p=C+Z.rotated(U,(i+.5)*TAU/3.)*5.27+U*2.84
		var m=at(p)
		m.rod(U*7.,U*.26,.021,.05,Color("b29ecd"))
		m.ring(Vector3.ZERO,.49,.041,Color("d1b8ef"),8)
		m.gem(Vector3.ZERO,Vector3(.17,.34,.16),PINK,6)
		m.finish(1.29)
		var knot=m.at(Vector3.ZERO)
		knot.ring(Vector3.ZERO,.615,.058,GOLD,6)
		knot.gem(Vector3.ZERO,Vector3(.26,.41,.25),GOLD)
		knot.finish(1.9)
		var silk=m.at(Vector3.ZERO)
		for s in [-1,1]:
			for j in 8:
				var a=Z*(-j/8.)+X*s*.039*cos(j*2.2)
				var v=Z*(-(j+1)/8.)+X*s*.039*cos((j+1)*2.2)
				silk.rod(a,v,.028,.028,Color("d79ff3"),5)
		silk.finish(1.27)
		b.devices.append({"m":m,"id":i,"p":p,"silk":silk,"knot":knot})
	tension()

func tension():
	for a in b.devices:
		var taut=active==a.id
		var force=sin(b.t*42.) if taut else 0.
		a.knot.visible=taut
		a.m.position=a.p+X*(.091*force)
		a.m.rotation.y=atan2(g.player.position.x-a.p.x,g.player.position.z-a.p.z)
		a.knot.scale=Vector3.ONE*(1.+.22*force)
		var end1=b.position-U*1.45
		var v=end1-a.m.position
		if v.length_squared()<.01: continue
		var axis=U if absf(v.normalized().y)<.99 else X
		var w=1.9+force*.49 if taut else 1.
		a.silk.global_basis=Basis.looking_at(v.normalized(),axis)*Basis.from_scale(Vector3(w,w,v.length()))

func dive():
	start_cast("drop" if b.immune else "leap",2.16 if b.immune else 1.25)
	if b.immune:
		var best=-INF
		for a in b.devices:
			var score=g.player.forward().dot(g.cam.global_position.direction_to(a.p))-.036*a.p.distance_to(g.cam.global_position)-(.32 if active==a.id else 0.)
			if score>best:
				best=score
				active=a.id
		tension()
	mark.ring(end,2.1,.062,RED,18,true)
	mark.finish(1.5)
	g.sound("chirp",end)

func pounce():
	var f=clampf(1.-left/duration,0.,1.)
	if cast=="rise":
		b.position=origin.lerp(C+U*6.,smoothstep(0.,1.,f))
		b.body.rotation.z=PI*f
	elif cast=="drop":
		var fall=smoothstep(.4,1.,f)
		b.position=origin.lerp(end,fall)
		b.body.rotation.z=(1.-fall)*PI
	else:
		var fall=smoothstep(.54,1.,f)
		b.position=origin.lerp(end,fall)+U*1.36*sin(PI*fall)
	if b.immune: tension()
	if left>0: return
	if cast=="rise":
		cancel()
		active=-1
		b.next_wave=1.33
		return
	if g.player.position.distance_to(end)<2.21: g.player.hurt(14,b,"web")
	g.patch(end,1.75,2.56,"web")
	g.sound("stone",end)
	if b.immune: start_cast("rise",1.23)
	else:
		cancel()
		b.resting_time=1.75
		b.next_wave=3.6
		if b.eggs.size()<2: b.hatch(C+X*4.6*sin(b.t)+Z*4.)

func brood(dt):
	for a in b.eggs.duplicate():
		a.time-=dt
		if a.time<=0:
			a.m.queue_free()
			b.eggs.erase(a)
			if g.mobs.filter(func(m): return m.summoned).size()<3: g.clone(4,a.p)

func snip(a,v):
	if cast!="drop" or active<0: return false
	var knot=b.devices[active]
	var pair=Geometry3D.get_closest_points_between_segments(a,v,knot.p,b.position-U*1.45)
	if pair[0].distance_to(pair[1])>.34: return false
	return trigger(knot,"hook",0.)

func trigger(a,method,_power):
	if method!="hook": return false
	if b.region==1:
		if cast!="drop" or a.id!=active:
			g.toast(g.l("Дочекайся вібрації золотої нитки","Wait for the gold strand to vibrate"),1.04)
			return true
		cancel()
		g.spark(a.p,GOLD)
		b.clear_devices()
		b.position=C+(b.position-C).limit_length(9.)
		b.position.y=.27
		b.body.rotation.z=2.18
		b.immune=false
		b.stun=6.
		b.next_wave=1.7
		g.sound("stone",b.position)
		g.toast(g.l("Павучиха впала · атакуй черевце","She fell · strike the abdomen"),1.69)
		return true
	if b.region!=2: return false
	if a.turns>0:
		a.turns-=1
		align_beam(a)
		g.sound("clash" if a.turns else "seal",a.p)
		aligned=b.devices.all(func(d): return d.turns==0)
	return true

func prisms():
	var side=-1 if g.world.flip==1 else 1
	for i in b.phase:
		var p=C+Vector3((1-2*i)*side*4.69,1.58,3.31 if i==0 else 2.23)
		var m=at(p)
		m.rod(-U*1.87,-U*1.21,.81,.52,Color("18485d"))
		m.rod(-U*1.21,-U*.34,.39,.23,Color("a27b54"))
		m.ring(-U*.4,.56,.063,ICE,6,true)
		m.finish()
		var prism=m.at(Vector3.ZERO)
		prism.gem(Vector3.ZERO,Vector3(.5,.71,.48),PINK,5)
		prism.rod(Z*.38,Z*.91,.148,.01,GOLD)
		prism.finish(1.39)
		for j in i+1:
			var p1=X*(j-i*.5)*.23
			m.rod(p1+U*.91,p1+U*1.35,.043,.044,GOLD)
		m.finish(1.66)
		b.devices.append({"m":m,"p":p,"id":i,"turns":1+(abs(g.bag.seed_value+i+b.phase)%3),"prism":prism})
	var last=b.devices.back().p
	shield_target=b.center()+b.center().direction_to(last)*2.15
	facet=at(shield_target)
	facet.look_at(last,U)
	facet.ring(Vector3.ZERO,.77,.064,GOLD,6)
	facet.ring(Vector3.ZERO,.59,.037,ICE,3)
	facet.gem(Vector3.ZERO,Vector3(.21,.36,.21),GOLD,6)
	facet.finish(1.71)
	for i in 12:
		var chip=facet.at(U.rotated(Z,TAU*i/12.)*.94)
		chip.gem(Vector3.ZERO,Vector3.ONE*.096,MINT,5)
		chip.finish(1.66)
		chip.hide()
		facets.append(chip)
	var first=b.devices[0].p
	ray_start=at(Vector3.ZERO)
	var source=first+U*8. if b.phase==1 else b.center()
	ray_start.rod(source,first,.038,.038,ICE if b.phase==1 else RED)
	ray_start.finish(1.44)
	pulse=ray_start.at(source)
	pulse.gem(Vector3.ZERO,Vector3.ONE*.16,Color("fff1ae"),7)
	pulse.ring(Vector3.ZERO,.24,.023,MINT,9)
	pulse.finish(1.87)
	trail=[source]
	for a in b.devices: trail.append(a.p)
	trail.append(shield_target)
	for a in b.devices:
		a.goal=shield_target if a.id==b.phase-1 else last
		align_beam(a)
	b.next_wave=3.21

func align_beam(a):
	if a.has("beam"): a.beam.queue_free()
	a.beam=a.m.at(Vector3.ZERO)
	var dir=a.p.direction_to(a.goal).rotated(U,(1 if a.p.x<0 else -1)*a.turns*.61)
	var distance=a.goal.distance_to(a.p) if not a.turns else 8.
	var hit=g.ray(a.p,a.p+dir*distance)
	if not hit.is_empty(): distance=a.p.distance_to(hit.position)
	var q=dir*distance
	a.offset=q
	var color=PINK if a.turns else MINT
	a.prism.rotation.y=atan2(dir.x,dir.z)
	a.beam.rod(Vector3.ZERO,q,.042,.035,color)
	a.beam.gem(q,Vector3.ONE*.135,color,6)
	a.beam.ring(q,.23,.024,color,8)
	for i in 3:
		if i<a.turns: a.beam.gem(U*.72+X*(i-1)*.21,Vector3.ONE*.064,GOLD)
	a.beam.finish(1.61)
	a.passive=a.turns==0

# Each prism samples its orientation at impact. A missed reflection
# continues in the direction indicated by the pink aiming ray.
func reflect(dt):
	if route_index<0:
		charge=clampf(1.-b.next_wave/3.21,0.,1.)
		pulse.scale=Vector3.ONE*(.9+charge*1.47)
		if b.next_wave>0: return false
		g.sound("spell",pulse.position)
		route_index=0
	var goal=trail[route_index+1]
	pulse.position=pulse.position.move_toward(goal,dt*26.)
	if pulse.position!=goal: return false
	g.line(trail[route_index],goal,MINT,.47)
	if route_index==b.devices.size(): return true
	var a=b.devices[route_index]
	g.sound("clash",goal,-5.)
	if a.turns:
		g.beam(goal,goal+a.prism.basis.z)
		route_index=-1
		pulse.position=trail[0]
		b.next_wave=3.21
		charge=0.
	else: route_index+=1
	return false

func light(dt):
	b.body.rotation.y+=dt*.37
	facet.rotation.z+=dt*.53
	var overloaded=false
	if b.phase==1:
		var t1=fmod(b.t*1.58,2.)
		if t1<1.: pulse.position=trail[0].lerp(trail[1],t1)
		else: pulse.position=trail[1]+b.devices[0].offset*(t1-1.)
		if aligned: charge+=dt*.54
		overloaded=charge>=1.
	else: overloaded=reflect(dt)
	for i in facets.size(): facets[i].visible=charge*facets.size()>i
	for a in b.devices: a.prism.scale=Vector3.ONE*(1.+.22*charge)
	if overloaded:
		b.clear_devices()
		close()
		b.immune=false
		b.shield_mesh.hide()
		b.stun=3.4
		b.next_wave=4.67
		g.spark(shield_target,ICE)
		g.sound("seal",b.position)
