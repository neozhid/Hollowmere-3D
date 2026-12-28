extends "res://sculpt.gd"
const C=Vector3(0,0,-54)
const AMBER=Color("ffb755")
const FLESH=Color("7e2846")
const WINE=Color("471932")
const PEARL=Color("ffd9b2")
const SAP=Color("a5ffbf")
const TINT=[Color("ff8457"),Color("ff7bc1"),Color("72fff3")]
const LUNG=6.4
const TITLES=[["Виводок","Brood"],["Нарости","Thorns"],["Медузи","Jellies"]]
var b
var g
var hearts=[]
var hooks=[]
var ribs
var ceiling
var vent
var bridge
var rhythm=0.
var warning=0.
var surge
var last=false
var cycle=0
var clock=0.
var living=3

func begin():
	if hearts.is_empty(): build_lair()
	b.immune=true
	for h in hearts:
		if not h.alive: continue
		h.spawn=3.4+1.6*h.id
		h.enemies.clear()
		if h.broken: h.open=false
		b.devices.append(h)
	if living==1:
		last=true
		ribs.show()
		for p in ribs.get_meta("points"): add_hook(p)
		g.toast(g.l("Останнє серце · чіпляйся за ребра над хвилею","Last heart · hook the exposed ribs above the pulse"),3.4)
	else: g.toast(g.l("Ліхтар висвітлює судини · стеж за пульсом","Raise your lantern to trace the pulse"),2.55)
	b.next_wave=4.7
	rhythm=0.
	warning=0.
	if is_instance_valid(surge): surge.queue_free()
	surge=null

func add_hook(p):
	hooks.append(p)
	g.world.hooks.append(p)

func close():
	for p in hooks: g.world.hooks.erase(p)
	hooks.clear()
	# Return to the soil before the living platforms fold away.
	if g.player.position.y>1.:
		g.player.shield=maxf(g.player.shield,2.)
		g.player.impact_speed=0.
	g.player.grapple=0.
	if g.player.cable.active: g.player.cable.reel()
	hide()

func illuminate():
	for h in hearts:
		if h.alive: g.spark(h.core,TINT[h.id])

func inhaling(): return rhythm>=.9 and rhythm<3.94
func exhaling(): return rhythm>=3.94 or rhythm<.61

func clue():
	if warning>0.: return g.l("Скорочення склепіння · зачепи ребро!","Ceiling contraction · hook a rib!")
	if is_instance_valid(b.pulse_ring) and b.ring_age<1.83: return g.l("Стрибай через хвилю","Jump the pulse")
	var h=nearest()
	if h==null: return ""
	if h.broken:
		if g.player.position.distance_to(h.core)>3.1:
			if h.id==0: return g.l("Іди за світлою судиною до нижнього серця","Follow the bright vein to the lower heart")
			return g.l("За судиною до серця · зачепи кільце","Follow the vein to the heart · hook a ring")
		if not exhaling(): return g.l("Дочекайся видиху · пелюстки розійдуться","Wait for the exhale · petals will part")
		if g.player.lamp.visible: return g.controls.label("lamp")+g.l(" · Дістань кинджал"," · Draw your dagger")
		return g.controls.label("attack")+g.l(" · Бий у відкрите серце!"," · Cut the open heart!")
	if h.transfer>0: return g.l("Зворотний тиск · біжи за світлом","Backflow · follow the light")
	if h.growth<1.: return g.l("Споровик росте · захисти його від ударів","Spore growing · keep it alive")
	if inhaling(): return g.controls.label("guard")+g.l(" · Вдих! Підтягни роздутого споровика"," · Inhale! Hook the swollen spore")
	return g.l("Цілься в споровика · чекай вдиху","Aim at a spore · wait for the inhale")

func nearest():
	var score=-INF
	var best=null
	for h in hearts:
		if not h.alive: continue
		var v=h.p-g.cam.global_position
		var value=g.player.forward().dot(v.normalized())-.088*v.length()+(.7 if h.broken else 0.)
		if value>score:
			score=value
			best=h
	return best

func trigger(h,method,power):
	if not h.alive or h.transfer>0: return false
	if h.broken:
		if method!="blade": return false
		if not h.open:
			g.sound("clash",h.core)
			return true
		var hit=minf(h.health,power)
		h.health-=hit
		h.flash=.23
		g.spark(h.core,TINT[h.id])
		g.sound("hit",h.core,1.)
		if h.health<=.01: sever(h)
		b.wound_organ(hit)
		return true
	if h.growth<.25: return false
	if method=="hook":
		if h.growth>=1. and inhaling():
			h.transfer=.52
			h.passive=true
			h.from=h.p
			g.sound("wind",h.maw,6.)
		else: g.toast(g.l("Дай йому набрякнути й дочекайся вдиху","Wait until it swells and the maw inhales"),1.4)
		return true
	if method=="blade" or method=="hit":
		h.growth=0.
		h.pod.hide()
		g.spark(h.p,TINT[h.id])
		g.toast(g.l("Міхур виростить іншого споровика","The sac will grow a new spore"),1.1)
		return true
	return false

func sever(h):
	h.alive=false
	living-=1
	b.devices.erase(h)
	h.m.hide()
	h.vein.hide()
	h.sap.hide()
	h.seed.hide()
	g.sound("stone",h.core,4.)
	for m in h.enemies:
		if is_instance_valid(m) and not m.dead:
			m.dead=true
			g.mobs.erase(m)
			m.queue_free()
	match h.id:
		0:
			bridge.show()
			for body in bridge.bodies: body.collision_layer=1
		1:
			vent.show()
		2:
			for p in ceiling.get_meta("tethers"): add_hook(p)
			ceiling.get_node("Tethers").show()
	if living>0:
		var note=[["Виводки зникли · судини сплелися в міст","Brood gone · veins have formed a bridge"],["Нарости зів’яли · відкрилася висхідна шахта","Thorns gone · the updraft is open"],["Медузи зникли · звисають нові зачепи","Jellies gone · new hooks hang from the vault"]]
		g.toast(note[h.id][g.opts.lang],2.5)

func tick(dt):
	clock+=dt
	var prev=rhythm
	rhythm=fmod(rhythm+dt,LUNG)
	var breath=sin((rhythm-.91)*TAU/LUNG)
	if prev<.9 and rhythm>=.9:
		g.sound("wind",null,4.)
		g.sound("spores",null,-4.)
	if prev<3.94 and rhythm>=3.94: g.sound("growl",null,-7.)
	ceiling.position.y=10.32-.69*breath-(.97 if last else 0.)
	ceiling.scale=Vector3(1.+.035*breath,1.+.11*breath,1.+.035*breath)
	if last:
		var alive=nearest()
		if alive!=null: ceiling.position=C.lerp(alive.core,.19)+U*(ceiling.position.y-alive.core.y*.19)
	if vent.visible:
		var dist=g.player.position-vent.position
		if Vector2(dist.x,dist.z).length()<1.34 and dist.y<5.1 and g.player.grapple<=0.:
			g.player.velocity.y=12.4
			g.player.impact_speed=0.
	if b.next_wave<=0:
		cycle+=1
		if last and cycle%2==0: contract()
		else: b.shockwave(7.8 if last else 5.63)
		b.next_wave=5. if last else 8.7
	if warning>0:
		warning-=dt
		surge.position.y=.33+2.48*warning/2.26
		if warning<=0:
			var pl=g.player
			if pl.grapple<=0 and pl.position.y<2.81: pl.hurt(16,b,"poison")
			surge.queue_free()
			surge=null
			g.sound("stone")
	var exposed=false
	for h in hearts:
		if not h.alive: continue
		organ(h,dt,breath)
		exposed=exposed or h.open
	b.immune=not exposed

func contract():
	warning=2.26
	surge=at(C)
	for j in 5: surge.ring(Vector3.ZERO,1.+j*2.6,.039,Color("ff845a"),24,true)
	surge.finish(1.31)
	g.sound("danger")

func organ(h,dt,breath):
	var pulse=pow(maxf(0.,sin(5.6*clock+.31*h.id)),5.)
	h.flash=maxf(0.,h.flash-dt)
	h.beat.scale=Vector3.ONE*(1.+pulse*.15+h.flash)
	h.open=h.broken and exhaling()
	for part in h.petals:
		part.rotation.x=lerpf(part.rotation.x,1.39 if h.open else .045,dt*9.)
	var reveal=g.player.lamp.visible or b.lit>0 or h.broken
	h.sap.visible=reveal
	h.seed.visible=reveal
	if reveal:
		var f=fmod(clock*.53,1.)
		if not h.broken: f=1.-f
		h.seed.position=vein_at(h,f)
	if not h.broken:
		h.sac.scale=Vector3.ONE*(1.04+.13*breath)
		h.throat.scale=Vector3.ONE*(1.24 if inhaling() else .53)
		if h.transfer>0.:
			h.transfer-=dt
			h.pod.position=h.from.lerp(h.maw,1.-h.transfer/.52)
			h.pod.scale=Vector3.ONE*(.39+h.transfer)
			if h.transfer<=0:
				h.broken=true
				h.sac.hide()
				h.pod.hide()
				h.p=h.core
				h.passive=false
				g.sound("seal",h.maw)
				g.spark(h.maw,TINT[h.id])
		else:
			h.growth=minf(1.,h.growth+dt*.39)
			h.p=h.stem+U*(.13*sin(clock*2.+h.id))
			h.pod.position=h.p
			h.pod.visible=h.growth>.03
			h.pod.scale=Vector3.ONE*maxf(.02,h.growth*(1.+pulse*.095))
			h.crown.visible=inhaling() and h.growth>=1.
	h.spawn-=dt
	if h.spawn<=0.:
		h.enemies=h.enemies.filter(func(m): return is_instance_valid(m) and not m.dead)
		if h.enemies.size()<(2 if h.id==0 else 1):
			var q=C+h.axis*(3.1 if h.id!=1 else 5.34)+h.axis.cross(U)*sin(clock)*1.76
			var m=g.spawn([13,12,14][h.id],q+U*(1.8 if h.id==2 else .17),"organ"+str(h.id),true)
			m.dmg=6 if h.id==0 else 7
			h.enemies.append(m)
			g.spark(q+U,TINT[h.id])
		h.spawn=9.2 if h.id==0 else 13.

func build_lair():
	dice.seed=53712
	ceiling=at(C+U*10.32)
	for j in 28:
		var d=Z.rotated(U,TAU*j/28.)
		var right=d.cross(U)
		var root=C+d*(12.6+.76*sin(j*5.))
		if absf(root.x)>2.8:
			var p=root-U
			for k in 5:
				var q=root+U*(1.61+2.12*k)+right*sin(k+j)*.9-d*(1.28 if k==4 else 0.)
				rod(p,q,1.43-.115*k,1.32-.115*k,FLESH if j%2 else WINE,7)
				rod(p-d*1.19,q-d*1.19,.152,.121,Color("e7757f"),5)
				if k%2==0: gem(q,Vector3(1.32,.92,1.45),Color("843258"),7,.16)
				p=q
		var p=d*.45-U*1.74
		for k in 6:
			var q=d*(2.34+k*2.1)+right*.55*sin(j+k)+U*(sin(k*.75)*1.35-1.66)
			ceiling.rod(p,q,.79,.84,WINE if j%2 else Color("913658"))
			ceiling.rod(p-U*.72,q-U*.72,.083,.12,Color("ed895b") if j%3 else Color("ff99bf"),5)
			p=q
		if j%2==0:
			var q=d*(4.4+.54*sin(j))-U*1.4
			ceiling.gem(q,Vector3(.95,1.24,.93),FLESH,9,.17)
			ceiling.rod(q,q-U*(2.+sin(j)*.47),.36,.013,PEARL)
	ceiling.gem(-U*1.32,Vector3(3.4,1.38,3.44),WINE,13,.12)
	ceiling.finish()
	for j in 3: ceiling.ring(-U*(2.45-.26*j),1.36+.61*j,.076,AMBER,18,true)
	ceiling.finish(1.33)
	finish()
	for i in 3: grow(i)
	shortcuts()

func grow(i):
	var color=TINT[i]
	var d=[Vector3(-.92,0,.392).normalized(),Vector3(.92,0,.392).normalized(),Vector3.FORWARD][i]
	var side=d.cross(U)
	var y=[.08,2.14,4.64][i]
	var core=C+d*10.62+U*(y+1.37)
	var mouth=C+d*6.14+U*1.46+side*1.52
	var stem=mouth-d*1.78+side*.87-U*.14
	var wall=at(core)
	wall.rotation.y=atan2(-d.x,-d.z)
	wall.gem(-Z*1.58,Vector3(2.71,3.2,1.62),WINE,12,.13)
	for j in 13:
		var a=U.rotated(Z,j*TAU/13.)
		wall.rod(a*1.09-Z*.48,a*2.63-Z*1.05,.34,.17,FLESH)
		wall.gem(a*1.6-Z*.69,Vector3(.46,.52,.52),FLESH,6,.11)
	wall.finish()
	var petals=[]
	for j in 7:
		var socket=wall.at(Vector3.ZERO)
		socket.rotation.z=j*TAU/7.
		var petal=socket.at(U*1.26)
		var tip1=-U*1.37+Z*1.07
		var l=X*.56
		var mid=-U*.51+Z*.87
		for s in [-1,1]:
			petal.tri(l*s,-l*s,mid,Color("8f4777"))
			petal.tri(l*s,mid,tip1,Color("c45978") if s==1 else Color("963953"))
			petal.rod(l*s,tip1,.037,.041,PEARL,5)
		petal.rod(mid,tip1,.057,.023,color,5)
		petal.finish()
		petals.append(petal)
	var beat=wall.at(Vector3.ZERO)
	beat.gem(-U*.15,Vector3(.74,.91,.73),Color("f53b56"),10)
	for s in [-1,1]:
		beat.gem(X*.33*s+U*.33,Vector3(.56,.63,.65),Color("ff4455"),9)
		for j in 3:
			var tip1=Vector3(s*(.22+.09*j),.7,.46)
			beat.rod(tip1,-U*.74+Z*.41,.038,.012,PEARL,5)
	beat.finish(1.07)
	beat.gem(Z*.68,Vector3(.31,.51,.16),color,6)
	beat.finish(1.85)
	var sac=at(mouth)
	sac.rotation.y=wall.rotation.y
	sac.gem(-Z*.32,Vector3(.92,.93,.77),FLESH,10,.034)
	for j in 8:
		var v=X.rotated(U,TAU*j/8.)
		sac.rod(v*.54-U*1.6,v*.71-U*.33,.185,.112,WINE)
		sac.rod(v*.71-U*.33,v*.82+U*.09,.106,.033,color)
	sac.finish()
	var throat=sac.at(Z*.456)
	throat.gem(Vector3.ZERO,Vector3(.51,.5,.094),Color("211423"),10)
	throat.finish()
	throat.ring(Z*.09,.486,.058,color,12)
	for j in 10:
		var v=U.rotated(Z,TAU*j/10.)
		throat.rod(v*.478+Z*.12,v*.328+Z*.17,.05,.006,PEARL,5)
	throat.finish(1.48)
	var pod=at(stem)
	pod.rotation.y=wall.rotation.y
	pod.gem(Vector3.ZERO,Vector3(.49,.61,.49),color,9,.046)
	for j in 6:
		var v=X.rotated(U,TAU*j/6.)
		pod.rod(v*.22-U*.38,v*.41-U*.81,.091,.019,FLESH)
		pod.rod(v*.33,v*.62+U*.36,.057,.024,PEARL,5)
	pod.finish(1.09)
	for s in [-1,1]: pod.gem(Vector3(s*.14,.13,.452),Vector3(.076,.109,.058),WINE,6)
	pod.finish()
	var crown=pod.at(Vector3.ZERO)
	crown.ring(Vector3.ZERO,.78,.045,AMBER,12)
	crown.ring(Vector3.ZERO,.85,.016,PEARL,12)
	crown.finish(1.55)
	var h={"id":i,"alive":true,"health":b.top/3.,"m":wall,"beat":beat,"petals":petals,"core":core,
		"p":stem,"stem":stem,"maw":mouth,"sac":sac,"throat":throat,"pod":pod,"crown":crown,"enemies":[],
		"broken":false,"open":false,"flash":0.,"passive":false,"growth":0.,"transfer":0.,"axis":d,"vein":at(Vector3.ZERO),
		"sap":at(Vector3.ZERO),"seed":at(mouth)}
	hearts.append(h)
	for j in 21:
		var p=vein_at(h,j/21.)
		var q=vein_at(h,(j+1)/21.)
		h.vein.rod(p,q,.128,.128,FLESH,6)
		h.sap.rod(p+side*.095+U*.038,q+side*.095+U*.038,.065,.065,color,6)
	h.vein.finish()
	h.sap.finish(1.6)
	h.seed.gem(Vector3.ZERO,Vector3.ONE*.204,PEARL)
	h.seed.finish(1.8)
	if i>0:
		var floor1=C+d*8.56+U*y
		h.ledge=floor1
		roost(floor1,1.87,color)
		var tether=floor1+U*2.78-d*.42
		h.ring=tether
		hook_ring(self,tether)
		add_hook(tether)

func vein_at(h,f):
	var side=h.axis.cross(U)
	var a=h.maw-U*1.24
	var p=h.core+h.axis*.52+side*2.02
	if f<.65: return a.lerp(Vector3(p.x,.19,p.z),f/.65)+side*(.32*sin(f*12.))
	return Vector3(p.x,.19,p.z).lerp(h.core,(f-.65)/.35)+side*(.38*sin((f-.65)*9.))

func roost(p,r,color):
	var m=at(p)
	m.rod(-U*.59,Vector3.ZERO,r*.67,r,FLESH,10)
	m.rod(-U*1.37,-U*.59,.26,r*.67,WINE,10)
	m.solid(-U*.19,Vector3(r*1.55,.38,r*1.55))
	m.finish()
	m.ring(U*.016,r*.88,.046,color,10,true)
	m.finish(1.35)

func hook_ring(m,p):
	var r=m.at(p)
	r.rotation.y=atan2(C.x-p.x,C.z-p.z)
	r.rod(U*.47,U*3.6,.088,.16,PEARL)
	r.ring(Vector3.ZERO,.48,.077,Color("be8244"),12)
	r.finish()
	r.gem(Vector3.ZERO,Vector3(.12,.26,.14),AMBER,5)
	r.ring(Vector3.ZERO,.426,.029,AMBER,12)
	r.finish(1.52)

func shortcuts():
	bridge=at(C)
	var prev=Vector3(-5.,.07,.5)
	for j in 14:
		var q=prev+Vector3(5./14.,4.58/14.,-8./14.)
		var right=Vector3(.87,0,.544)*.96
		bridge.quad(prev-right,prev+right,q+right,q-right,FLESH)
		for s in [-1,1]: bridge.rod(prev+right*s,q+right*s,.067,.071,SAP,5)
		prev=q
	bridge.finish(0,true)
	for body in bridge.bodies: body.collision_layer=0
	bridge.hide()
	vent=at(C+Vector3(2.37,0,-6.33))
	for j in 9:
		var p=X.rotated(U,TAU*j/9.)
		vent.rod(p*1.19,p*1.2+U*(2.4+sin(j)),.043,.003,SAP)
	vent.ring(U*.19,1.35,.076,SAP,16,true)
	vent.finish(1.44)
	vent.hide()
	var extra=ceiling.at(Vector3.ZERO)
	extra.name="Tethers"
	extra.top_level=true
	extra.global_transform=Transform3D.IDENTITY
	var points=[]
	for s in [-1,1]:
		var p=C+Vector3(4.23*s,5.45,-2.91)
		hook_ring(extra,p)
		points.append(p)
	ceiling.set_meta("tethers",points)
	extra.hide()
	ribs=at(Vector3.ZERO)
	points=[]
	for i in 4:
		var p=C+Vector3(3.74 if i%2 else -3.74,6.05,4.65 if i<2 else -4.65)
		ribs.rod(p+U*.62,p.lerp(C+U*9.,.82),.13,.46,PEARL)
		hook_ring(ribs,p)
		points.append(p)
	ribs.set_meta("points",points)
	ribs.hide()
