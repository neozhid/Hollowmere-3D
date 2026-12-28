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
var passage=preload("res://passage.gd").new()
var indicators={}
var rays={}
var fragments=[]
var inscription
var viewpoint
var script_light
var flow_arrows=[]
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
	if chapter==1: cells[Vector2i.ZERO].h=passage.lift_y
	cells[Vector2i.ZERO].r=8.46
	wild.plan(self,chapter,rng)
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

func mouth_to_arena():
	passage.build(self)

func in_void(p):
	if p.z< -9. and p.z> -13.2: return p.y< -1.61
	if locate(p) in wild.rooms: return wild.fallen(self,p)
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
	if style=="sanctum" and id!=secret_id:
		a.arch(m.position-Z*3.2,2.34,3.12)
	if not dark(m.position):
		a.add_light(m.position+U*3.76,a.aura if style!="trial" else a.sun,r*2.,2.91)
	if id==rest_room:
		a.anchor(m.position+U*5.2-X*1.65)
	for k in 4:
		var dir=Vector3.RIGHT.rotated(U,(k+.5)*TAU/4.+rand_size(-.082,.082))
		var q=dir*r*.84
		if minf(absf(q.x),absf(q.z))<2.35: q=Vector3(sign(q.x),0,sign(q.z))*maxf(2.47,r*.59)
		if (id==HOME or id==rest_room) and q.z>0.: continue
		if (id==secret_id or id==Vector2i.ZERO) and q.z<0.: continue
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
	if chapter==2 and r>6. and style!="trial" and id!=Vector2i.ZERO:
		caps.ring(U*4.5,2.88,.04,a.sun,6,true)
		for k in 6:
			var v=Vector3.RIGHT.rotated(U,k*PI/3.)*2.88
			m.rod(v+U*4.48,v+U*7.6,.029,.03,BRASS)
			caps.gem(v+U*4.44,Vector3(.139,.6,.136),a.aura,4)
	m.finish()
	for d in c.doors:
		var v=axis(d)
		var mark=v*2.86+v.cross(U)*minf(1.88,c.doors[d]+.18)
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
	var ledge=point(relic_room)
	for face in [E,W,N,S]:
		if face not in cells[relic_room].doors:
			ledge+=axis(face)*4.21
			break
	if ledge==point(relic_room): ledge+=(X+Z)*3.37
	var rise=3.46 if chapter==3 else 1.88
	a.rod(ledge-U*.66,ledge+U*rise,1.75,1.72,a.rock.lightened(.13),8)
	a.solid(ledge+U*(rise*.5),Vector3(2.74,rise,2.72))
	a.chest("loft",ledge+U*rise)
	a.anchor(ledge+U*(rise+2.82))
	# The enclosure is fitted to a closed side even if this is a corner.
	var q=point(secret_id)
	var wall=N
	for dir in [N,E,W,S]:
		if dir not in cells[secret_id].doors:
			wall=dir
			break
	var out=axis(wall)
	var m=a.mark("crack","wall",q+out*1.24)
	var rot=atan2(-out.x,-out.z)
	m.rotation.y=rot
	m.box(U*1.72-Z*.31,Vector3(4.34,3.52,.55),a.rock.lightened(.17),0,true)
	for i in 6:
		var p=X*(i%2-.5)*.45+U*(.46+.412*i)
		m.rod(p,p+X*(1 if i%2==0 else -1)*.45+U*.412,.045,.043,a.aura,5)
	m.finish()
	var casing=part(q)
	casing.rotation.y=rot
	for sign1 in [-1,1]:
		casing.box(X*sign1*2.18+U*1.71-Z*3.21,Vector3(.51,3.6,4.4),a.rock,0,true)
		casing.gem(X*sign1*2.23+U*1.16-Z*1.59,Vector3(.63,1.91,.78),tint(a.rock),6,.24)
	casing.box(-Z*5.14+U*1.71,Vector3(4.39,3.62,.58),a.rock,0,true)
	casing.box(-Z*3.15+U*3.55,Vector3(4.86,.45,4.49),a.rock,0,true)
	casing.finish()
	a.chest("hoard",q+out*3.28)
	for label in wing:
		station(label)
		var p=point(wing[label])
		a.pickup("supply"+label,p+X*2.+Z*1.99,2 if label=="west" else 1)
		if trial_room(label)!=wing[label]:
			a.chest("relic_"+label,p-X*2.47)
	landmarks(a)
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
		if id in wild.rooms or id in crossings or id in [HOME,secret_id,rest_room,Vector2i.ZERO]: continue
		var p=point(id)
		if count%3!=1 or id in wing.values():
			var cursor=a.monster_sites.size()%list.size()
			var kind=list[cursor]
			if id in wing.values() and trial_room(wing.find_key(id))==id: continue
			if id in wing.values():
				var flank=1. if id==wing.west else -1.
				a.monster_sites.append([p+U*.21+X*flank*2.03-Z*2.4,kind])
				a.monster_sites.append([p+U*.21+X*flank*3.43+Z*2.74,list[(cursor+1)%list.size()]])
				count+=1
				continue
			a.monster_sites.append([p+U*.21+X*1.27,kind])
			if cells[id].r>7.4 and id!=relic_room:
				a.monster_sites.append([p+U*.21-X*1.73+Z*1.84,list[(cursor+1)%list.size()]])
		if count%7==2: a.pickup("shard"+str(count),p+X*1.63-Z*1.27,5)
		count+=1

# West/east survive as save keys. The actual controls are placed where
# the mechanism lives, and finishing the mechanism changes the crossing.
func trial_room(label):
	return Vector2i.ZERO if chapter in [1,2,6] else wing[label]

func station(label):
	var a=w.get_ref()
	var q=point(trial_room(label))
	var s=-1 if label=="west" else 1
	var p=q+X*2.26*s
	match chapter:
		1: p=q+X*s*1.74-Z*4.15+U*2.28
		2: p=q+X*s*2.79-Z*1.66
		3: p=q+X*s*1.73-Z*1.94
		4: p=q+X*s*2.25
		5: p=q+X*s*3.41-Z*2.91+U*1.89
		6: p=q+X*s*1.58-Z*3.7
	var id="switch_"+label
	var m=a.mark(id,"switch",p)
	var core=m.at(U*1.48)
	stations[label]=core
	var lit=m.at(U*1.48)
	indicators[label]=lit
	lit.ring(Vector3.ZERO,.64,.038,a.aura,8)
	lit.gem(Vector3.ZERO,Vector3(.12,.34,.12),GOLD,5)
	lit.finish(1.51)
	match chapter:
		1:
			core.rod(U*8.,Vector3.ZERO,.064,.09,Color("c2badb"),5)
			core.rod(Vector3.ZERO,Vector3(-s*.08,2.42,-5.24),.065,.054,a.aura)
			core.ring(Vector3.ZERO,.57,.064,GOLD,10)
			for i in 3:
				core.gem(U*(i-1)*.28,Vector3(.23,.31,.23),a.aura,6,.14)
		2:
			m.rod(Vector3.ZERO,U*.58,1.,.66,a.rock.lightened(.22),8)
			m.rod(U*.59,U*.89,.46,.38,BRASS)
			core.rod(-U*.65,U*.53,.56,.09,a.aura,3)
			core.rod(U*.52,U*.68,.14,.08,GOLD,6)
			var beam=m.at(U*1.48)
			rays[label]=beam
			beam.rod(Vector3.ZERO,-Z,.036,.031,a.sun,5)
			beam.gem(-Z,Vector3(.11,.13,.018),GOLD,6)
			beam.finish(1.48)
		3:
			m.rod(Vector3.ZERO,U*1.07,.92,.32,a.flora)
			for i in 9:
				var v=X.rotated(Z,i*TAU/9.)
				core.rod(v*.31,v*.94-Z*.21,.21,.06,a.sun,6)
				m.rod(U*.21,v*.97+U*1.47-Z*.38,.14,.058,a.flora)
			core.ring(Vector3.ZERO,.4,.09,a.aura,11)
			for i in 5:
				var speck=m.at(U*1.5)
				speck.gem(Vector3.ZERO,Vector3.ONE*.059,a.aura,4)
				speck.finish(1.4)
				flow_arrows.append([speck,label,float(i)/5.])
		4:
			for i in 6:
				var v=X.rotated(U,i*TAU/6.)*.52
				core.rod(v-U*.51,v+U*(.25+.11*i),.24,.012,a.aura,5)
			for i in 5:
				var v=Vector3(-s*i*.86,.18,-1.4)
				m.rod(v,v-X*s*.86,.21,.21,a.rock.lightened(.19),8)
				lit.rod(v-U*1.27,v-U*1.27-X*s*.86,.087,.087,a.sun,5)
			var letter=Label3D.new()
			m.add_child(letter)
			letter.position=U*2.53
			letter.pixel_size=.007
			letter.font_size=64
			letter.modulate=GOLD
			letter.outline_size=10
			letter.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			letter.name="Order"
			letter.visible=false
			letter.text="I" if label==ice_first() else "II"
		5:
			core.rod(U*8.,U*.72,.073,.064,BRASS)
			core.rod(U*.74,-U*.36,.41,.37,Color("c77641"),8)
			core.ring(-U*.17,.68,.081,GOLD,10)
			for i in 3: core.ring(U*(.27*i-.14),.41,.052,a.sun,10,true)
			m.rod(-U*1.93,-U*1.28,.94,.71,a.rock,7)
		6:
			# Segments are constructed in perspective from a single viewpoint.
			# From other positions their different depths split the outline.
			viewpoint=q+Vector3(1.68,0,3.02)
			var eye=viewpoint+U*1.56
			for j in 8:
				var a0=PI*.5*j/8.
				var a1=PI*.5*(j+1)/8.
				var start=q+Vector3(s*2.44*cos(a0),.18+4.2*sin(a0),-6.21)
				var end=q+Vector3(s*2.44*cos(a1),.18+4.2*sin(a1),-6.21)
				var f=.52+.39*float((j*5+s+2)%8)/7.
				var stone=part(eye.lerp(start,f))
				stone.rod(Vector3.ZERO,(end-start)*f,.112*f,.11*f,a.aura,6)
				stone.gem(Vector3.ZERO,Vector3.ONE*.145*f,a.sun,5)
				stone.finish(1.48)
				fragments.append([stone,stone.position,start,f])
	m.finish()
	core.finish(1.31)

func ice_first():
	return "west" if w.get_ref().flip<0 else "east"

func landmarks(a):
	var p=point(Vector2i.ZERO)
	var m=part(p)
	if chapter==2:
		var source=Vector3(-2.79,1.48,3.2)
		m.rod(source-U*1.48,source,.42,.27,BRASS)
		m.gem(source,Vector3(.41,.76,.39),a.sun,5)
		m.rod(source,Vector3(-2.79,1.48,-1.66),.041,.047,a.sun)
		m.ring(Vector3(0,2.,-7.9),.58,.062,GOLD,6)
	elif chapter==6:
		m.ring(viewpoint-p+U*.049,.91,.062,GOLD,12,true)
		m.ring(viewpoint-p+U*.05,.57,.025,a.aura,6,true)
		var arrow=(p-viewpoint-Z*5.).normalized()
		m.rod(viewpoint-p+U*.06,viewpoint-p+arrow*.79+U*.06,.038,.12,GOLD)
		# Either half can be seen from the mark. E confirms alignment.
		var marker=a.mark("alignment","align",viewpoint)
		marker.ring(U*.03,.29,.023,a.aura,8,true)
		marker.finish(1.28)
	elif chapter==4:
		for s in [-1,1]:
			for i in 3:
				var v=X*s*(3.22+.78*i)-Z*(4.7-.61*i)
				var tip=v+U*(2.8+.87*i)+X*s*.37
				m.rod(v-U*.36,tip,.55,.14,a.flora.lerp(a.rock,.53),6)
				m.rod(tip,tip+U*.58,.14,.008,a.aura,6)
		m.finish()
	m.finish(1.13)
	# Each chapter introduces its symbol in the safe entry alcove.
	inscription=part(point(HOME)-Z*2.61-X*2.54)
	var slate=a.rock.lightened(.14)
	inscription.box(U*1.34,Vector3(3.36,2.79,.41),slate,.0,true)
	for s in [-1,1]:
		var base=X*1.62*s
		inscription.gem(base+U*.45,Vector3(.53,1.11,.48),tint(slate),6,.25)
		inscription.rod(base+U*2.64,U*3.34,.234,.15,slate,6)
		inscription.rod(base+U*.13,base+U*2.66,.26,.14,slate.darkened(.11),6)
		inscription.rod(base+U*2.62+Z*.21,U*3.24+Z*.21,.032,.023,BRASS)
		inscription.rod(base*.67+Z*.224+U*.62,base*.29+Z*.224+U*.62,.026,.018,BRASS)
	inscription.tri(X*1.6+U*2.68,-X*1.6+U*2.68,U*3.34,slate)
	inscription.box(U*.097,Vector3(3.45,.25,.89),slate.darkened(.1),0,true)
	inscription.finish()
	inscription.ring(U*2.51+Z*.23,.16,.033,GOLD,4)
	inscription.finish(1.29)
	script_light=Label3D.new()
	inscription.add_child(script_light)
	script_light.position=U*1.73+Z*.22
	script_light.pixel_size=.00368
	script_light.font_size=49
	script_light.modulate=GOLD
	script_light.visible=false

func turns(bag,label):
	return int(bag.clues.get(str(chapter)+"/turn/"+label,1+posmod(bag.seed_value+(1 if label=="west" else 2),3)))

func solved(bag,label):
	return (str(chapter)+"/switch_"+label) in bag.opened or (str(chapter)+"/"+label) in bag.opened

func sync(bag):
	var a=w.get_ref()
	for label in stations:
		var done=solved(bag,label)
		var core=stations[label]
		var key=str(chapter)+"/"+label
		# Upgrade partial 0.7 saves without requiring a second seal press.
		if done and key not in bag.opened:
			bag.opened.append(key)
			bag.give(17)
		if done and str(chapter)+"/switch_"+label not in bag.opened:
			bag.opened.append(str(chapter)+"/switch_"+label)
		core.visible=not done
		indicators[label].visible=done and chapter not in [1,6]
		if chapter==2:
			core.visible=true
			var source=a.table["switch_"+label].pos+U*1.48
			var receiver=a.table.switch_east.pos+U*1.48 if label=="west" else point(Vector2i.ZERO)+Vector3(0,2.,-7.9)
			var offset=0 if done else turns(bag,label)
			var v=(receiver-source).rotated(U,offset*PI*.5)
			var beam=rays[label]
			beam.look_at(source+v,U)
			beam.scale.z=v.length() if offset==0 else 2.31
			core.rotation.y=beam.rotation.y
			beam.visible=label=="west" or solved(bag,"west")
		if chapter==5:
			core.visible=true
			core.position.y=.14 if done else 1.48
	for id in warm_spots:
		var rec=warm_spots[id]
		var lit=solved(bag,rec.label)
		rec.glow.visible=lit
		if rec.has("heat"): rec.heat.visible=not lit
	passage.sync(solved(bag,"west") and solved(bag,"east"))
	if chapter==6:
		for f in fragments:
			f[0].position=f[2] if passage.ready else f[1]
			f[0].scale=Vector3.ONE*(1./f[3] if passage.ready else 1.)
		a.table.alignment.mesh.visible=not passage.ready

func clue(g,label):
	match chapter:
		1: return g.l("Зачепи обидві несучі нитки над кліттю","Hook both support threads above the lift")
		2: return g.l("Поверни освітлену призму до наступної","Turn the lit prism toward the next")
		3: return g.l("Спалах у розкриту пору на вдиху","Flash an open pore as it inhales")
		4: return g.l("Ліхтар проявить порядок · спалах I → II","Lantern reveals the order · flash I → II")
		5: return g.l("Стягни противагу крюком з уступу","Hook the counterweight from the ledge")
		6: return g.l("Стань у коло й сумісти уламки арки","Stand in the ring and align the arch")
	return ""

func hint(g,id):
	match chapter:
		1: return g.l("Зірвати нитку крюком","Hook the thread")
		2: return g.l("Повернути призму","Turn prism")
		3: return g.l("Спалах на вдиху","Flash on inhale")
		4: return g.l("Зігріти акведук","Heat the aqueduct")
		5: return g.l("Зачепити противагу","Hook counterweight")
		6: return g.l("Сумістити арку","Align arch")
	return ""

func inhale(label):
	return sin(biome_time*2.4+(PI if label=="east" else 0.))>=-.18

func use_switch(g,id,method):
	var label=id.trim_prefix("switch_")
	if not g.access(id): return
	var p=g.world.table[id].pos+U*1.48
	match chapter:
		1,5:
			if method!="hook":
				g.toast(clue(g,label))
				return
		2:
			if method not in ["use","hook"]: return
			if label=="east" and not solved(g.bag,"west"):
				g.toast(g.l("Спочатку підведи промінь зліва","Bring light from the left first"))
				return
			var n=turns(g.bag,label)-1
			g.bag.clues[g.key_for("turn/"+label)]=n
			g.sound("clash",p)
			if n>0:
				sync(g.bag)
				g.save()
				return
		3,4:
			if method!="flash" or not g.player.lamp.visible:
				g.toast(clue(g,label))
				return
			if chapter==3 and not inhale(label):
				g.toast(g.l("Зачекай, поки пелюстки розкриються","Wait for the petals to open"))
				return
			if chapter==4 and label!=ice_first() and not solved(g.bag,ice_first()):
				g.toast(g.l("Спочатку нагрій канал I","Heat channel I first"))
				return
		6:
			if method!="align": return
	g.bag.opened.append(g.key_for(id))
	g.sound("seal",p)
	g.spark(p,GOLD)
	g.nearby=""
	sync(g.bag)
	if chapter==4:
		g.player.cold=0.
		pressure=0.
	if passage.ready:
		g.unlock()
		g.toast(exit_hint(g),3.)
	else:
		g.toast(g.l("Залишилась одна нитка","One thread remains") if chapter==1 else guide(g),2.6)
	g.save()

func align(g):
	var dir=g.player.cam.global_position.direction_to(point(Vector2i.ZERO)+Vector3(0,1.81,-6.2))
	if g.player.position.distance_to(viewpoint)>.88 or g.player.forward().dot(dir)<.978:
		g.toast(g.l("З центру кола поглянь на середину арки","Face the arch from the center of the ring"))
		return
	for label in wing: use_switch(g,"switch_"+label,"align")
	if g.key_for("alignment") not in g.bag.opened: g.bag.opened.append(g.key_for("alignment"))
	g.save()

func tool(g,origin,dir,dist,limit,method):
	if chapter==6 or (method=="flash" and chapter not in [3,4]) or (method=="hook" and chapter not in [1,2,5]): return false
	if method not in ["hook","flash"]: return false
	for label in wing:
		var id="switch_"+label
		if not g.access(id): continue
		var p=g.world.table[id].pos+U*1.48
		var v=p-origin
		var contact=v.length()<=dist+.55 and v.normalized().dot(dir)>.83
		if method=="hook":
			contact=Geometry3D.get_closest_point_to_segment(p,origin,origin+dir*dist).distance_to(p)<.69
		if contact and g.clear(origin,p):
			use_switch(g,id,method)
			return true
	return false

func exit_hint(g):
	return [["",""],["Спустися в кліті до гнізда","Ride the cage down to the nest"],["Перейди світловий міст","Cross the bridge of light"],["Пройди крізь завісу, поки спори відступили","Pass through the parting veil"],["Іди теплим акведуком до палацу","Follow the warm aqueduct to the palace"],["Перейди застиглу лаву до гнізда","Cross cooled lava to the nest"],["Пройди крізь відновлену арку","Enter the restored arch"]][chapter][g.opts.lang]

func guide(g):
	var here=locate(g.player.position)
	if here==HOME and not g.player.lamp.visible: return g.l("Освіти ліхтарем плиту біля входу","Light the tablet near the entrance")
	if chapter==6 or chapter==1 or chapter==2:
		if here!=Vector2i.ZERO: return [[],["Знайди шахту з підвісною кліттю","Find the suspended cage"],["Піднімися до галереї над озером","Reach the gallery above the lake"],[],[],[],["Знайди уламки храму на півночі","Find the broken temple to the north"]][chapter][g.opts.lang]
		return clue(g,"")
	var next=ice_first() if chapter==4 else "west"
	if solved(g.bag,next): next="east" if next=="west" else "west"
	if here in wing.values() and not solved(g.bag,wing.find_key(here)):
		return clue(g,wing.find_key(here))
	var title=[[],[],[],["Знайди дихальну пору","Find a breathing pore"],["Зігрій акведук","Warm the aqueduct"],["Зачепи противагу","Hook the counterweight"]][chapter][g.opts.lang]
	return title+("   ←  "+g.l("Зх","W") if next=="west" else "   →  "+g.l("Сх","E"))

func mechanisms(g,dt):
	var pl=g.player
	passage.update(g,dt)
	script_light.visible=pl.lamp.visible and inscription.position.distance_to(pl.position)<7.2
	if script_light.visible:
		script_light.text=[[],["Дві золоті петлі\nтримають кліть.\nЗірви їх крюком.","Two golden loops\nsuspend the cage.\nHook both."],["Веди світло\nзліва направо,\nпотім до брами.","Guide light left to right,\nthen to the gate."],["Спалах на вдиху\nповерне спори\nдо коріння.","Flash on inhale.\nReturn spores\nto the roots."],["Промінь проявить\nпорядок каналів.\nНагрій I, тоді II.","Reveal the order.\nHeat I, then II."],["Мідні гирі вгорі.\nПотягни крюком,\nщоб спинити лаву.","Hook the brass weights\nto stop the lava."],["Зі станції майстра\nсумісти уламки.\nВіднови арку.","Stand on the mark.\nAlign the fragments.\nRebuild the arch."]][chapter][g.opts.lang]
	if chapter==4:
		for label in wing:
			var letter=g.world.table["switch_"+label].mesh.get_node("Order")
			letter.visible=pl.lamp.visible and letter.global_position.distance_to(pl.position)<7.
	if chapter==3:
		for label in stations:
			stations[label].scale=Vector3.ONE*(.92+.26*sin(biome_time*2.4+(PI if label=="east" else 0.)))
		for particle in flow_arrows:
			var t=fposmod(biome_time*.57+particle[2],1.)
			if solved(g.bag,particle[1]): t=1.-t
			particle[0].position=Vector3(.43*sin(t*TAU),1.4+t*1.88,t*1.23)

func update(g,dt):
	biome_time+=dt
	mechanisms(g,dt)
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
			var spot=Vector3(-2.25 if label=="west" else 2.25,0,0)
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
			brazier(m,Vector3(2.21,0,-1.72),false)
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
