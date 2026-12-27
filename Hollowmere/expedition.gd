extends "res://descent.gd"
## A chapter owns its layout, trials and room dressing. The grotto and these
## routes share only the welded room shell and the path to the arena.
var chapter=0
var hearths=[]
var currents={}
var crossings=[]
var bending={}
var pads={}
var ice=[]
var slip=false
var ice_cooldown=0.
var safe_step=0.
var cooled_id=null
var stations={}
var relic_room
var rest_room
var warm_spots={}
var jumps=[]
var biome_time=0.
var pressure=0.
var mist_cd=0.
var secret_id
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
		4:
			# Wind-carved ice terraces. Optional lower tunnel between the two courts.
			trail([[0,10],[0,9],[1,9],[1,8],[1,7],[0,7],[0,6],[0,5],[-1,5],[-1,4],[0,4],[0,3],[0,2],[1,2],[1,1],[0,1],[0,0]])
			trail([[0,9],[-1,9],[-2,9],[-2,8],[-2,7],[-3,7],[-3,6],[-3,5],[-3,4],[-2,4],[-1,4]])
			trail([[1,9],[2,9],[3,9],[3,8],[3,7],[2,7],[2,6],[2,5],[3,5],[3,4],[3,3],[2,3],[1,3],[0,3]])
			trail([[-2,7],[-1,7],[0,7]])
			trail([[0,5],[1,5],[2,5]])
			trail([[-1,4],[-1,3],[-1,2],[-2,2],[-2,1]])
			focus([-3,5],[3,4],[0,7],[-2,1],[3,8])
			ice=[vec([-2,8]),vec([-3,6]),vec([1,8]),vec([2,5]),vec([2,3]),vec([0,2]),vec([-1,3]),vec([0,6])]
		5:
			# Two hydraulic circuits meet under the old foundry.
			trail([[0,10],[-1,10],[-1,9],[-1,8],[0,8],[0,7],[1,7],[1,6],[1,5],[0,5],[0,4],[0,3],[-1,3],[-1,2],[-1,1],[0,1],[0,0]])
			trail([[-1,9],[-2,9],[-3,9],[-3,8],[-3,7],[-3,6],[-2,6],[-2,5],[-1,5],[0,5]])
			trail([[-2,6],[-2,7],[-1,7],[0,7]])
			trail([[0,8],[1,8],[2,8],[3,8],[3,7],[3,6],[3,5],[3,4],[2,4],[1,4],[0,4]])
			trail([[3,6],[2,6],[1,6]])
			trail([[-2,5],[-3,5],[-3,4],[-3,3]])
			trail([[2,4],[2,3],[2,2],[1,2],[1,1],[0,1]])
			focus([-3,7],[3,5],[0,5],[-3,3],[2,2])
			for z in [[-3,8],[-3,6],[-2,6],[-2,5],[-1,5],[-1,2]]: currents[vec(z)]="west"
			for z in [[3,6],[3,4],[2,4],[1,4],[1,1]]: currents[vec(z)]="east"
		6:
			# A broken staircase around a central gravitational well.
			trail([[0,10],[0,9],[0,8],[0,7],[1,7],[1,6],[1,5],[0,5],[0,4],[-1,4],[-1,3],[0,3],[0,2],[0,1],[0,0]])
			trail([[0,9],[-1,9],[-2,9],[-2,8],[-2,7],[-3,7],[-3,6],[-3,5],[-3,4],[-2,4],[-1,4]])
			trail([[0,7],[-1,7],[-1,6],[-1,5],[0,5]])
			trail([[1,7],[2,7],[2,8],[3,8],[3,7],[3,6],[3,5],[3,4],[3,3],[2,3],[2,2],[1,2],[0,2]])
			trail([[1,5],[2,5],[3,5]])
			trail([[-2,4],[-2,3],[-2,2],[-2,1]])
			focus([-3,5],[3,3],[0,5],[-2,1],[3,8])
			for z in [[0,8],[-2,8],[-3,6],[1,6],[3,6],[3,4],[0,1]]:
				var span_id=vec(z)
				cells[span_id].style="bridge"
				for d in [N,S]:
					cells[span_id].doors[d]=1.65
					cells[span_id+d].doors[-d]=1.65
				crossings.append(span_id)
			bending={vec([-2,7]):"west",vec([-2,4]):"west",vec([2,5]):"east",vec([2,3]):"east"}
			pads={vec([-3,5]):vec([0,5]),vec([3,3]):vec([0,3])}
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
	if chapter==4: return id.y*3.43+absf(side)*2.75+sin(id.y*PI*.5)*1.2
	if chapter==5: return id.y*3.66+side*2.-absf(side)*1.7
	if chapter==6: return id.y*4.8+absf(side)*4.3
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

func in_void(p):
	return chapter==6 and locate(p) in crossings and p.y<elevation(p.x,p.z)-2.3
func rift(): pass

func room_key(id): return "%d/room%d.%d"%[chapter,id.x,id.y]

func embellish(id,m):
	var a=w.get_ref()
	var c=cells[id]
	var r=c.r
	var style=c.style
	var caps=part(m.position)
	if style=="bridge":
		shaft(m,caps,id)
		return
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
		elif chapter==4:
			var peak=q+U*h+dir*.46
			m.rod(q-U*.3,peak,.52,.14,a.flora.lerp(a.rock,.33),5)
			caps.rod(peak,peak+U*.46,.14,.01,a.aura,5)
			m.rod(q+U*6.6,q+U*(4.74-h*.26),.46,.01,a.floor_tint,5)
			m.gem(q+U*.14,Vector3(1.21,.48,.86),Color("d7ebed"),7,.23)
		elif chapter==5:
			var high=q+U*(h+1.58)
			m.rod(q-U*.3,high,.72,.65,a.rock.darkened(.35),6)
			for v in [high-U*.33,q+U*.51]:
				m.rod(v,v+U*.18,.77,.77,BRASS,6)
			caps.rod(high,high+U*.26,.66,.55,a.sun,6)
			for j in 2:
				var t=q+dir.cross(U)*(j-.5)*.92
				m.rod(t-U*.19,t+U*1.45,.18,.18,BRASS,6)
				caps.rod(t+U*1.41,t+U*1.67,.19,.15,a.flora,6)
		elif chapter==6:
			var v=q+U*(h+.8)
			m.rod(v,v+U*2.,.72,.2,a.flora.darkened(.48),5)
			m.rod(v,v-U*1.14,.72,.01,a.rock,5)
			caps.ring(v,.78,.038,a.aura,5,true)
			for j in 3: caps.gem(q+U*(.5+j*.46),Vector3(.11,.19,.11),a.sun,4)
	if chapter>=4: terrain(m,caps,id)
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
	var ledge=point(relic_room)+(X if W in cells[relic_room].doors else -X)*4.21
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
			4:
				var peak=v+U*(6.1 if j%2 else 8.4)
				m.rod(v-U,peak,.78,.44,a.flora,5)
				m.rod(peak,peak*.81+U*3.,.44,.015,Color("d4efff"),5)
				lights.rod(peak,peak.rotated(U,PI*.25),.066,.09,a.aura,6)
				lights.ring(v+U*1.2,.95,.052,a.aura,6,true)
			5:
				for s in [-1,1]:
					var col=v+d.cross(U)*s*.9
					m.rod(col,col+U*6.,.55,.46,a.rock,6)
					m.rod(col+U*5.3,col+U*5.7,.71,.71,BRASS)
				m.rod(v+U*5.+d.cross(U),v+U*5.-d.cross(U),.34,.34,BRASS)
				lights.rod(v+U*.12,v+U*4.95,.52,.29,a.flora,6)
				lights.rod(v*.93+U*.05,v.rotated(U,PI*.25)*.93+U*.05,.061,.057,a.sun,5)
			6:
				var star=v+U*(4.2 if j%2 else 6.9)
				m.gem(star,Vector3(1.03,2.31,1.03),a.flora.darkened(.38),5)
				lights.ring(star,1.44,.054,a.sun,9,true)
				lights.rod(star,star.rotated(U,PI*.25),.029,.029,a.aura,5)
				lights.gem(v+U*1.2,Vector3(.14,.38,.14),a.aura)
	if chapter==6:
		for i in 3: lights.ring(U*(9.3+i*.48),3.1+i*1.3,.065,a.aura,16,true)
	m.finish()
	lights.finish(1.3)

func paths():
	var a=w.get_ref()
	var list=a.uniforms[10]
	var count=0
	for id in cells:
		if id in crossings or id in [HOME,secret_id,rest_room,Vector2i.ZERO]: continue
		var p=point(id)
		if count%3!=1 or id in wing.values():
			var kind=list[count%list.size()]
			if id in wing.values():
				var flank=1. if id==wing.west else -1.
				a.monster_sites.append([p+U*.21+X*flank*2.03-Z*2.4,kind])
				a.monster_sites.append([p+U*.21+X*flank*3.43+Z*2.74,list[(count+1)%list.size()]])
				count+=1
				continue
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
		4:
			m.rod(U*1.11,U*1.58,.36,.74,BRASS,9)
			core.ring(U*.12,.75,.046,a.aura,9,true)
			for j in 5:
				var tip=X.rotated(U,j*TAU/5.)*.38
				core.rod(tip,tip+U*(.63+j*.143),.21,.012,a.flora,5)
		5:
			m.rod(U*1.14,U*2.26,.19,.16,BRASS)
			core.ring(U*.31,.79,.097,a.sun,10)
			for j in 6: core.rod(U*.31,U*.31+X.rotated(Z,j*PI/3.)*.79,.043,.043,BRASS,5)
		6:
			for i in 3:
				var d=U*.46
				var r=.47+i*.31
				core.ring(d,r,.041,a.aura if i%2 else a.sun,6+i*2)
			core.gem(U*.46,Vector3(.28,.4,.28),a.sun,6)
	m.finish()
	core.finish(1.55)

func sync(bag):
	for id in warm_spots:
		var rec=warm_spots[id]
		var open=solved(bag,rec.label)
		rec.glow.visible=open
		if rec.has("heat"): rec.heat.visible=not open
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
		4: return g.l("Розтопи кригу спалахом ліхтаря","Melt the ice with a lantern flash")
		5: return g.l("Відкрий шлюз · спусти гарячу воду","Turn the valve to vent the heat")
		6: return g.l("Зачепи серцевину крюком","Hook the core of the distortion")
	return ""

func hint(g,id):
	match chapter:
		1: return g.l("Зрізати павутину","Cut silk")
		2: return g.l("Повернути призму","Rotate prism")
		3: return g.l("Спалах ліхтаря біля вузла","Flash the node")
		4: return g.l("Розтопити кригу спалахом","Flash the brazier")
		5: return g.l("Повернути вентиль","Turn valve")
		6: return g.l("Влучити крюком у серцевину","Hook the core")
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
		5:
			var n=int(g.bag.clues.get(g.key_for("counter/"+label),2))-1
			g.bag.clues[g.key_for("counter/"+label)]=n
			stations[label].rotation.z+=PI*.5
			if n>0:
				g.sound("stone",p)
				g.toast(g.l("Тиск впав · поверни ще раз","Pressure dropping · turn again"))
				return
		6:
			if method!="hook":
				g.toast(clue(g,label))
				return
		3,4:
			if method!="flash":
				g.toast(clue(g,label))
				return
	g.sound("seal",p)
	g.spark(p,GOLD)
	g.bag.opened.append(key)
	sync(g.bag)
	if chapter==4:
		g.player.cold=0.
		pressure=0.
	g.world.table[id].mesh.queue_free()
	g.nearby=""
	g.toast(g.l("Торкнися печатки","Touch the seal"),1.6)
	g.save()

func tool(g,origin,dir,dist,limit,method):
	if chapter not in [1,3,4,6]: return false
	if chapter in [3,4] and method!="flash": return false
	if chapter==6 and method!="hook": return false
	for label in wing:
		var id="switch_"+label
		if not g.access(id): continue
		var p=g.world.table[id].pos+U*1.48
		var d=p-origin
		var contact=d.length()<=dist+.58 and d.normalized().dot(dir)>limit
		if method=="hook": contact=Geometry3D.get_closest_point_to_segment(p,origin,origin+dir*dist).distance_to(p)<.62
		if contact and g.clear(origin,p):
			use_switch(g,id,method)
			return true
	return false

func update(g,dt):
	biome_time+=dt
	mist_cd-=dt
	var pl=g.player
	slip=false
	if pl.position.z< -9.:
		pressure=0.
		return
	var id=locate(pl.position)
	if not id in cells: return
	if chapter==4: frost(g,pl,id,dt)
	elif chapter==5: foundry(g,pl,id,dt)
	elif chapter==6: distortion(g,pl,id,dt)
	elif chapter==3:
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
	return route+"   ·   "+[["",""],["Вузли павутини","Silk knots"],["Призми","Prisms"],["Вузли грибниці","Spore nodes"],["Жаровні","Braziers"],["Шлюзи","Sluices"],["Викривлення","Distortions"]][chapter][g.opts.lang]

# A vault spans the full depth of each bridge, with sealed end walls around
# the two common ramp openings. The void below is never a combat shortcut.
func shaft(m,glow,id):
	var a=w.get_ref()
	m.box(U*13.1,Vector3(18.,.72,18.),BLACK,0,true)
	m.box(-U*21.,Vector3(18.,.72,18.),BLACK)
	for side in [-1,1]:
		m.box(X*8.81*side-U*4.,Vector3(.57,35.,18.),BLACK,0,true)
		var mouth=Z*side*8.9+U*edge(id,Vector2i(0,side))
		m.box(mouth-U*12.05,Vector3(18.,24.,.32),BLACK,0,true)
		m.box(mouth+U*11.1,Vector3(18.,14.3,.32),BLACK,0,true)
		for sign1 in [-1,1]:
			m.box(mouth+X*sign1*5.32+U*2.,Vector3(7.4,4.14,.28),BLACK,0,true)
		for i in 6:
			var base=X*side*rand_size(4.43,7.47)+Z*(i*2.6-6.53)+U*rand_size(-8.2,5.8)
			m.gem(base,Vector3(1.19,3.8,.94),a.flora.darkened(.63),5,.28)
			glow.ring(base,1.19,.037,a.aura,7,true)
			glow.rod(base+U*3.65,base+U*7.3,.025,.01,a.sun,4)
	for j in 63:
		glow.gem(Vector3(rand_size(-7.,7.),rand_size(-16.,8.),rand_size(-8.,8.)),Vector3.ONE*.032,a.aura,4)
	a.add_light(m.position+U*4.35,a.aura,12.,3.43)
	glow.finish(1.45)

func brazier(m,pos,conditional):
	var a=w.get_ref()
	var flame=part(m.position+pos)
	m.rod(pos-U*.21,pos+U*.68,.39,.27,BRASS)
	m.rod(pos+U*.67,pos+U*.98,.32,.67,Color("633949"))
	for i in 5:
		var v=X.rotated(U,i*TAU/5.)*.32+U*.95
		flame.rod(v,v+U*rand_size(.41,1.13),.24,.012,Color("ff862b"),5)
	flame.rod(U*.93,U*2.2,.41,.04,GOLD,6)
	flame.ring(U*.046,2.53,.035,GOLD,16,true)
	flame.finish(1.57)
	if conditional: return flame
	a.add_light(flame.position+U*1.56,GOLD,6.,2.6)
	hearths.append(flame.position)
	return flame

func terrain(m,caps,id):
	var a=w.get_ref()
	if chapter==4:
		if id in wing.values():
			var label=wing.find_key(id)
			var spot=Vector3(-2.25 if label=="west" else 2.25,.6,0)
			warm_spots[id]={"glow":brazier(m,spot,true),"label":label}
		elif id in ice:
			var sheet=part(m.position)
			sheet.rod(U*.013,U*.031,3.21,3.2,Color("87c9ed"),12)
			sheet.finish(1.12,false,.79)
			for i in 5:
				var edge1=X.rotated(U,i*TAU/5.)*3.15+U*.046
				var p=edge1*.76+edge1.cross(U)*.13
				p.y=.046
				caps.rod(edge1,p,.028,.016,a.aura,4)
				caps.rod(p,edge1*.57+U*.028,.017,.008,a.aura,4)
		elif id in [HOME,rest_room,Vector2i.ZERO] or (id.y+absi(id.x))%3==1:
			brazier(m,Vector3(2.21 if id!=HOME else -2.21,0,-1.72),false)
	elif chapter==5:
		if id in currents:
			var hot=part(m.position)
			var cool=part(m.position)
			basin(hot,2.16,true)
			basin(cool,2.16,false)
			warm_spots[id]={"heat":hot,"glow":cool,"label":currents[id]}
		elif id in wing.values() or id==rest_room or id==relic_room:
			for side in [-1,1]:
				var q=X*side*2.81+Z*2.36
				basin(part(m.position+q),1.33,false)
				m.rod(q+Z*.85-U*.16,q+Z*.85+U*2.5,.24,.23,BRASS)
				m.rod(q+Z*.85+U*2.45,q+U*2.45,.26,.22,BRASS)
				caps.rod(q+U*2.41,q+U*.14,.15,.28,Color("59c8ee"),6)
	elif chapter==6:
		if id in bending:
			var v=part(m.position+U*1.02)
			v.gem(Vector3.ZERO,Vector3(.62,.81,.62),BLACK,6)
			v.ring(Vector3.ZERO,.74,.053,a.sun,9)
			for j in 3: v.ring(U*(j*.23-.29),1.+.24*j,.023,a.aura,9,true)
			v.finish(1.13)
			warm_spots[id]={"label":bending[id],"glow":part(m.position),"heat":v}
		if id in pads:
			var q=part(m.position+Z*2.61)
			for j in 4: q.ring(U*(.068+j*.087),.72+j*.114,.055,a.aura,11,true)
			q.finish(1.58)
			warm_spots[id]={"label":wing.find_key(id),"glow":q}

func basin(m,r,hot):
	var col=Color("ff7429") if hot else Color("4cc7ef")
	var end=X*r
	for i in range(1,17):
		var v=X.rotated(U,i*TAU/16.)*r*(1.+.084*sin(i*PI*.75))
		m.tri(U*.063,end+U*.063,v+U*.063,col)
		m.rod(end+U*.075,v+U*.075,.061,.061,GOLD if hot else MINT,5)
		end=v
	if hot: m.finish(1.23)
	else: stream_finish(m)

func frost(g,pl,id,dt):
	slip=id in ice and point(id).distance_to(pl.position)<3.2 and pl.is_on_floor()
	var warm=false
	for pos in hearths:
		if pl.position.distance_to(pos)<2.58: warm=true
	if id in warm_spots and warm_spots[id].glow.visible:
		warm=warm_spots[id].glow.position.distance_to(pl.position)<2.78
	pressure=clampf(pressure+dt*(-.74 if warm else .025 if pl.lamp.visible else .052),0.,1.)
	if warm: pl.cold=0.
	if pressure>=1. and mist_cd<=0:
		pl.hurt(4,null,"frost")
		mist_cd=3.7
		g.toast(g.l("Мороз · підійди до вогню","Freezing · seek a fire"),1.4)

func foundry(g,pl,id,dt):
	ice_cooldown-=dt
	safe_step-=dt
	var hot=false
	var wet=false
	if id in currents and pl.is_on_floor() and pl.grapple<=0. and point(id).distance_to(pl.position)<2.19:
		wet=solved(g.bag,currents[id])
		hot=not wet
		if hot and 4 in g.bag.abilities:
			if ice_cooldown<=0:
				ice_cooldown=5.5
				safe_step=1.6
				cooled_id=id
				g.patch(point(id)+U*.08,2.18,safe_step,"ice")
				g.sound("spell",pl.position,-5.)
			if cooled_id==id and safe_step>0.: hot=false
	elif id in wing.values() or id==rest_room or id==relic_room:
		for side in [-1,1]:
			if pl.is_on_floor() and (point(id)+X*side*2.81+Z*2.36).distance_to(pl.position)<1.33: wet=true
	pressure=clampf(pressure+dt*(1.49 if hot else -1.77 if wet else -.21),0.,1.)
	if wet: pl.burn=0.
	if hot and pressure>=.98 and mist_cd<=0:
		pl.hurt(7,null,"fire")
		mist_cd=1.32

func distortion(g,pl,id,dt):
	if id in bending and not solved(g.bag,bending[id]):
		var v=warm_spots[id].heat
		v.rotation.y+=dt*1.6
		var r=point(id)-pl.position
		r.y=0.
		if r.length()<5.4 and pl.dash<=0 and pl.grapple<=0:
			pl.velocity+=r.normalized().rotated(U,.84)*dt*28.
			slip=true
	if id in pads and solved(g.bag,wing.find_key(id)) and mist_cd<=0:
		var q=warm_spots[id].glow.position
		if pl.position.distance_to(q)<1.19:
			g.toast(g.l("Стрибок із кільця · короткий шлях","Jump from ring · shortcut"),.66)
			if Input.is_action_just_pressed("jump"):
				pl.position=point(pads[id])+U*.36
				pl.velocity=Vector3.ZERO
				pl.last_bank=pl.position
				mist_cd=1.46
				g.sound("seal")
