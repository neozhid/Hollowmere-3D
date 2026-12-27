extends "res://descent.gd"
## A chapter owns its layout, trials and room dressing. The grotto and these
## routes share only the welded room shell and the path to the arena.
var chapter=0
var wards={}
var stations={}
var relic_room
var rest_room
var sunken=[]
var jumps=[]
var haze_time=0.
var biome_time=0.
var pressure=0.
var mist_cd=0.
var secret_id
var stage=[]
var wing={}
const HOME=Vector2i(0,10)
const BLACK=Color("13162a")

func configure(world):
	w=weakref(world)
	chapter=world.index
	path_side=world.flip
	rng.seed=world.rng.seed+911
	ramp_start=HOME
	match chapter:
		1:
			# Ossuary: sunken nave, two cloisters, a rear burial gallery.
			trail([[0,10],[0,9],[-1,9],[-1,8],[0,8],[0,7],[0,6],[0,5],[0,4],[1,4],[1,3],[0,3],[0,2],[0,1],[0,0]])
			trail([[-1,8],[-2,8],[-3,8],[-3,7],[-3,6],[-2,6],[-1,6],[0,6]])
			trail([[0,8],[1,8],[2,8],[2,7],[1,7],[1,6],[1,5],[2,5],[2,4],[1,4]])
			trail([[-2,6],[-2,5],[-2,4],[-1,4],[0,4]])
			trail([[0,2],[-1,2],[-2,2],[-2,1]])
			focus([-3,6],[2,5],[0,6],[-2,1],[-2,4])
		2:
			# Refraction: a switchback splitting around a high geode.
			trail([[0,10],[1,10],[1,9],[1,8],[0,8],[-1,8],[-1,7],[-1,6],[0,6],[0,5],[0,4],[-1,4],[-1,3],[-1,2],[0,2],[0,1],[0,0]])
			trail([[-1,8],[-2,8],[-2,7],[-3,7],[-3,6],[-3,5],[-2,5],[-2,4],[-1,4]])
			trail([[1,8],[2,8],[2,7],[3,7],[3,6],[3,5],[3,4],[2,4],[2,5],[1,5],[0,5]])
			trail([[2,4],[2,3],[2,2],[1,2],[0,2]])
			trail([[-1,2],[-2,2],[-2,1],[-2,0]])
			focus([-3,5],[3,4],[0,5],[-2,0],[2,7])
		3:
			# Inverted forest: terraces around the hollow trunk.
			trail([[0,10],[0,9],[0,8],[1,8],[1,7],[0,7],[0,6],[-1,6],[-1,5],[0,5],[1,5],[1,4],[0,4],[0,3],[0,2],[-1,2],[-1,1],[0,1],[0,0]])
			trail([[0,9],[-1,9],[-2,9],[-2,8],[-2,7],[-3,7],[-3,6],[-3,5],[-2,5],[-1,5]])
			trail([[1,7],[2,7],[2,6],[3,6],[3,5],[3,4],[3,3],[2,3],[1,3],[1,4]])
			trail([[-2,5],[-2,4],[-2,3],[-1,3],[0,3]])
			trail([[0,2],[1,2],[1,1],[2,1]])
			focus([-3,7],[3,3],[0,6],[2,1],[-2,3])
	cells[Vector2i.ZERO].doors[N]=2.18
	cells[HOME].style="entry"
	cells[HOME].r=8.3
	world.spawn_point=point(HOME)+Vector3(0,.17,2.57)

func vec(v): return Vector2i(v[0],v[1])

func trail(seq):
	for v in seq:
		var id=vec(v)
		if id in cells: continue
		var h=height_for(id)
		var style="dark" if (id.y+abs(id.x)+chapter)%5==1 else "gallery"
		cell(id.x,id.y,h,style,rand_size(4.88,7.53))
	route(seq)

func height_for(id):
	var slope=3.5
	var side=float(id.x)
	if chapter==1: return id.y*3.+side*1.25+absf(side)*1.5
	if chapter==2: return id.y*3.7+absf(side)*2.9
	if chapter==3: return id.y*4.2+absf(side)*4.4
	return id.y*slope+absf(side)*2.

func focus(west,east,rest,vault,high):
	wing={"west":vec(west),"east":vec(east)}
	rest_room=vec(rest)
	secret_id=vec(vault)
	relic_room=vec(high)
	for label in wing:
		cells[wing[label]].style="trial"
		cells[wing[label]].r=8.
	for id in [rest_room,secret_id,relic_room]:
		cells[id].r=7.85
		cells[id].style="sanctum"
	cells[Vector2i.ZERO].style="threshold"

func layer(id):
	return 0 if id.y>=7 else 1 if id.y>=3 else 2

func in_void(p): return false
func rift(): pass

func room_key(id): return "%d/room%d.%d"%[chapter,id.x,id.y]

func embellish(id,m):
	var a=w.get_ref()
	var c=cells[id]
	var r=c.r
	var style=c.style
	var caps=part(m.position)
	if style in ["entry","threshold","sanctum"]:
		a.arch(m.position-Z*3.2,2.34,3.12)
	if not dark(m.position):
		a.add_light(m.position+U*3.76,a.aura if style!="trial" else a.sun,r*2.,2.91)
	if id==rest_room or id==relic_room or style=="trial":
		a.anchor(m.position+U*5.2-X*1.65)
	for k in 8:
		var dir=Vector3.RIGHT.rotated(U,(k+.5)*TAU/8.)
		var q=dir*r*.86
		if minf(absf(q.x),absf(q.z))<2.32: q=Vector3(sign(q.x),0,sign(q.z))*r*.59
		var h=rand_size(1.43,4.3) if r>6. else rand_size(.91,2.57)
		if chapter==1:
			var top=q+U*(h+1.11)
			m.rod(q-U*.51,top,.56,.39,a.rock.lightened(.18),6)
			m.rod(top-U*.24,top+U*.11,.51,.64,BRASS,6)
			if k%2==0:
				var z=q*.91+U*2.3
				m.rod(z,z+U*7.,.019,.026,Color("d3bcdd"),4)
				m.gem(z,Vector3(.39,.92,.39),Color("baacc6"),7,.13)
				for i in 3: m.ring(z+U*(i-1)*.24,.396,.026,Color("817699"),7,true)
			else:
				m.gem(q+U*.41,Vector3(.64,.52,.73),a.flora.darkened(.28),6,.28)
				caps.gem(q*.88+U*.67,Vector3(.1,.155,.1),a.sun,5)
		elif chapter==2:
			for j in 3:
				var stem=q+dir.cross(U)*(j-1)*.41
				var top=stem+U*h*(1.+.17*j)+dir*(j-1)*.72
				m.rod(stem-U*.53,top,.51,.34,a.flora.lerp(a.rock,.17*j+.23),5)
				caps.rod(top,top+U*.89+dir*(j-1)*.29,.34,.014,a.aura if j<2 else a.sun,5)
				m.ring(stem+U*.11,.65,.05,BRASS,6,true)
		elif chapter==3:
			for j in 3:
				var q1=q+dir.cross(U)*(j-1)*.65
				var top=q1+U*h*(1. if j==1 else .42)
				var rad=.97 if j==1 else .45
				m.rod(q1-U*.23,top,.17,.12,Color("deab85"),7)
				m.gem(top+U*.13,Vector3(rad,.62*rad,rad),a.flora if k%2 else a.sun,9,.14)
				caps.rod(top-U*.19,top-U*.1,rad*.76,rad*.94,a.aura,9)
				if j==1:
					for l in 4:
						var s=top+X.rotated(U,l*TAU/4.)*rad*.7
						caps.rod(s,s-U*rand_size(.3,.87),.023,.012,a.aura,4)
	if chapter==1:
		for k in [-1,1]: a.weave(m,Vector3(k*r*.48,3.27,-r*.68),1.7)
	if chapter==2 and r>6.:
		caps.ring(U*4.5,2.88,.04,a.sun,6,true)
		for k in 6:
			var v=Vector3.RIGHT.rotated(U,k*PI/3.)*2.88
			m.rod(v+U*4.48,v+U*7.6,.029,.03,BRASS)
			caps.gem(v+U*4.44,Vector3(.139,.6,.136),a.aura,4)
	m.finish()
	for d in c.doors:
		var v=axis(d)
		var mark=v*3.24+v.cross(U)*(c.doors[d]+.24)
		caps.gem(mark+U*1.21,Vector3(.112,.245,.112),a.sun if d==N else a.aura,5)
		m.rod(mark-U*.28,mark+U*1.12,.084,.063,BRASS,5)
		if d==N:
			caps.tri(v*3.22+U*.042,v*2.86+X*.18+U*.042,v*2.86-X*.18+U*.042,a.sun)
	if chapter==3 and id==relic_room:
		var point1=m.position-X*1.8
		jumps.append(point1)
		m.rod(-X*1.8,-X*1.8+U*.19,.87,.94,a.flora,10)
		caps.ring(-X*1.8+U*.22,.72,.058,a.aura,10,true)
		for j in 3: caps.ring(-X*1.8+U*(.58+.39*j),.34-j*.083,.017,a.aura,9,true)
	for j in 24: caps.gem(Vector3(rand_size(-r,r),rand_size(.21,5.),rand_size(-r,r)),Vector3.ONE*.019,a.aura,3)
	caps.finish(1.39)

func quests():
	var a=w.get_ref()
	a.camp(point(HOME)+Vector3(2.36,0,1.86),"home")
	a.camp(point(rest_room)+Vector3(-2.21,0,2.42),"village")
	a.pickup("journal",point(HOME)+X*1.33,16)
	a.chest("ford",point(HOME)-X*3.21+Z*2.71)
	a.chest("cache",point(rest_room)+X*3.24+Z*2.8)
	var ledge=point(relic_room)-X*4.21
	var rise=3.46 if chapter==3 else 1.88
	a.rod(ledge-U*.66,ledge+U*rise,1.75,1.72,a.rock.lightened(.13),8)
	a.solid(ledge+U*(rise*.5),Vector3(2.74,rise,2.72))
	a.chest("loft",ledge+U*rise)
	a.anchor(ledge+U*(rise+2.82))
	var q=point(secret_id)
	var m=a.mark("crack","wall",q-Z*1.23)
	m.box(U*1.63,Vector3(5.9,3.56,.64),a.rock.lightened(.15),0,true)
	m.finish()
	for i in 6:
		m.rod(Vector3((i%2)*.3,.38+i*.39,.34),Vector3(((i+1)%2)*.3,.77+i*.39,.34),.041,.039,a.aura,4)
	m.finish(1.47)
	a.chest("hoard",q-Z*3.04)
	for name1 in wing:
		var p=point(wing[name1])
		a.shrine(name1,p-Z*3.41)
		station(name1,p)
		a.pickup("supply"+name1,p+X*3.+Z*2.26,2 if name1=="west" else 1)
	arena(a)

func arena(a):
	var m=part(a.MID)
	var lights=part(a.MID)
	for j in 8:
		var d=X.rotated(U,(j+.5)*PI*.25)
		var v=d*11.76
		match chapter:
			1:
				m.rod(v,v+U*8.2,.73,.38,a.rock.lightened(.14),6)
				m.rod(v+U*8.2,U*10.,.059,.035,Color("dcc2f9"))
				m.gem(v*.9+U*5.1,Vector3(.62,1.55,.62),Color("bdafce"))
				lights.rod(v+U*8.2,v.rotated(U,PI*.25)+U*8.2,.036,.036,a.aura)
			2:
				m.rod(v-U,v+U*5.3,.93,.49,a.flora,6)
				lights.rod(v+U*5.3,v*.86+U*7.,.5,.02,a.aura,6)
				lights.ring(v+U*4.32,1.13,.055,a.sun,6)
			3:
				m.rod(v,v+U*5.,.72,.31,Color("d39d74"))
				m.gem(v+U*5.4,Vector3(2.41,1.5,2.41),a.flora,8,.19)
				lights.rod(v+U*4.71,v+U*4.91,1.61,2.11,a.aura,9)
				m.rod(v,U*.11+d*2.65,.14,.06,a.rock.lightened(.15))
	m.finish()
	lights.finish(1.3)

func paths():
	var a=w.get_ref()
	var list=a.uniforms[10]
	var count=0
	for id in cells:
		if id in [HOME,secret_id,rest_room,Vector2i.ZERO]: continue
		var p=point(id)
		if count%3!=1 or id in wing.values():
			var kind=list[count%list.size()]
			a.monster_sites.append([p+U*.21+X*1.27,kind])
			if cells[id].r>7.4 and id!=relic_room:
				a.monster_sites.append([p+U*.21-X*1.73+Z*1.84,list[(count+1)%list.size()]])
		if count%7==2: a.pickup("shard"+str(count),p+X*2.31-Z*1.66,5)
		count+=1

func station(label,p):
	var a=w.get_ref()
	var id="switch_"+label
	var m=a.mark(id,"switch",p+X*(-2.25 if label=="west" else 2.25))
	var core=m.at(U*1.48)
	stations[label]=core
	m.rod(Vector3.ZERO,U*.39,.87,.57,a.rock.lightened(.24),7)
	m.rod(U*.27,U*1.27,.28,.16,BRASS)
	match chapter:
		1:
			a.weave(m,U*1.74,1.36)
			core.gem(Vector3.ZERO,Vector3(.37,.56,.37),a.sun)
			core.ring(Vector3.ZERO,.71,.035,a.aura,8)
		2:
			core.rod(-U*.51,U*.41,.49,.04,a.aura,3)
			core.rod(Vector3.ZERO,Vector3.FORWARD*3.,.041,.02,a.sun)
			core.gem(Vector3.FORWARD*3.,Vector3(.16,.16,.16),GOLD)
			for k in 4:
				m.rod(U*.29+Z.rotated(U,k*PI*.5),U*.53+Z.rotated(U,k*PI*.5),.083,.063,BRASS,6)
		3:
			for j in 6:
				var d=X.rotated(U,j*PI/3.)
				m.rod(d*.34,U*1.22+d*.67,.14,.072,a.flora)
				core.gem(d*.52,Vector3(.23,.41,.23),a.sun,6)
			core.ring(Vector3.ZERO,.91,.031,a.aura,14)
	m.finish()
	core.finish(1.55)

func sync(bag):
	for label in stations:
		var id="switch_"+label
		var core=stations[label]
		if not is_instance_valid(core): continue
		if chapter==2:
			var a=w.get_ref()
			var p=a.table[label].pos+U*1.95
			var offset=turns(bag,label)
			core.look_at(p,U)
			core.rotate_y(offset*PI*.5)
		if solved(bag,label): core.visible=false

func turns(bag,label):
	return int(bag.clues.get(str(chapter)+"/turn/"+label,1+(bag.seed_value+(1 if label=="west" else 2))%3))
func solved(bag,label):
	return (str(chapter)+"/switch_"+label) in bag.opened
func clue(g,label):
	if solved(g.bag,label): return ""
	match chapter:
		1: return g.l("Розітни вузол або влуч крюком","Cut or hook the silk knot")
		2: return g.l("Спрямуй промінь призми на печатку","Aim the prism at the seal")
		3: return g.l("Освіти споровий вузол спалахом","Flash the spore node")
	return ""

func hint(g,id):
	match chapter:
		1: return g.l("Зрізати павутину","Cut silk")
		2: return g.l("Повернути призму","Rotate prism")
		3: return g.l("Спалах ліхтаря біля вузла","Flash the node")
	return ""

func use_switch(g,id,method):
	var label=id.trim_prefix("switch_")
	var key=g.key_for(id)
	var p=g.world.table[id].pos+U*1.48
	if not g.access(id): return
	match chapter:
		1:
			if method=="use" and g.player.lamp.visible:
				g.toast(clue(g,label))
				return
		2:
			var n=turns(g.bag,label)-1
			g.bag.clues[g.key_for("turn/"+label)]=n
			sync(g.bag)
			g.sound("clash",p)
			if n>0: return
			g.line(p,g.world.table[label].pos+U*1.95,GOLD,2.2)
		3:
			if method!="flash":
				g.toast(clue(g,label))
				return
	g.sound("seal",p)
	g.spark(p,GOLD)
	g.bag.opened.append(key)
	g.world.table[id].mesh.queue_free()
	g.nearby=""
	g.toast(g.l("Торкнися печатки","Touch the seal"),1.6)
	g.save()

func tool(g,origin,dir,dist,limit,method):
	if chapter not in [1,3]: return false
	if chapter==3 and method!="flash": return false
	for label in wing:
		var id="switch_"+label
		if not g.access(id): continue
		var p=g.world.table[id].pos+U*1.48
		var d=p-origin
		if d.length()<=dist+.58 and d.normalized().dot(dir)>limit and g.clear(origin,p):
			use_switch(g,id,method)
			return true
	return false

func update(g,dt):
	biome_time+=dt
	mist_cd-=dt
	var pl=g.player
	if pl.position.z< -9.: return
	var id=locate(pl.position)
	if not id in cells: return
	if chapter==3:
		for p in jumps:
			if pl.is_on_floor() and p.distance_to(pl.position)<.93 and mist_cd<=0:
				pl.velocity.y=13.4
				pl.jump_count=1
				pl.grace=0.
				mist_cd=1.
				g.sound("jump")
		for label in wing:
			if id==wing[label] and not solved(g.bag,label) and mist_cd<=0 and sin(biome_time*1.7)>.77:
				var q=point(id)
				g.patch(q+U*.1,2.32,2.4,"poison")
				mist_cd=3.1
	elif chapter==1 and cells[id].style=="dark" and mist_cd<=0:
		g.patch(point(id)+U*.12,1.73,5.2,"web")
		mist_cd=9.

func guide(g):
	var id=locate(g.player.position)
	for label in wing:
		if id==wing[label] and g.access(label):
			var msg=clue(g,label)
			return msg if msg!="" else g.l("Торкнися печатки","Touch the seal")
	var route=g.l("Захід і схід","West and east")
	if not g.access("west"): route=g.l("На схід","Go east")
	elif not g.access("east"): route=g.l("На захід","Go west")
	return route+"   ·   "+[["",""],["Вузли павутини","Silk knots"],["Призми","Prisms"],["Вузли грибниці","Spore nodes"]][chapter][g.opts.lang]
