extends "res://sanctum.gd"

const SLATE=Color("453e68")
const LILAC=Color("bd9aff")
const WINE=Color("ff508f")
const BLACK=Color("01010a")
const LONG=10.5
var stars
var missing
var mat
var rocks=[]
var lights=[]
var curtains=[]
var scars=[]
var hooks=[]
var ray
var ghost
var arm
var current=0
var cut=[false,false,false]
var sweep=0.
var marks=0
var call_clock=0.
var warning=0.
var start
var end
var haunted=0.
var extinguished=0
var edge

func build():
	dice.seed=706
	island(C,5.13,24,SLATE,LILAC)
	causeway(5.13,SLATE,LILAC)
	stars=at(C)
	for j in 1950:
		var a=dice.randf_range(0.,TAU)
		var p=Z.rotated(U,a)*dice.randf_range(10.5,15.3)+U*dice.randf_range(-7.,13.)
		if j%4==0: p=Vector3(dice.randf_range(-15.,15.),-dice.randf_range(2.2,9.),dice.randf_range(-10.,11.))
		var r=dice.randf_range(.011,.047)
		stars.tri(p,p+Vector3(r,r,-r),p+Vector3(-r,r*1.7,-r),MINT if j%4 else LILAC)
		if j%37==0:
			stars.rod(p-X*.14,p+X*.14,.017,.012,LILAC,4)
			stars.rod(p-U*.27,p+U*.27,.016,.016,MINT,4)
	stars.finish(1.8)
	for i in 12:
		var d=Z.rotated(U,TAU*i/12.)
		if absf(d.x)<.24: continue
		var p=C+d*12.63
		var top=p+U*(4.12+sin(i*3.71)*3.3)
		rod(p-U*8.,top,1.43,.65,SLATE.darkened(.33),5)
		rod(top,top+U*.123,.72,.72,BRASS)
		for j in 3:
			var f=top+U*(1.15+j*1.16)-d*.33
			gem(f,Vector3(.46,.63,.46),w.flora.darkened(.32),5,.25)
	finish()
	for i in 3:
		var s=0 if i==0 else i*2-3
		var p=C+X*s*6.91-Z*(2.23 if i==0 else .53)
		var ground=at(p) if i==0 else island(p,2.42,12,SLATE,MINT)
		if i:
			var slot=w.hooks.size()
			var mooring=eye(ground,U*2.82+Z*1.16)
			hooks.append([mooring,slot])
		var slab=ground.at(-Z*1.38)
		slab.box(U*1.51,Vector3(2.69,3.12,.456),Color("24233f"),0.,true)
		for j in [-1,1]:
			slab.rod(X*1.41*j,X*1.41*j+U*(3.55+.44*j),.285,.183,SLATE,6)
			slab.rod(X*1.41*j+U*3.,X*1.41*j+U*3.13,.32,.31,BRASS)
		slab.finish()
		var face=slab.at(U*1.65+Z*.29)
		face.ring(Vector3.ZERO,1.14,.031,LILAC,12)
		face.ring(Vector3.ZERO,1.34,.024,LILAC,4)
		for j in 16:
			var d=X.rotated(Z,TAU*j/16.)
			face.rod(d*.97,d*1.08,.025,.025,HONEY,4)
		face.finish(1.4)
		var scar=face.at(Z*.087)
		scar.gem(Vector3.ZERO,Vector3(.73,.91,.039),BLACK)
		scar.finish(.75)
		for j in 7:
			var d=Z.rotated(U,j*.9)
			var a=X*sin(j*.86)+U*cos(j*.86)
			scar.rod(Z*.064,a*.61+Z*.062,.088,.021,WINE,5)
			scar.rod(a*.61+Z*.062,a*.86+X*d.x*.2+Z*.065,.026,.008,MINT,4)
		scar.finish(1.74)
		scar.hide()
		scars.append(scar)
		rocks.append(ground)
	hooks.append([eye(self,C+U*2.91+Z*2.27),w.hooks.size()-1])
	for i in 4:
		var a=Z.rotated(U,PI*.25+PI*.5*i)
		var q=C+a*4.23
		rod(q,q+U*1.37,.31,.13,SLATE,6)
		rod(q+U*1.29,q+U*1.44,.15,.32,BRASS)
		var lit=at(q+U*1.89)
		lit.gem(Vector3.ZERO,Vector3(.179,.43,.179),HONEY)
		lit.ring(Vector3.ZERO,.55,.023,HONEY,4,false,a.cross(U))
		lit.finish(1.6)
		beam(lit,Vector3.ZERO,HONEY,5.3,2.27)
		lights.append(lit)
		var shadow=at(q+U*.033)
		shadow.tri(X*.28,-X*.28,-Z*3.48,BLACK)
		shadow.finish(.5,false,.76)
		curtains.append(shadow)
	finish()
	ray=at(C)
	ray.ring(U*.058,1.98,.042,HONEY,32,true)
	ray.ring(U*9.,1.91,.079,HONEY,16,true)
	ray.finish(1.81)
	ray.rod(U*.051,U*9.,1.97,1.412,HONEY,24)
	ray.finish(1.41,false,.135)
	beam(ray,U*2.34,HONEY,6.2,4.07)
	ray.hide()
	ghost=at(C)
	ghost.gem(Z*.27,Vector3(.289,.031,.288),BLACK)
	ghost.rod(Z*.45,Z*1.23,.33,.121,BLACK)
	for s in [-1,1]:
		ghost.rod(Z*.51+X*s*.21,X*s*.65+Z*.99,.092,.059,BLACK)
		ghost.rod(Z*1.09+X*s*.069,X*s*.22+Z*1.64,.114,.081,BLACK)
	ghost.finish(.61)
	ghost.ring(Z*.84+U*.04,.647,.031,WINE,12,true)
	for s in [-1,1]: ghost.gem(Z*.29+X*s*.116+U*.044,Vector3(.065,.024,.062),WINE)
	ghost.finish(1.98)
	ghost.hide()
	missing=at(C)
	mat=ShaderMaterial.new()
	mat.shader=preload("res://absence.gdshader")
	missing.quad(Vector3(-2,-3,0),Vector3(2,-3,0),Vector3(2,3,0),Vector3(-2,3,0),BLACK)
	missing.finish(1.,false,1.,mat)
	missing.hide()
	arm=at(C)
	for i in 4:
		var p=X*(i-1.5)*.16
		arm.rod(p,Z+p*.43,.053,.092,WINE if i%2 else BLACK)
	arm.finish(1.41)
	arm.hide()

func begin():
	b.devices.clear()
	b.immune=true
	marks=0
	warning=0.
	sweep=0.
	missing.show()
	arm.hide()
	edge=scars[current].global_position
	missing.scale=Vector3.ONE
	call_clock=4.4
	for m in scars: m.hide()
	if b.phase==1:
		enter("roam",5.)
		cue("Де гаснуть зорі, там край пітьми. Спалахни ліхтарем.","Stars go out at its edge. Flash your lantern.",3.4)
	elif b.phase==2:
		current=1
		enter("drift",2.55)
		g.sound("stone",C)
		cue("Два уламки. Зачепи кільце й впіймай тінь на кожному.","Two shards. Grapple across and pin both shadows.")
	else:
		enter("dusk",6.)
		cue("Вогні гаснуть. Повернися до середнього кільця.","The lights are dying. Return to the middle ring.")

func drift(f):
	var pl=g.player
	for i in [1,2]:
		var side=i*2-3
		var a=rocks[i]
		var delta=pl.position-a.position
		var to=C+X*side*(6.91+2.27*f)-Z*.53+U*(1.67 if i==1 else 3.39)*f
		if absf(delta.y)<.32 and flat(delta).length()<2.47 and pl.grapple<=0: pl.position+=to-a.position
		a.position=to
		w.hooks[hooks[i-1][1]]=hooks[i-1][0].global_position

func aligned():
	var cam=g.player.cam.global_position
	var offset=cam.direction_to(edge)
	return cam.distance_to(edge)<10.9 and g.player.forward().dot(offset)>.935 and g.clear(cam,edge)

func illuminate():
	var pl=g.player
	if not pl.lamp.visible or mode!="roam": return
	var surface=scars[current].global_position
	if not aligned() or not g.clear(pl.cam.global_position,surface) or (current>0 and (flat(pl.position-rocks[current].position).length()>2.63 or absf(pl.position.y-rocks[current].position.y)>.65)):
		cue("Підійди до сяйного контуру й наведися на нього","Get close and aim at the glowing rim",1.46)
		return
	enter("mark",LONG)
	b.immune=false
	b.devices.append({"p":surface+Z*.082,"id":current,"tool":"blade"})
	scars[current].show()
	missing.hide()
	arm.hide()
	warning=0.
	call_clock=2.8
	g.sound("seal",edge)
	g.spark(surface,MINT)

func trigger(a,method,_power):
	if method!="blade" or g.player.lamp.visible: return false
	if mode=="own":
		if g.player.forward().y>-.26 or not in_ray(): return false
		g.spark(a.p,MINT)
		b.wound(b.hp)
		return true
	if mode!="mark": return false
	marks+=1
	g.spark(a.p,WINE)
	g.sound("clash",a.p)
	if b.phase==1:
		b.wound(b.top/9.)
	else:
		cut[current]=true
		scars[current].hide()
		b.devices.clear()
		b.immune=true
		missing.show()
		current=3-current
		enter("roam",5.)
		sweep=0.
		b.wound(b.top/6.)
	return true

func in_ray():
	return flat(g.player.position-C).length()<1.96 and absf(g.player.position.y)<.7

func haunt(dt):
	var pl=g.player
	if mode=="dusk":
		var n=mini(4,int(age/1.42))
		if n>extinguished:
			g.sound("fizz",lights[extinguished].position,4.)
			lights[extinguished].hide()
			extinguished+=1
		edge=C+Z.rotated(U,age*1.996)*4.3+U*2.
		if age>=duration:
			enter("lure",2.45)
			ray.show()
			haunted=0.
			call_clock=3.
	if mode=="lure":
		haunted=clampf(haunted+dt*(1. if in_ray() else -1.6),0.,duration)
		meter=haunted/duration
		edge=C+Z.rotated(U,b.t*1.1)*(5.1-5.*meter)+U*(1.89-1.77*meter)
		missing.scale=Vector3.ONE*(1.-meter*.87)
		if haunted>=duration:
			enter("own",8.45)
			missing.hide()
			b.immune=false
			ghost.show()
			g.sound("growl",pl.position)
			b.devices.append({"p":C,"id":3,"tool":"blade"})
			warning=0.
			arm.hide()
	if mode=="own":
		ghost.position=Vector3(pl.position.x,.068,pl.position.z)
		var dir=flat(pl.forward()).normalized()
		ghost.rotation.y=atan2(dir.x,dir.z)
		b.devices[0].p=ghost.position+dir*.85+U*.07
		meter=1.-age/duration
		accent=MINT
		if age>=duration or not in_ray():
			b.devices.clear()
			b.immune=true
			ghost.hide()
			missing.show()
			haunted=0.
			enter("lure",2.45)

func lash(dt):
	if mode in ["mark","own","dusk","drift"]: return
	var pl=g.player
	if warning>0.:
		warning-=dt
		mat.set_shader_parameter("pulse",1.-maxf(warning,0.))
		arm.scale.x=.3+(1.-warning)*1.33
		if warning<=0.:
			var p=pl.position+U*.94
			if p.distance_to(Geometry3D.get_closest_point_to_segment(p,start,end))<.87: pl.hurt(14,b,"void")
			g.line(start,end,WINE,.24)
			g.sound("fizz",end)
			arm.hide()
			mat.set_shader_parameter("pulse",0.)
		return
	call_clock-=dt
	if call_clock<=0. and edge.distance_to(pl.position+U)>.46:
		start=edge
		end=pl.position+U*.92
		g.sound("danger",start,4.)
		arm.position=start
		var dir=start.direction_to(end)
		arm.basis=Basis.looking_at(dir,X if absf(dir.y)>.98 else U,true)
		arm.scale=Vector3(.4,.46,start.distance_to(end))
		arm.show()
		warning=1.16
		call_clock=3.44

func tick(dt):
	age+=dt
	meter=0.
	accent=HONEY
	var pl=g.player
	if mode=="drift":
		drift(smoothstep(0.,duration,age))
		if age>=duration: enter("roam",5.)
	if mode=="roam" and b.phase==2 and not cut[1] and not cut[2]:
		if pl.position.x>2.: current=2
		if pl.position.x< -2.: current=1
	if b.phase<3:
		if mode!="mark": sweep+=dt
		edge=scars[current].global_position+X*cos(sweep*1.36)*1.06+Z*.31+U*sin(sweep*2.)*.28
		if mode=="mark":
			meter=1.-age/duration
			accent=MINT
			scars[current].rotation.z=b.t*.38
			if age>=duration:
				b.devices.clear()
				scars[current].hide()
				b.immune=true
				missing.show()
				enter("roam",5.)
	else: haunt(dt)
	b.position=edge-U*b.height
	missing.position=edge
	var d=pl.cam.global_position-edge
	missing.rotation.y=atan2(d.x,d.z)
	mat.set_shader_parameter("reveal",1. if pl.lamp.visible and aligned() else .18)
	stars.rotation.y=sin(.27*b.t)*.137
	for i in lights.size():
		var a=lights[i]
		var dist=edge.distance_to(a.position)
		if i>=extinguished:
			a.scale=Vector3.ONE*(.09+.91*smoothstep(1.4,5.9,dist))
			a.visible=dist>1.58
		curtains[i].rotation.y=atan2(edge.x-a.position.x,edge.z-a.position.z)+.29*sin(b.t+i)
		curtains[i].scale.z=1.29+.64*cos(b.t*2.+i)
	if pl.position.z< -39.:
		g.env.ambient_light_energy=.28-.046*extinguished
		g.sun_light.light_energy=.17-.032*extinguished
		if g.opts.fog: g.env.fog_density=.025
		for lamp in w.lights:
			if lamp[0].position.z< -40.:
				lamp[0].light_energy=lamp[1]*.3*smoothstep(2.,7.,lamp[0].position.distance_to(edge))*(1.-.25*extinguished)
	lash(dt)

func clue():
	match mode:
		"drift": return g.l("Острови розходяться · стеж за кільцями","The islands split · watch the rings")
		"mark": return (key("lamp")+" · " if g.player.lamp.visible else "")+g.l("Розітни слід на камені","Cut the scar on the stone")
		"dusk": return key("guard")+g.l(" · До середнього кільця"," · Return to the middle ring")
		"lure": return g.l("Затримайся в останньому промені","Stay in the last ray")
		"own": return (key("lamp")+" · " if g.player.lamp.visible else "")+g.l("Глянь униз і розітни власну тінь","Look down and cut your shadow")
	if b.phase==2 and flat(g.player.position-rocks[current].position).length()>2.63:
		if absf(g.player.position.x)>6.: return key("guard")+g.l(" · Назад до середнього кільця"," · Back to the middle ring")
		return key("guard")+(g.l(" · На західний острів"," · To the west shard") if current==1 else g.l(" · На східний острів"," · To the east shard"))
	if g.player.cam.global_position.distance_to(edge)>=10.9: return g.l("Підійди до руїни, де гаснуть зорі","Approach the ruin where the stars vanish")
	if not g.player.lamp.visible: return key("lamp")+g.l(" · Ліхтар покаже край пітьми"," · Reveal the rim with your lantern")
	return key("attack")+g.l(" · Спалах на краю тіні"," · Flash at the shadow edge")

func close():
	for x in [missing,arm,ray,ghost]+scars+curtains: x.hide()
	rocks[0].hide()
	for collider in rocks[0].get_child(0).bodies: collider.collision_layer=0
	for light in lights:
		light.show()
		light.scale=Vector3.ONE
	for lamp in w.lights: lamp[0].light_energy=lamp[1]
