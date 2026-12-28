extends "res://sanctum.gd"

const SKY=Color("beedff")
const BLUE=Color("7595b3")
var stoves=[]
var copies=[]
var snow=[]
var prints=[]
var footprint=0
var last_step=C
var arc
var path
var target
var origin
var thrust=false
var attacks=0
var frost=0.
var chill_cd=0.
var hit=false

func build():
	dice.seed=5401
	rod(C-U*.08,C+U*.21,10.3,10.3,Color("adcada"),48)
	finish(0.,true)
	for j in 16:
		var d=Z.rotated(U,j*TAU/16.)
		var q=C+d*11.7
		if absf(d.x)<.2: continue
		var top=q+U*(5.6+1.9*(j%2))
		rod(q-U,top,1.,.57,BLUE,6)
		rod(top,top-d*1.48+U*3.2,.71,.01,SKY,5)
		rod(top-U*.31,top-U*.16,.84,.81,BRASS)
		for k in 6:
			var p=q+X*dice.randf_range(-.92,.92)+Z*dice.randf_range(-.91,.91)
			rod(p,p+U*dice.randf_range(1.,4.1)-d*.54,.38,.012,SKY,4)
		if j%2: ring(top-d*.71-U*.77,.641,.04,SKY,4,false,d.cross(U))
	finish()
	for j in 4:
		var p=C+Vector3(-4.7 if j%2 else 4.7,.22,3.8 if j<2 else -3.8)
		rod(p,p+U*.89,.46,.245,Color("343e5b"))
		rod(p+U*.7,p+U*1.1,.28,.628,BRASS,8)
		ring(p+U*1.09,.61,.065,HONEY,8,true)
		var pot=at(p+U*1.14)
		for i in 9:
			var d=Z.rotated(U,i*2.4)
			pot.rod(d*.35,d*.27+U*(.58+.221*cos(i*4.)),.14,.0,Color("ff7324"),5)
		pot.rod(Vector3.ZERO,U*1.21,.39,.0,HONEY)
		pot.ring(-U*1.089,3.07,.027,HONEY,32,true)
		pot.finish(1.72)
		beam(pot,U*.31,Color("ff9b45"),6.,4.)
		pot.hide()
		stoves.append({"p":pot.position,"m":pot,"id":j,"use":true,"time":0.,"hidden":false})
	finish()
	for i in 3:
		var gust=at(C)
		for j in 490:
			var p=Vector3(dice.randf_range(-15,15),dice.randf_range(0,12),dice.randf_range(-13,13))
			gust.tri(p,p+X*.066,p+Vector3(.18,-.092,.038),SKY)
		gust.finish(1.35,false,.75)
		gust.hide()
		snow.append(gust)
	for j in 16:
		var m=at(C)
		m.box(Vector3.ZERO,Vector3(.205,.012,.347),Color("284866"))
		m.box(Z*.241,Vector3(.21,.011,.086),Color("52789b"))
		m.finish(.91)
		m.hide()
		prints.append(m)
	arc=at(C)
	for i in range(-13,13):
		arc.rod(Z.rotated(U,i*.091)*3.74,Z.rotated(U,(i+1)*.091)*3.74,.047,.047,HONEY,4)
	arc.finish(1.8)
	path=at(C)
	for s in [-1,1]: path.rod(X*s*.86,X*s*.86+Z,.033,.033,SKY,4)
	path.finish(1.5)
	arc.hide()
	path.hide()

func begin():
	b.immune=false
	b.position=C+U*.23-Z*1.83
	b.devices.append_array(stoves)
	enter("hunt",1.45)
	attacks=0
	thrust=false
	arc.hide()
	path.hide()
	if b.phase==1:
		cue("Зачекай на удар. Після випаду зайди збоку.","Wait for the swing. Flank him after the thrust.")
	else:
		for gust in snow: gust.show()
		for s in [-1,1]:
			var m=preload("res://sovereigns.gd").new()
			add_child(m)
			m.critter("king",SKY)
			m.position=C+X*s*5.5+Z*1.7+U*.23
			copies.append({"m":m,"id":s,"p":m.position+U*1.78,"hidden":true,"delay":0.})
		b.devices.append_array(copies)
		g.sound("wind",C)
		cue("Кого видають сліди й дзвін меча?","Find the tracks. Listen for the blade.",4.)

func trigger(a,method,_power):
	if a.has("time"):
		if method not in ["use","hook"]: return false
		a.time=13.
		a.use=false
		a.hidden=true
		a.m.show()
		g.sound("fire",a.p)
		return true
	if method=="use" or a.delay>0: return false
	g.spark(a.p,SKY)
	a.delay=5.8
	a.m.hide()
	a.passive=true
	return true

func storm(dt,pl):
	var warm=false
	for s in stoves:
		if s.time<=0.: continue
		s.time-=dt
		s.m.rotation.y+=dt*.76
		if flat(s.p-pl.position).length()<3.07: warm=true
		if s.time<=0.:
			s.m.hide()
			s.use=true
			s.hidden=false
	if warm: pl.cold=0.
	frost=clampf(frost+dt*(-.51 if warm else .064 if b.phase==2 else .026),0.,1.)
	w.depths.pressure=frost
	chill_cd-=dt
	if frost>=.99 and chill_cd<=0.:
		pl.hurt(5,b,"frost")
		chill_cd=1.95
	if b.phase!=2: return
	if g.opts.fog: g.env.fog_density=.057
	for i in 3:
		var f=fposmod(b.t*.37+i/3.,1.)
		snow[i].position=C+Vector3(f*8.-4.,-f*9.,sin(b.t*2.+i))
	for a in copies:
		var m=a.m
		if a.delay>0.:
			a.delay-=dt
			if a.delay>0.: continue
			m.show()
			a.passive=false
			m.position=C+X*a.id*6.+U*.23-Z*3.
		var q=flat(pl.position-m.position)
		m.rotation.y=atan2(q.x,q.z)
		var delta=flat(pl.position-C)+Z.rotated(U,b.t*.64+a.id*1.97)*3.47
		var dest=C+U*.23+delta.limit_length(9.)
		if q.length()<2.7: dest=m.position-q.normalized()*.87
		m.position=m.position.move_toward(dest,dt*4.14)
		a.p=m.position+U*1.78
		m.walk(b.t,1.,0.)
		if flat(m.position-pl.position).length()<3.06 and mode=="strike" and age<dt*1.3: pl.hurt(5,b)

func tick(dt):
	var pl=g.player
	storm(dt,pl)
	age+=dt
	var v=flat(pl.position-b.position)
	var f=minf(1.,age/duration)
	meter=0.
	b.velocity=Vector3.ZERO
	if mode=="hunt":
		b.rotation.y=atan2(v.x,v.z)
		if v.length()>2.46:
			b.velocity=v.normalized()*b.pace
			b.position=C+U*.23+flat(b.position-C+b.velocity*dt).limit_length(9.65)
		if age>=duration and v.length()<10.6:
			thrust=attacks%2==1 or v.length()>3.6
			attacks+=1
			enter("wind",1.34 if thrust else 1.12)
			g.sound("sword",b.position+U,2.)
			origin=b.position
			target=C+U*.23+flat(pl.position-C+v.normalized()*.64).limit_length(9.71)
			path.visible=thrust
			arc.visible=not thrust
			var mark=path if thrust else arc
			mark.position=b.position+U*.04
			mark.rotation.y=b.rotation.y
			if thrust: path.scale.z=maxf(.1,target.distance_to(origin))
	elif mode=="wind":
		meter=f
		if age>=duration:
			enter("strike",.38)
			g.sound("axe",b.position)
			arc.hide()
			path.hide()
			hit=false
	elif mode=="strike":
		if thrust: b.position=origin.lerp(target,f)
		var delta=flat(pl.position-b.position)
		if not hit and (delta.length()<1.04 if thrust else delta.length()<3.74 and b.basis.z.dot(delta.normalized())>.352):
			pl.hurt(19 if thrust else 16,b,"frost")
			hit=true
		if age>=duration: enter("recover",1.53 if thrust else .99)
	elif age>=duration: enter("hunt",.7)
	if flat(b.position-last_step).length()>.6:
		var m=prints[footprint%prints.size()]
		m.position=b.position-b.basis.z*.38+b.basis.x*(.21 if footprint%2 else -.21)
		m.rotation.y=b.rotation.y
		m.show()
		last_step=b.position
		footprint+=1
	var up=smoothstep(0.,.43,f) if mode=="wind" else 1.-f if mode=="strike" else 0.
	var down=f if mode=="strike" else 1.-smoothstep(0.,.42,f) if mode=="recover" else 0.
	b.body.pose(up,down if not thrust else 0.,down if thrust else 0.)
	for a in copies: a.m.pose(up,down,0.)

func clue():
	if mode=="wind": return g.l("Випад · відійди з лінії","Thrust · sidestep") if thrust else g.l("Замах · вийди за дугу","Swing · back out of the arc")
	if frost>.72: return key("use")+g.l(" · Запали жаровню й зігрійся"," · Light a brazier and warm up")
	if mode=="recover": return g.l("Вдар, поки меч унизу","Strike while the sword is down")
	return g.l("Сліди та дзвін меча вкажуть на короля","Follow the prints and sword chime") if b.phase==2 else g.l("Стережися затриманого замаху","Watch for the delayed swing")

func close():
	arc.hide()
	path.hide()
	for a in copies: a.m.queue_free()
	for m in snow+prints: m.hide()
	for s in stoves: s.m.show()
	w.depths.pressure=0.
