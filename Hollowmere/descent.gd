extends RefCounted
## Compact graph of the descent. Render meshes, flight boundaries, discovery
## and the route test all use the same exits and half-ramp elevations.
const Sculpt=preload("res://sculpt.gd")
const Water=preload("res://water.gdshader")
const Rays=preload("res://shafts.gdshader")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const N=Vector2i.UP
const E=Vector2i.RIGHT
const S=Vector2i.DOWN
const W=Vector2i.LEFT
const GOLD=Color("ffcf78")
const BRASS=Color("bc7b41")
const BARK=Color("583832")
const ROCK=Color("233939")
const MINT=Color("76fada")
const DARK=Color("172837")
const MOSS=Color("609653")
const FLOOR=Color("6c7960")
const STEP=18.
var w
var cells={}
var routes=[]
var rng=RandomNumberGenerator.new()
var order=[]
var path_side=1
var lamps=[]
var vane=[]
var portal_h=Vector3(0,39.5,135)
var ramp_start=Vector2i(0,11)

func cell(x,z,h,style,rad=6.5):
	cells[Vector2i(x,z)]={"h":float(h),"style":style,"r":float(rad),"doors":{}}
func link(a,b):
	assert(cells.has(a) and cells.has(b) and a.distance_to(b)==1)
	var r=rng.randf_range(1.42,2.35)
	if a==Vector2i(0,8) and b==Vector2i(0,7): r=2.25
	if a.y in [3,4,5] or b.y in [3,4,5]: r=1.8
	cells[a].doors[b-a]=r
	cells[b].doors[a-b]=r
func route(seq):
	var last=null
	for val in seq:
		var p=Vector2i(val[0],val[1])
		if last!=null: link(last,p)
		last=p
	routes.append(seq)

func configure(world):
	w=weakref(world)
	rng.seed=world.rng.seed+3847
	path_side=world.flip
	for a in [[0,11,48,"spring",8.45],[0,10,46,"ford",8.1],[0,9,44,"falls",7.8],[0,8,42,"fork",8.2],[0,7,37,"hall",4.25],[0,6,32,"village",8.63],[0,5,28,"rim",6],[0,3,10,"rim",6],[0,2,7,"roots",6.6],[0,1,3,"roots",4.1],[0,0,0,"temple",8.2]]:
		cell(a[0],a[1],a[2],a[3],a[4])
	route([[0,11],[0,10],[0,9],[0,8],[0,7],[0,6],[0,5]])
	route([[0,3],[0,2],[0,1],[0,0]])
	# A low flooded course parallels the broken crossing.
	var f=path_side
	cell(f,11,45,"sink",5.4)
	cell(f,10,42,"wet",5.8)
	cell(f,9,43,"pool",6.9)
	route([[0,11],[f,11],[f,10],[f,9],[0,9]])
	for s in [-1,1]:
		var mine=s==1
		cell(s,8,40,"mine" if mine else "roots",5.8)
		cell(2*s,8,38,"rails" if mine else "garden",7.1)
		cell(3*s,8,35,"mine" if mine else "sink",5.6)
		cell(3*s,7,33,"lift" if mine else "dark",7.2)
		cell(3*s,6,31,"wheel" if mine else "bells",8.15)
		cell(2*s,6,34,"mine" if mine else "garden",5.6)
		cell(s,6,36,"mine" if mine else "dark",5.25)
		cell(s,7,38,"rails" if mine else "sink",4.9)
		cell(2*s,7,36,"vault" if mine else "shrine",5.5)
		route([[0,8],[s,8],[2*s,8],[3*s,8],[3*s,7],[3*s,6],[2*s,6],[s,6],[s,7],[s,8]])
		var which=rng.randi_range(0,1)
		route([[2*s,8-2*which],[2*s,7]])
		if s==-1: link(Vector2i(-2,7),Vector2i(-3,7))
		cell(s,5,25,"bridge",4.2)
		cell(s*2,5,22,"rim",5.)
		cell(s*2,4,19,"bridge",4.2)
		cell(s*2,3,16,"rim",5.)
		cell(s,3,13,"bridge",4.2)
		route([[0,5],[s,5],[2*s,5],[2*s,4],[2*s,3],[s,3],[0,3]])
		cell(s,2,6,"roots",4.6)
		cell(s,1,3,"roots",4.6)
		cell(s,0,1,"garden" if s==f else "roots",6.9)
		route([[0,2],[s,2],[s,1],[s,0],[0,0]])
		if s==f: link(Vector2i(s,1),Vector2i(0,1))
	# The old hall starts at z = -18. This is a single, seamless world.
	cells[Vector2i.ZERO].doors[N]=2.18
	order=[[0,2,1],[1,0,2],[2,0,1],[1,2,0],[2,1,0]][rng.randi_range(0,4)]

func validate():
	var seen={ramp_start:true}
	var fringe=[ramp_start]
	while not fringe.is_empty():
		var a=fringe.pop_front()
		for d in cells[a].doors:
			var b=a+d
			if not cells.has(b): continue
			if not cells[b].doors.has(-d) or absf(cells[a].h-cells[b].h)>5.01: return false
			if not seen.has(b):
				seen[b]=true
				fringe.append(b)
	return seen.size()==cells.size()

func point(id):
	return Vector3(id.x*STEP,cells[id].h,id.y*STEP)
func locate(p):
	return Vector2i(roundi(p.x/STEP),roundi(p.z/STEP))
func zone(p):
	var id=locate(p)
	if p.z< -9.: return 2
	if not cells.has(id): return 1
	return layer(id)
func layer(id):
	return 0 if id.y>6 or (id.y==6 and id.x!=0) else 1 if id.y>=3 else 2
func axis(d):
	return Vector3(d.x,0,d.y)
func edge(id,d):
	var c=cells[id]
	var b=id+d
	return (cells[b].h-c.h)*.5 if cells.has(b) else 0.
func elevation(x,z):
	var p=Vector3(x,0,z)
	var id=locate(p)
	if not cells.has(id): return 0.
	var c=cells[id]
	var rel=p-point(id)
	var d=Vector2i(roundi(sign(rel.x)),0) if absf(rel.x)>absf(rel.z) else Vector2i(0,roundi(sign(rel.z)))
	var v=rel.dot(axis(d))
	if c.style=="bridge": return c.h+edge(id,d)*v/9.
	if c.style=="ford" and absf(rel.z)<2.9 and (absf(rel.x)>1.35 or absf(rel.z)<1.): return c.h-.94
	return c.h+edge(id,d)*clampf((v-3.5)/5.5,0.,1.) if d in c.doors else c.h
func in_void(p):
	if p.z<=44.9 or p.z>=99. or absf(p.x)>=46.: return false
	var ground=elevation(p.x,p.z) if locate(p) in cells else 10.
	return p.y<ground-2.3
func on_bridge(p):
	var id=locate(p)
	return cells.has(id) and cells[id].style=="bridge"
func dark(p):
	if p.z< -9: return false
	var id=locate(p)
	return id in cells and cells[id].style in ["mine","dark","sink","bells","wet","roots","vault","shrine"]

func part(p):
	var m=Sculpt.new()
	w.get_ref().add_child(m)
	m.position=p
	m.dice.seed=rng.randi()
	return m

func build():
	var a=w.get_ref()
	for id in cells:
		var p=point(id)
		var c=cells[id]
		var m=part(p)
		if c.style=="bridge": bridge(m,id)
		else: room(m,id)
		embellish(id,m)
		m.finish()
	# Mouth joining the old shrine and boss area.
	var gatehouse=part(Vector3(0.,0.,-9.))
	gatehouse.quad(Vector3(-2.18,0,0),Vector3(2.18,0,0),Vector3(a.span(-18,1),0,-9),Vector3(a.span(-18,-1),0,-9),FLOOR)
	for s in [-1,1]:
		var u=X*s*2.18
		var b=Vector3(a.span(-18,s),0,-9)
		gatehouse.quad(u,b,b+U*8,u+U*8,ROCK)
		gatehouse.gem(b+U*3.,Vector3(1.23,6.,1.63),ROCK,7,.16)
	gatehouse.box(Vector3(0,5.1,-4.5),Vector3(11.,1.,9.),ROCK)
	gatehouse.finish(0,true)
	rift()
	quests()
	paths()
	a.finish()
	
func tint(rock):
	return rock.lightened(rng.randf_range(.005,.086))
func wall(m,a,b,h,base,join=false):
	var va=a
	var vb=b
	var n=(b-a).normalized().cross(U)
	for j in 4:
		var height=h*[.14,.48,.79,1.][j]
		var na=a+U*height
		var nb=b+U*height
		var middle=(va+vb+nb+na)*.25+n*rand_size(-.45,.56)
		var row=[va,vb,nb,na]
		for i in 4: m.tri(row[i],row[(i+1)%4],middle,tint(base))
		va=na
		vb=nb
	# Narrow stone seams hide breaks at changes in ceiling height.
	if join: m.rod(a-U*.4,a+U*(h+.3),.37,.29,tint(base),6)

func room(m,id):
	var c=cells[id]
	var r=c.r
	var h=11.7 if r>=7.5 else 7.2 if r>=6 else 4.35
	var abyss=c.style=="rim"
	var src=ROCK if not dark(m.position) else DARK
	var floor_col=FLOOR.darkened(.28) if dark(m.position) else FLOOR
	if c.style in ["rails","lift","wheel"]: floor_col=Color("96745b")
	if abyss: h=13.
	var inner=3.5
	var pit=c.style=="ford"
	if pit: ford(m)
	else:
		for x in range(-3,3):
			for z in range(-3,3):
				var q=Vector3(x,0,z)*inner/3.
				m.quad(q,q+Z*inner/3.,q+(X+Z)*inner/3.,q+X*inner/3.,floor_col.darkened(rng.randf()*.099))
	for dir in [N,E,S,W]:
		var d=axis(dir)
		var side=d.cross(U)
		var open=c.doors.has(dir)
		var half=c.doors.get(dir,1.58)
		var end=9. if open else r
		var rise=edge(id,dir) if open else 0.
		var ledge=abyss and not open and ((id.y==5 and dir==N) or (id.y==3 and dir==S))
		if ledge: end=r
		var l=d*inner
		var b=d*end+U*rise
		var back=d*r
		# Each corridor rises exactly halfway to the next floor.
		
		for s in [-1,1]:
			var x=side*s
			var v=l+x*inner
			var q=back+x*r
			var doorway=b+x*half
			var wedge=back+x*half+U*rise*((r-inner)/5.5)
			var inside=l+x*half
			var corner=back+x*inner
			if not pit or dir in [N,S]:
				m.quad(l,inside,doorway,b,floor_col.lightened(.055 if open else .01))
				m.quad(inside,v,corner,wedge,floor_col.darkened(.053))
				m.tri(v,q,corner,floor_col.darkened(.093))
			else:
				m.quad(l,inside,doorway,b,floor_col)
				m.quad(inside,v,corner,wedge,floor_col)
				m.tri(v,q,corner,floor_col.darkened(.12))
			if not ledge:
				wall(m,wedge,q,h,src)
				if open:
					wall(m,wedge,doorway,h,src,true)
					m.quad(l+U*h,inside+U*h,doorway+U*h,b+U*h,src)
					if not (abyss and cells.get(id+dir,{}).get("style","")=="bridge"):
						m.quad(doorway+U*3.82,b+U*3.82,b+U*(h+1),doorway+U*(h+1),src)
						m.rod(doorway-U*.8,doorway+U*4.35,.31,.19,tint(src),6)
				else: wall(m,doorway,b,h,src)
			if not abyss:
				m.tri(Vector3(0,h+1.8,0),back+U*h,q+U*h,src)
				if open:
					var arch=b+x*(half+.48)
					m.gem(arch+U*3.25,Vector3(.91,1.07,.98),tint(src),6,.22)
					m.rod(arch+U*3.98,b+U*4.21,.9,.81,tint(src),6)
				if r>6. and c.style not in ["wheel","bells","village"]:
					for j in 3:
						var v2=back*.94+x*rand_size(half+1.41,r-.41)
						m.gem(v2+U*rand_size(1.52,3.),Vector3(rand_size(.73,1.35),rand_size(2.9,5.67),rand_size(.71,1.49)),tint(src),7,.22)
			if s==1 and not ledge:
				var high=rng.randf_range(.94,2.84)
				var pos=q*.834
				m.gem(pos+U*(high*.47),Vector3(r*.19,high,r*.19),tint(src),7,.22)
				if not abyss: m.rod(q*.76+U*h,q*.85+U*(h-rng.randf_range(1.3,3.75)),.79,.04,tint(src))
		if open and not abyss and c.style not in ["bells","wheel"]:
			for s in [-1,1]:
				var mark=l+side*s*(half+.54)
				m.rod(mark-U*.65,mark+U*rand_size(.76,2.47),.38,.024,tint(src),6)
		if abyss and not open:
			m.quad(-side*r+d*r,side*r+d*r,side*r+d*r-U*34.,-side*r+d*r-U*34.,src)
	m.finish(0,true)

func water(m,rx,rz,y,color):
	var mat=ShaderMaterial.new()
	mat.shader=Water
	mat.set_shader_parameter("deep",Color("103e4a"))
	mat.set_shader_parameter("rim",color)
	mat.set_shader_parameter("speed",1.)
	m.quad(-X*rx-Z*rz+U*y,-X*rx+Z*rz+U*y,X*rx+Z*rz+U*y,X*rx-Z*rz+U*y,Color.WHITE)
	m.finish(0,false,1,mat)

func ford(m):
	water(m,3.5,2.78,-.29,Color("57b097"))
	m.box(-U*1.19,Vector3(7,.54,7),DARK)
	for s in [-1,1]:
		m.box(Z*3.16*s-U*.54,Vector3(7,1.08,.68),ROCK)
		m.box(X*3.42*s-U*.54,Vector3(.16,1.08,6),ROCK)
		for j in 4:
			var q=Z*s*(1.255+.49*j)
			m.box(q-U*.075,Vector3(2.53,.16,.447),BARK.lightened(.045*j),.031*sin(j*7+s))
			for k in [-1,1]:
				m.box(q+X*k*1.06+U*.014,Vector3(.074,.043,.08),BRASS)
		for k in [-1,1]:
			var a=X*k*1.31+Z*s*2.66
			m.rod(a-U,a+U*1.1,.105,.091,BARK)
			m.rod(a+U*.92,a+U*1.08,.134,.132,BRASS)

func bridge(m,id):
	var c=cells[id]
	var dir=c.doors.keys()[0]
	var d=axis(dir)
	var side=d.cross(U)
	var dh=edge(id,dir)
	var f=d+U*(dh/9.)
	var width=1.29
	var start=-f*9.
	for j in 39:
		var p=start+f*((j+.5)*18./39.)
		m.bricks(p-U*.102,side*rng.randf_range(width,1.42),U*.093,f*.212,BARK.lightened(rng.randf_range(.00,.17)))
		for s in [-1,1]: m.box(p+side*1.04*s,Vector3(.085,.03,.085),BRASS)
	for s in [-1,1]:
		var q=start+side*s*(width+.044)
		m.rod(q-U*.27,q+f*18.-U*.27,.112,.103,ROCK)
		for j in 7:
			var p=q+f*j*3.
			m.rod(p-U*.6,p+U*1.23,.087,.083,BARK)
			m.rod(p+U*.91,p+U*1.06,.13,.13,BRASS)
			if j<6:
				m.rod(p+U,p+f*1.5+U*.75,.034,.036,GOLD)
				m.rod(p+f*1.5+U*.75,p+f*3.+U,.036,.034,GOLD)
		# A low solid rail prevents a walk-off without blocking jumps.
		var col=m.solid(side*s*1.35+U*.37,Vector3(.12,.88,18.38))
		col.basis=Basis(side,f.normalized().cross(side),f.normalized()).orthonormalized()
	m.finish()
	var slab=m.solid(-U*.097,Vector3(2.69,.207,18.27))
	slab.basis=Basis(side,f.normalized().cross(side),f.normalized()).orthonormalized()
	for s in [-1,1]:
		m.gem(side*1.38*s+U*1.32,Vector3(.097,.24,.097),GOLD,5)
	m.finish(1.46)
	w.get_ref().anchor(m.position+U*5.5)
	
func rift():
	var m=part(Vector3(0,0,72))
	water(m,68,68,-14.,Color("3cd9cc"))
	for i in 44:
		var angle=TAU*i/44.
		var pos=Vector3(cos(angle)*52,0,sin(angle)*37)
		if absf(pos.x)<39.: continue
		var stem=pos+Vector3(rng.randf_range(-2.,2.),-23.,rng.randf_range(-2.,2.))
		m.rod(stem,pos+U*57.,6.6,7.,tint(ROCK),8)
		m.rod(pos*.88+U*53.,pos*.81+U*rng.randf_range(30.,48.),rng.randf_range(1.,5.),.1,tint(ROCK))
	for k in 23:
		var base=Vector3(rng.randf_range(-26.,26.),-18,rng.randf_range(-8.,8.))
		var top=Vector3(base.x,rng.randf_range(-4.,11.),base.z)
		m.rod(base,top,2.92,.11,ROCK.lightened(.094))
	m.finish()
	# Leave the sight line to the lower crossing clear from the upper rim.
	tree(m,Vector3(-18.7,-15,-1.8),34.5,true)
	var falls=ShaderMaterial.new()
	falls.shader=preload("res://cascade.gdshader")
	for j in 13:
		var p=Vector3(9.8+sin(j*.42)*.62,39.,6.2-j*.34)
		m.rod(p,p-U*53.+X*(2.+sin(j*1.82)),.27,.45,Color("65e7ed"),6)
	m.finish(.81,false,.72,falls)
	var rng2=RandomNumberGenerator.new()
	rng2.seed=728
	for i in 26:
		var v=Vector3(rng2.randf_range(-28.,28.),45.,rng2.randf_range(-9.,-3.))
		m.rod(v,v-U*rng2.randf_range(8.,18.),rng2.randf_range(1.4,4.),.05,ROCK,7)
	for s in [-1.,1.]:
		var o=Vector3(s*4.2,10.,-12.3)
		m.rod(o-U*2.,o+U*7.8,.97,.58,ROCK.lightened(.11),8)
		m.rod(o+U*7.53,o+U*8.24,.54,.98,BRASS,8)
	m.finish()
	for s in [-1.,1.]:
		m.gem(Vector3(s*4.2,19.11,-12.3),Vector3(.43,1.,.43),GOLD,6)
	for i in 47:
		var q=Vector3(rng2.randf_range(-9.,11.),rng2.randf_range(3.,23.),rng2.randf_range(-7.,9.))
		m.gem(q,Vector3(.022,.042,.022)*rng2.randf_range(1.,3.),MINT,4)
	m.finish(1.62)
	for i in 2:
		var shaft=part(Vector3(1.+i*3.45,3.4,68.+4.5*i))
		var rays=ShaderMaterial.new()
		rays.shader=Rays
		rays.set_shader_parameter("tint",Vector3(.73,1.,.86))
		shaft.quad(Vector3(-3.7,0,0),Vector3(3.7,0,0),Vector3(-.3,16,0),Vector3(-7.7,16,0),Color.WHITE)
		shaft.scale=Vector3(1.3,2.6,1.3)
		shaft.finish(.9,false,.3,rays)
	var cave=w.get_ref()
	cave.add_light(Vector3(-10,20,75),Color("77f6b4"),22.,5.4)
	cave.add_light(Vector3(8,15,70),Color("63daf0"),21.,5.)
	cave.add_light(Vector3(0,14,60),Color("ffe4ac"),14.,5.2)

func tree(m,root,h,big=false):
	var twist=h*.068
	var p=root
	var rad=h*.079
	for j in 6:
		var t1=(j+1.)/6.
		var q=root+U*(h*t1)+X*sin(9.*t1)*twist+Z*cos(5.*t1)*twist
		m.rod(p,q,rad,rad*.875,BARK,9)
		if j>1:
			for s in [-1,1]:
				var arm=q+Vector3(s*h*.215,h*.089,h*.122*cos(j*4.))
				m.rod(p,arm,rad*.65,rad*.29,BARK)
				m.gem(arm+U*h*.046,Vector3(.18,.089,.15)*h,MOSS.darkened(.15+.074*j),8,.29)
				for v in range(5 if big else 2):
					var a=arm+Vector3(rng.randf_range(-.105,.105),.02,rng.randf_range(-.066,.066))*h
					m.rod(a,a-U*h*rng.randf_range(.094,.29),h*.003,.007,MOSS,5)
		rad*=.875
		p=q
	for i in 7:
		var d=Vector3(sin(i*2.4),0,cos(i*2.4))
		m.rod(root+U*h*.16,root+d*h*.18,h*.051,h*.018,BARK)
	m.finish(0,not big)
	for i in range(62 if big else 12):
		var d=Vector3(sin(i*2.4),0,cos(i*2.4))
		var q=p+d*rand_size(h*.04,h*.28)-U*rand_size(.03,.43)*h
		m.gem(q,Vector3(.003,.007,.003)*h,GOLD if i%3 else MINT,4)
	m.finish(1.5)

func rand_size(a,b): return rng.randf_range(a,b)

func cabin(m,pos,flip):
	var wood=Color("935639")
	var rot=Basis(U,PI*.5*flip)
	var right=rot.x
	var out=rot.z
	m.bricks(pos+U*1.47,right*2.12,U*1.5,out*1.64,BARK)
	m.solid(pos+U*1.43,Vector3(3.39,3.06,4.28))
	for s in [-1,1]:
		var a=pos+right*s*2.53+U*2.64
		var b=pos+U*4.68
		for j in 5:
			var p=a.lerp(b,j*.2)
			var q=a.lerp(b,(j+1)*.2)
			m.bricks((p+q)*.5,(q-p)*.55,U*.16,out*2.23,Color("426562").lightened(.04*j))
		m.tri(b+out*1.63,pos+U*2.78+out*1.63,a+out*1.63,wood)
		m.rod(pos+right*s*1.94+out*1.73,pos+right*s*1.94+out*1.73+U*2.92,.124,.11,wood)
		for j in 4:
			var y=.25+j*.71
			m.bricks(pos+U*y+out*1.635,right*2.12,U*.044,out*.053,wood)
	m.bricks(pos+U+out*1.78,right*.51,U*1.,out*.068,DARK)
	m.finish()
	for s in [-1,1]:
		for i in [-1,1]:
			for j in [-1,1]:
				m.bricks(pos+right*(s*1.24+i*.169)+U*(1.6+j*.216)+out*1.736,right*.127,U*.18,out*.027,GOLD)
	m.finish(1.5)
	
func lamp(m,p,col):
	m.rod(p-U*.14,p+U*1.29,.057,.052,BARK,6)
	m.rod(p+U*1.23,p+U*1.46,.19,.21,BRASS,6)
	m.finish()
	m.gem(p+U*1.61,Vector3(.15,.29,.15),col,5)
	m.finish(1.43)

func fall(m,q,h):
	for j in 8:
		var v=q+Z*(j*.34)
		m.rod(v+X*1.3+U*h,v,.19,.33,Color("76c1c7"),6)
		m.gem(v+U*.047,Vector3(.63,.32,.4),Color("b2f2eb"),6,.25)
	m.finish(.99,false,.54)

func embellish(id,m):
	var a=w.get_ref()
	var c=cells[id]
	var style=c.style
	if style=="bridge": return
	var r=c.r
	var color=GOLD if style in ["village","mine","rails","lift","wheel","hall","fork"] else MINT
	if style=="temple": a.arch(m.position-Z*4.26,3.,3.93)
	if style in ["spring","falls","fork","garden","shrine"]:
		tree(m,X*(r*.61)+Z*(-r*.55),8. if r>7. else 5.2)
	if style=="spring":
		fall(m,Vector3(7.56,0,.45),10.)
		a.add_light(m.position+Vector3(2,5,-3),Color("ffe8a4"),15.,5.4)
	if style in ["spring","garden","falls","temple","village","fork"]:
		var ray=ShaderMaterial.new()
		ray.shader=Rays
		ray.set_shader_parameter("tint",Vector3(1.,.88,.5) if style!="garden" else Vector3(.43,1.,.82))
		var b=part(m.position+Vector3(1.5,0,-2.5))
		for z in [-1.,0.,1.]:
			b.quad(Vector3(-3.7,0,z),Vector3(3.7,0,z),Vector3(-.3,16,z),Vector3(-7.7,16,z),Color.WHITE)
		b.finish(1.,false,.2,ray)
		a.add_light(m.position+Vector3(0,6,-1),Color("ffdd92"),15.,4.2)
	if style in ["wet","pool","falls","ford"]:
		fall(m,X*(r-.7)-Z*1.4,7.43)
		if style!="ford":
			var b=part(m.position+X*(r*.62))
			water(b,r*.4,3.4,.055,MINT)
		a.add_light(m.position+Vector3(3,2,-1),MINT,11.,2.68)
	if style in ["rails","mine","lift","wheel"]:
		var along=X if E in c.doors else Z
		var side=along.cross(U)
		for s in [-1,1]:
			m.rod(-along*3.45+side*.64*s+U*.054,along*3.45+side*.64*s+U*.054,.055,.054,Color("81736d"),5)
			for j in [-1,1]:
				var q=along*2.82*j+side*2.49*s
				m.rod(q-U*.41,q+U*3.3,.18,.14,BARK,6)
				m.rod(q+U*2.05,q+U*3.23-side*s*1.19,.102,.091,BRASS,6)
				m.rod(q+U*3.21,q+U*3.21-side*s*2.66,.168,.163,BARK)
		for j in range(-4,5): m.bricks(along*j*.76,along*.124,U*.032,side*.94,BARK)
		m.finish(0,true)
	if style=="village":
		for s in [-1,1]:
			for j in [-1,1]: cabin(m,Vector3(s*5.56,0,j*3.24),-s)
			for j in 8:
				var q=Vector3(s*(4.-j*.5),4.5-.121*j,1.94)
				m.rod(q,q+Vector3(-s*.5,-.114,0),.026,.022,BARK)
				m.tri(q,q-X*s*.41,q-X*s*.204-U*.73,Color("bd5033") if j%2 else GOLD)
		m.finish()
	if style in ["roots","dark","shrine","bells"]:
		for j in 9:
			var p=Vector3(sin(j*19)*r*.75,4.,cos(j*19)*r*.72)
			var q=p+Vector3(.7,-.94,.55)
			m.rod(p+U*3.,q,.32,.21,BARK)
			m.rod(q,q*Vector3(1.47,.0,1.56),.21,.096,BARK)
		m.finish(0,true)
	if style=="fork":
		for s in [-1,1]:
			var q=X*s*3.2+Z*1.35
			m.rod(q,q+U*1.87,.073,.07,BARK)
			m.bricks(q+U*1.61,X*.6,U*.22,Z*.06,BARK)
			m.finish()
			m.rod(q+U*1.61-X*s*.29+Z*.09,q+U*1.61+X*s*.29+Z*.09,.029,.033,GOLD)
			m.tri(q+U*1.61+X*s*.47+Z*.09,q+U*1.75+X*s*.21+Z*.09,q+U*1.47+X*s*.21+Z*.09,GOLD)
			m.finish(1.31)
	if not dark(m.position):
		a.add_light(m.position+U*3.8,color,12.6,2.55)
	for d in c.doors:
		if style=="bells": continue
		var v=axis(d)
		var q=v*3.06+v.cross(U)*(c.doors[d]+.54)
		lamp(m,q,color if d!=S else Color("88c2d4"))
	# Tufts, fern fronds, hanging glowcaps and broken shale stay in the margins.
	for i in range(75):
		var s=1. if i%2 else -1.
		var u=(X if i%4<2 else Z)*s
		var base=u*rand_size(r*.57,r*.92)+u.cross(U)*rand_size(-r*.93,r*.93)
		if absf(base.dot(u.cross(U)))<2.44: continue
		if i%4==0:
			m.gem(base,Vector3(rand_size(.16,.66),rand_size(.13,.52),rand_size(.27,.54)),tint(ROCK),5,.2)
		else:
			for j in 7:
				var d=Vector3(sin(j*2.4),0,cos(j*2.4))
				var b=d.cross(U)*rand_size(.054,.17)
				var stem=base+(U+d*.83)*rand_size(.29,.82)
				var col=MOSS.darkened(rand_size(.04,.51))
				m.tri(base,stem+b,stem-b,col)
				m.tri(stem-b,stem+b,stem+d*.42+U*.22,col.lightened(.07))
	m.finish()
	for i in 27:
		var p=Vector3(rand_size(-r,r),rand_size(.17,4.48),rand_size(-r,r))
		m.gem(p,Vector3.ONE*rand_size(.009,.028),GOLD if i%2 else MINT,3)
	m.finish(1.35)
	a.motes.append(m.get_child(-1))

func quests():
	var a=w.get_ref()
	a.camp(Vector3(2.47,48.,202.6),"home")
	a.camp(Vector3(-2.01,32.,108.),"village")
	a.pickup("journal",Vector3(1.31,48.,199.46),16)
	a.chest("ford",Vector3(-2.67,48.,195.58))
	a.chest("cache",point(Vector2i(path_side,9))-X*2.42)
	a.chest("canopy",point(Vector2i(path_side,0))+Z*2.3)
	a.chest("perch",point(Vector2i(-2,3))+X*2.54-Z*1.93)
	# Both trials have landmarks visible on the approach.
	var b=point(Vector2i(-3,6))
	var e=point(Vector2i(3,6))
	a.shrine("west",b-Z*5.47)
	a.shrine("east",e-Z*5.47)
	for i in 3:
		var p=b+[Vector3(-4.25,0,.67),Vector3(0,0,-2.52),Vector3(4.25,0,.67)][i]
		var m=a.mark("bell"+str(i),"bell",p)
		m.rod(Vector3.ZERO,U*.29,.84,.69,tint(ROCK))
		for s in [-1,1]:
			m.rod(X*s*.59,X*s*.59+U*2.11,.083,.071,BARK)
		m.rod(-X*.71+U*2.11,X*.71+U*2.11,.109,.117,BARK)
		m.rod(U*1.71,U*2.15,.025,.025,BRASS)
		m.rod(U*.98,U*1.76,.32,.155,BRASS,10)
		m.rod(U*.94,U*1.08,.43,.33,GOLD,10)
		m.gem(U*.93,Vector3(.115,.136,.115),GOLD)
		m.finish(0,true)
		var runes=part(p+U*2.64)
		for j in order.find(i)+1:
			runes.gem(X*((j-order.find(i)*.5)*.38),Vector3(.096,.218,.09),MINT,4)
		runes.finish(1.6)
		a.light_runes.append(runes)
		lamps.append(runes)
		var q=e+Vector3((i-1)*3.8,0,-1.3)
		var n=a.mark("gear"+str(i),"gear",q)
		n.rod(Vector3.ZERO,U*1.43,.54,.44,tint(ROCK))
		n.box(U*1.24,Vector3(2.64,2.57,.34),tint(ROCK))
		n.finish(0,true)
		n.gem(U*2.73+Z*.21,Vector3(.145,.245,.14),GOLD,4)
		n.ring(U*1.34+Z*.197,1.09,.082,BRASS,12)
		n.finish(1.18)
		var cog=n.at(U*1.34+Z*.32)
		for j in 8:
			var dir=Vector3(sin(.785*j),cos(.785*j),0)
			cog.rod(dir*.12,dir*.94,.11,.074,BRASS)
		cog.rod(-Z*.11,Z*.13,.28,.21,GOLD,8)
		cog.finish()
		cog.rod(U*.12+Z*.145,U*.81+Z*.145,.088,.075,MINT)
		cog.gem(U*.906+Z*.145,Vector3(.139,.197,.11),MINT,4)
		cog.finish(1.55)
		vane.append(cog)
	a.add_light(e+U*3.,GOLD,11.,3.)
	for id in [Vector2i(2,8),Vector2i(3,7),Vector2i(-2,8),Vector2i(-3,7),Vector2i(-1,7),Vector2i(1,7)]:
		var p=point(id)+Vector3(2.44,0,-2.14)
		a.pickup("herb%d_%d"%[id.x,id.y],p,5 if id.x<0 else rng.randi_range(1,4))
	var q=point(Vector2i(2,7))
	var door=a.mark("crack","wall",q+X*1.95)
	door.box(X*.34+U*1.72,Vector3(.51,3.5,4.),tint(ROCK),0,true)
	door.finish()
	for j in 6: door.rod(X*.058+Z*(j%2)*.37+U*(j*.4+.4),X*.058+Z*((j+1)%2)*.37+U*(j*.4+.8),.043,.042,MINT)
	door.finish(1.52)
	for s in [-1,1]: a.box(q+X*3.86+U*1.72+Z*2.*s,Vector3(3.87,3.54,.44),ROCK,0,true)
	a.box(q+X*3.86+U*3.52,Vector3(3.87,.53,4.5),ROCK,0,true)
	a.chest("hoard",q+X*3.89)
	# The glyphs survive as a journal clue after finding the lost shrine.
	a.pickup("scroll",point(Vector2i(-2,7)),12)
	a.pickup("sap",point(Vector2i(1,1))+X*2.41,5)
	a.pickup("shade",point(Vector2i(-1,1))-X*2.41,5)
	a.arch(portal_h,2.72,3.4)
	for s in [-1,1]:
		var p=portal_h+Vector3(s*1.55,1.81,.76)
		var light=part(p)
		light.ring(Vector3.ZERO,.34,.044,GOLD,4)
		light.finish(1.2)
		var crystal=part(p)
		crystal.gem(Vector3.ZERO,Vector3(.125,.21,.13),MINT,4)
		crystal.finish(1.7)
		a.seals["west" if s<0 else "east"]=crystal

func initial_gears(seed_val):
	# Moving a shaft also moves its neighbour. Every start is solvable.
	var dice=RandomNumberGenerator.new()
	dice.seed=seed_val+123
	return [dice.randi_range(1,3),dice.randi_range(1,3),dice.randi_range(1,3)]

func sync(bag):
	var a=w.get_ref()
	var gears=bag.clues.get("gears",initial_gears(bag.seed_value))
	for i in 3:
		vane[i].rotation.z=-gears[i]*PI/2.
		lamps[i].scale=Vector3.ONE*(1.5 if order.find(i)<bag.clues.get("song",0) else 1.)
	for name1 in a.seals: a.seals[name1].visible=("0/"+name1) in bag.opened
func paths():
	var a=w.get_ref()
	for id in cells:
		var c=cells[id]
		if c.style in ["bridge","spring","fork","village","wheel","bells","vault","shrine","ford","hall"]: continue
		var p=point(id)
		if id.y in [3,5] and id.x==0: continue
		var kind=rng.randi_range(0,3)
		a.monster_sites.append([p+U*.18+X*1.15,kind])
		if c.r>6.2: a.monster_sites.append([p+Vector3(-1.63,.24,-1.04),rng.randi_range(0,3)])
		if c.style in ["rails","lift","garden","pool","falls","temple"]:
			a.anchor(p+U*4.31)

