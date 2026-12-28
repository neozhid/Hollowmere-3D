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
const CUTS=[9,3]
var w
var cells={}
var routes=[]
var stone=ShaderMaterial.new()
var locks=preload("res://thresholds.gd").new()
var wild=preload("res://wilds.gd").new()
var rng=RandomNumberGenerator.new()
var order=[]
var path_side=1
var lamps=[]
var broken={}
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
	wild.plan(self,0,rng)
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
	return seen.size()==cells.size() and wild.valid(self)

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
	if locate(p) in wild.rooms: return wild.fallen(self,p)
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

func prepare_stone():
	var a=w.get_ref()
	stone.shader=preload("res://stone.gdshader")
	stone.set_shader_parameter("mineral",a.floor_tint.lerp(a.rock,.35))
	stone.set_shader_parameter("bloom",a.flora.lerp(a.aura,.17))
	stone.set_shader_parameter("damp",[.81,.43,.64,.61,.95,.07,.41][a.index])

func build():
	var a=w.get_ref()
	for id in cells:
		var p=point(id)
		var c=cells[id]
		if id in wild.rooms:
			wild.build(self,id)
			continue
		var m=part(p)
		if c.style=="bridge": bridge(m,id)
		else: room(m,id)
		embellish(id,m)
		m.finish()
	mouth_to_arena()
	rift()
	quests()
	locks.build(self)
	paths()
	a.finish()

func mouth_to_arena():
	var a=w.get_ref()
	var gatehouse=part(Vector3(0.,0.,-9.))
	gatehouse.quad(Vector3(-2.18,0,0),Vector3(2.18,0,0),Vector3(a.span(-18,1),0,-9),Vector3(a.span(-18,-1),0,-9),FLOOR)
	for s in [-1,1]:
		var u=X*s*2.18
		var b=Vector3(a.span(-18,s),0,-9)
		gatehouse.quad(u,b,b+U*8,u+U*8,ROCK)
		gatehouse.gem(b+U*3.,Vector3(1.23,6.,1.63),ROCK,7,.16)
		gatehouse.quad(u+U*3.85,U*4.16,U*8,u+U*8,ROCK)
	gatehouse.box(Vector3(0,5.1,-4.5),Vector3(24.,1.,9.2),ROCK)
	gatehouse.box(Vector3(0,-.53,-9.),Vector3(23.,1.,.54),ROCK)
	gatehouse.finish(0,true,1.,stone)
	
func tint(rock):
	return rock.lightened(rng.randf_range(.005,.086))
# Walls use the actual floor edge as their first course. Adjacent panels
# share the same corner, lintel and roof vertices, including on ramps.
func face_strip(m,a,b,top_a,top_b,col):
	var prev_a=a
	var prev_b=b
	for f in [.26,.68,1.]:
		var bend=Vector3(.96,1,.96) if f==.68 else Vector3(1.024,1,1.024) if f==.26 else Vector3(.88,1,.88)
		var u=a.lerp(top_a,f)*bend
		var v=b.lerp(top_b,f)*bend
		var center=(prev_a+prev_b+v+u)*.25
		center*=Vector3(.93+.056*sin(center.x*3.+center.y),1.,.94+.058*cos(center.z*2.))
		var shade=tint(col)
		m.tri(prev_a,prev_b,center,shade)
		m.tri(prev_b,v,center,shade.darkened(.052))
		m.tri(v,u,center,shade)
		m.tri(u,prev_a,center,shade.lightened(.019))
		prev_a=u
		prev_b=v

func room(m,id):
	var c=cells[id]
	var cave=w.get_ref()
	var r=c.r
	var h=(11.7 if r>=7.5 else 7.8 if r>=6 else 5.9)+rand_size(.0,1.95)
	var abyss=c.style=="rim"
	var src=cave.rock.darkened(.28) if dark(m.position) else cave.rock
	var floor_col=cave.floor_tint.darkened(.28) if dark(m.position) else cave.floor_tint
	if c.style in ["rails","lift","wheel"]: floor_col=Color("96745b")
	var inner=3.5
	var apex=Vector3(rand_size(-1.8,1.8),h+rand_size(1.3,4.6),rand_size(-1.8,1.8))
	if c.style=="ford": ford(m)
	else:
		# The four flat sectors are one continuous patch, without a radial
		# fan of mirrored shadow casters meeting at the room origin.
		m.floor_quad((-X-Z)*inner,(-X+Z)*inner,(X+Z)*inner,(X-Z)*inner,floor_col)
	for dir in [N,E,S,W]:
		var d=axis(dir)
		var side=d.cross(U)
		var open=c.doors.has(dir)
		var half=c.doors.get(dir,1.58)
		var rise=edge(id,dir) if open else 0.
		var ledge=abyss and not open and ((id.y==5 and dir==N) or (id.y==3 and dir==S))
		var bridge_end=abyss and cells.get(id+dir,{}).get("style","")=="bridge"
		var width=clampf(r*rand_size(.84,1.),3.93,8.12)
		var jamb=d*width+U*rise*((width-inner)/5.5)
		var mouth=d*9.+U*rise
		for s in [-1,1]:
			var v=side*s
			var root=d*inner
			var start=root+v*inner
			var near=root+v*half
			var q=jamb+v*half
			var post=mouth+v*half
			var corner=(d+v)*maxf(3.74,r*.756)
			var bend=d*maxf(3.92,width*rand_size(.88,1.01))+v*maxf(3.57,lerpf(half,corner.dot(v),.67))
			var rim=[q,bend,corner]
			m.floor_quad(root,near,q,jamb,floor_col)
			m.floor_tri(start,near,q,floor_col)
			for i in 2:
				var a=rim[i]
				var b=rim[i+1]
				m.floor_tri(start,a,b,floor_col.darkened(.028+.023*i))
				var ta=a+U*(h-a.y)
				var tb=b+U*(h-b.y)
				# A shared uneven roof edge across both halves of a sector.
				if i==0: tb+=U*(.63*sin(b.x)-.45*cos(b.z))
				else: ta+=U*(.63*sin(a.x)-.45*cos(a.z))
				if not ledge: face_strip(m,a,b,ta,tb,src)
				if not abyss: m.tri(ta*Vector3(.88,1,.88),tb*Vector3(.88,1,.88),apex,tint(src))
				else: m.quad(a,b,b-U*34.,a-U*34.,src)
			var ceiling=q*Vector3(.88,0,.88)+U*h
			var crown=jamb*Vector3(.88,0,.88)+U*h
			if open:
				m.floor_quad(jamb,q,post,mouth,floor_col)
				if not bridge_end:
					# Uniform opening at the boundary, even for dissimilar room heights.
					var lip=post+U*3.85
					var top=mouth+U*4.16
					var low=q.lerp(q+U*(h-q.y),.26)*Vector3(1.024,1,1.024)
					var high=q.lerp(q+U*(h-q.y),.68)*Vector3(.96,1,.96)
					m.tri(post,q,low,src)
					m.tri(post,low,lip,src)
					m.tri(lip,low,high,src)
					m.tri(lip,high,ceiling,src)
					m.quad(ceiling,lip,top,crown,src)
					if dir==E or dir==N:
						var arch=post+v*.33
						m.rod(arch-U*.33,arch+U*3.45,.356,.51,tint(src),6)
						m.rod(arch+U*3.48,top,.56,.31,tint(src),6)
						m.gem(arch+U*3.45,Vector3(.72,.82,.8),tint(src),6,.24)
				if abyss: m.quad(q,post,post-U*34.,q-U*34.,src)
			elif not ledge:
				face_strip(m,jamb,q,jamb+U*(h-jamb.y),q+U*(h-q.y),src)
			if not abyss: m.tri(ceiling,crown,apex,tint(src))
			elif not open: m.quad(jamb,q,q-U*34.,jamb-U*34.,src)
			if s==1 and not ledge:
				var high=rand_size(1.4,3.46)
				m.gem(corner*.954+U*(high*.37),Vector3(.86,high,.85),tint(src),7,.22)
				if not abyss:
					m.rod(corner*.88+U*(h+.89),corner*.81+U*(h-rand_size(1.1,3.21)),.91,.04,tint(src))
			if not ledge and r>5.6 and c.style not in ["wheel","bells","village"]:
				m.gem(bend*.968+U*.88,Vector3(.92,rand_size(1.66,3.82),.72),tint(src),6,.23)
			if not ledge and not abyss:
				strata(m,corner,bend,v,h,src,cave)
	m.finish(0,true,1.,stone)
	if not abyss: borders(m,c,cave)

# Keep the strip down the middle of the ramp clear. The clustered borders
# mask repeated doorway silhouettes without changing the navigation mesh.
func borders(m,c,a):
	var sparks=m.at(Vector3.ZERO)
	var tone=a.rock.lerp(a.floor_tint,.36)
	for dir in c.doors:
		var half=c.doors[dir]
		var d=axis(dir)
		var side=d.cross(U)
		var slope=edge(locate(m.position),dir)/5.5
		var stone_arch=dir==N or dir==E
		for s in [-1,1]:
			var v=side*s
			var post=d*8.88+v*half+U*(slope*5.38)
			if stone_arch:
				for j in 5:
					var u=post+U*(j*.72+.24)+v*.43
					m.gem(u,Vector3(.56+.13*cos(j),.69,.61+.11*sin(j*2)),tone.darkened(.05*j),6,.24)
				for j in 4:
					var t=(j+.5)*PI/8.
					var u=post-v*half*(1.-cos(t))+U*(3.12+1.06*sin(t))
					m.gem(u,Vector3(.66,.56,.67),tone.lightened(.02*j),6,.23)
				if a.index in [0,1,3]:
					var tip=post+U*3.6
					for j in 4:
						var p=tip-v*j*.21
						var q=p-U*(.47+.32*sin(j*8.1+s))
						m.rod(p+U*.8,q,.037,.009,a.flora.lerp(tone,.43),4)
						sparks.gem(q,Vector3(.046,.094,.04),a.aura,4)
			for j in 9:
				var t=3.54+.6*j+m.dice.randf_range(-.2,.2)
				var base=d*t+v*(half+m.dice.randf_range(-.31,.12))+U*(slope*(t-3.5))
				var size1=m.dice.randf_range(.091,.39)
				m.gem(base,Vector3(size1*1.1,size1*.62,size1),tone,5,.27)
				if j%3==0:
					var cluster=base-v*.12
					for k in 4:
						var p=cluster+d*(k-1.5)*.118
						var tip=p+U*(.21+.43*m.dice.randf())-v*.083+d*(k-1.5)*.148
						if a.index in [0,3]:
							var mid=p.lerp(tip,.6)
							m.tri(p,mid+d*.089,mid-d*.089,a.flora.darkened(.28))
							m.tri(mid+d*.089,mid-d*.089,tip,a.flora)
							if k==1: sparks.gem(tip,Vector3(.089,.048,.08),a.sun,5)
						else:
							m.rod(p-U*.19,tip,.121,.015,a.flora.lerp(tone,.43),5)
							if k==2: sparks.rod(tip-U*.073,tip+U*.09,.049,.002,a.aura,4)
				if j==6 and s==1 and not stone_arch:
					var p=base+U*.92
					m.rod(base-U*.14,p,.084,.059,BRASS)
					sparks.gem(p+U*.11,Vector3(.117,.25,.12),a.sun,6)
					a.add_light(m.position+p-v*.45+U*.32,a.sun,5.8,1.52)
	m.finish()
	sparks.finish(1.22)

func strata(m,corner,bend,v,h,src,cave):
	# Broken shelves follow the wall foot rather than the path grid.
	var root=bend.lerp(corner,.42)
	var scarp=root*.956
	var mineral=src.lerp(cave.floor_tint,.26)
	var depth=rand_size(.31,.72)
	var y=rand_size(.7,1.57)
	for j in 3:
		var shelf=scarp+U*y
		m.gem(shelf,Vector3(depth+.28,rand_size(.18,.53),depth+.31),mineral.darkened(.08*j),5,.24)
		y+=rand_size(.42,1.3)
	for j in 5:
		var p=root*rand_size(.74,.94)+v*rand_size(-.26,.36)
		var size1=rand_size(.08,.36)
		m.gem(p+U*.027,Vector3(size1*1.56,size1*.64,size1),mineral.lerp(src,rng.randf()),5,.36)
	var start=root*.82+U*(h+.64)
	for i in 3:
		var tip=start+v*rand_size(-.86,.86)
		var len1=rand_size(1.15,h*.49)
		m.rod(tip,tip-U*len1-v*rand_size(.03,.31),len1*.18,.013,tint(src),5)
	if cave.index in [0,1,3] and rng.randf()<.62:
		var prev=start
		for j in 6:
			var next=prev-U*(h*.123)+v*rand_size(-.33,.38)
			m.rod(prev,next,.13-.018*j,.113-.018*j,BARK.lerp(src,.43),5)
			if j%2: m.rod(next,next-U*.65-v*.28,.039,.006,cave.flora.darkened(.24),4)
			prev=next
	else:
		var q=scarp*.96+U*.22
		for j in 3:
			var t=q+U*rand_size(.34,.89)+v*(j-1)*.31
			m.rod(q,t,.116,.034,cave.flora.lerp(src,.52),5)
			m.rod(t,t+U*.122,.045,.005,cave.aura,4)

func water(m,rx,rz,y,color):
	var mat=ShaderMaterial.new()
	mat.shader=Water
	mat.set_shader_parameter("deep",Color("103e4a"))
	mat.set_shader_parameter("rim",color)
	mat.set_shader_parameter("speed",1.)
	m.quad(-X*rx-Z*rz+U*y,-X*rx+Z*rz+U*y,X*rx+Z*rz+U*y,X*rx-Z*rz+U*y,Color.WHITE)
	m.finish(0,false,1,mat)

func stream_finish(m):
	var mat=ShaderMaterial.new()
	mat.shader=Water
	mat.set_shader_parameter("deep",Color("154953"))
	mat.set_shader_parameter("rim",Color("51d6bd"))
	mat.set_shader_parameter("speed",1.35)
	m.finish(0,false,1.,mat)

func stream_x(z):
	# The spring is on the blind wall, opposite the side passage.
	if z>198.: return -path_side*5.61*smoothstep(198.,200.,z)
	return .58*sin((z-180.)*.38)*smoothstep(0.,2.,198.-z)

func sink(parent,where,radius):
	var pool=parent.at(where)
	var stones=parent.at(where)
	var lip=parent.at(where)
	var prev=Vector3.ZERO
	for i in 21:
		var dir=Z.rotated(U,i*PI*.1)
		var p=dir*radius*(1.+.077*sin(i*PI*.7))
		if i: pool.floor_tri(Vector3.ZERO,p,prev,Color.WHITE)
		if absf(dir.z)<.75:
			stones.gem(p-U*.087,Vector3(.41,.27,.49),ROCK.lightened(.093),6,.23)
		var f=i/20.
		var q=Z.rotated(U,f*TAU*1.94)*radius*(.62-.58*f)
		var t=(i+1)/20.
		var next=Z.rotated(U,t*TAU*1.94)*radius*(.62-.58*t)
		lip.rod(q+U*.037,next+U*.037,.018,.032,MINT,4)
		prev=p
	stream_finish(pool)
	stones.gem(Vector3.ZERO,Vector3(radius*.24,.067,radius*.26),DARK,9)
	stones.finish()
	lip.finish(1.1)

func river():
	var brook=part(Vector3.ZERO)
	var bank=part(Vector3.ZERO)
	var prev=[]
	for i in 225:
		var z=200.-i*.25
		var x=stream_x(z)
		var width=.83+.17*cos(z*.68)+.24*smoothstep(194.,199.,z)
		var y=(48. if z>198. else elevation(x,z))+.086
		var side=Vector3(1.,0.,(stream_x(z-.1)-stream_x(z+.1))*5.).normalized()
		var p=Vector3(x,y,z)
		# At the ford, spill into the pool under both ends of the planks.
		if absf(z-180.)<3.5:
			# Keep the channel level under the planks up to the stone lip.
			p.y=lerpf(45.69,46.086,smoothstep(2.43,2.94,absf(z-180.)))
		var pair=[p-side*width,p+side*width]
		if i>0 and (z>=182.25 or z<=177.75): brook.floor_quad(prev[0],prev[1],pair[1],pair[0],Color.WHITE)
		if i%3==0 and absf(z-180.)>3.2:
			var q=pair[i%2]
			bank.gem(q-U*.06,Vector3(.18,rand_size(.13,.29),.29),tint(ROCK),6,.26)
			bank.gem(q.lerp(p,.2),Vector3(.059,.026,.164),MINT,5)
		prev=pair
	stream_finish(brook)
	bank.finish()
	sink(bank,Vector3(stream_x(144.),42.09,144.),1.78)
	# Two descending arms feed the same drain at the bottom of the side route.
	var x0=path_side*18.
	var channel=part(Vector3.ZERO)
	prev=[]
	for i in 161:
		var z=200.-i*.25
		var x=x0+.42*sin(z*.36)
		var width=1.+.19*sin(z*.78)+1.46*exp(-pow((z-180.)/2.3,2))
		var p=Vector3(x,elevation(x,z)+.122,z)
		var pair=[p-X*width,p+X*width]
		if i>0: channel.floor_quad(prev[0],prev[1],pair[1],pair[0],Color.WHITE)
		prev=pair
	stream_finish(channel)
	sink(bank,Vector3(x0,42.154,180.),2.5)
	for s in [-1,1]:
		var p=Vector3(x0,45. if s==1 else 43.,180.+20.*s)
		var source=part(p)
		source.rotation.y=PI*.5*s
		fall(source,-X*1.01-Z*.86,11.)
	fall(bank,Vector3(x0+2.43,42.,179.),10.65)

func wading(p):
	if p.z<142. or p.z>201.5: return false
	if absf(p.x-path_side*18.)<1.23 and p.z>=160.: return true
	if absf(p.z-180.)<2.8: return p.y<45.8
	return absf(p.x-stream_x(p.z))<.95

func ford(m):
	var basin=part(m.position)
	var edge1=[]
	for j in 19:
		var x=-3.5+7.*j/18.
		var pair=[X*x+Z*(-2.86+.034*sin(j*1.8))-U*.26,X*x+Z*(2.86+.028*cos(j*1.33))-U*.26]
		if j>0: basin.quad(edge1[0],edge1[1],pair[1],pair[0],Color.WHITE)
		edge1=pair
	stream_finish(basin)
	for k in [-1,1]:
		for j in 9:
			m.gem(Vector3(k*rand_size(2.42,3.27),-.48,j*.61-2.4),Vector3(.47,.38,.52),tint(ROCK),6,.18)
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
	if id.y==4 and w.get_ref().index==0:
		var ends=[]
		for s in [1,-1]:
			var bank=f*s*5.21
			var pad=m.position+bank
			w.get_ref().anchor(pad+U*3.07,side)
			wild.landings.append(pad)
			ends.append(pad)
			var deck=m.solid(f*s*6.56-U*.098,Vector3(2.62,.21,5.03))
			deck.basis=Basis(side,f.normalized().cross(side),f.normalized()).orthonormalized()
			for j in 11:
				var p=f*s*(8.78-.437*j)
				m.bricks(p-U*.11,side*(1.34+.065*sin(j)),U*.094,f*.211,BARK.lightened(.035*(j%4)))
			for k in [-1,1]:
				var post=bank+side*k*1.18
				m.rod(post-U*.39,post+U*1.05,.083,.076,BARK)
				m.rod(post+U*.92,post+U*1.02,.108,.108,BRASS)
				m.rod(post+U*.83,post+f*s*3.78+U*.77,.039,.042,GOLD)
				m.rod(post+U*.83,post-f*s*.97-U*2.41,.043,.013,GOLD)
				m.rod(post-U*.24,post+f*s*3.78-U*.22,.118,.119,BARK)
			m.finish()
			m.ring(bank+U*.04,.72,.029,MINT,9,true)
			m.finish(1.27)
		ends.sort_custom(func(a,b): return a.z>b.z)
		broken[id]=ends
		return
	var start=-f*9.
	m.bricks(-U*.236,side*width,U*.064,f*9.,BARK.darkened(.31))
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
	water(m,48,30,-14.,Color("3cd9cc"))
	# Keep the multi-storey view, but close off the back of the dungeon.
	for s in [-1,1]:
		m.box(X*s*45.7+U*15.,Vector3(2.,70.,55.),ROCK)
		var h=30. if s==1 else 8.5
		var lip=Z*s*26.97
		var half=cells[Vector2i(0,5 if s==1 else 3)].doors[S if s==1 else N]
		for k in [-1,1]:
			m.box(lip+X*k*(23.+half*.5)+U*15,Vector3(46.-half,70.,.24),ROCK)
			for j in 7:
				var p=lip+X*k*(half+3.1+j*6.2)
				m.rod(p-U*16,p+U*48.,rand_size(1.,2.8),rand_size(1.3,3.),tint(ROCK),8)
		m.box(lip+U*(h-17.6),Vector3(half*2.,35.,.24),ROCK)
		m.box(lip+U*(h+26.7),Vector3(half*2.,45.8,.24),ROCK)
	m.box(U*45.,Vector3(94,2,58),ROCK)
	m.finish(0,true,1.,stone)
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
		var p=Vector3(9.8+sin(j*.42)*.62,44.63,6.2-j*.34)
		m.rod(p,p-U*58.78+X*(2.+sin(j*1.82)),.27,.45,Color("65e7ed"),6)
	m.finish(.81,false,.72,falls)
	for j in 18:
		var p=Vector3(11.83+sin(j*1.87)*1.16,-13.94,6.3-j*.248)
		m.gem(p,Vector3(1.32,.39,.67),MINT,6,.28)
	m.finish(.81,false,.72)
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
	m.bricks(pos+U+out*1.78,right*.53,U*1.,out*.068,DARK)
	for j in 6:
		m.bricks(pos+U*.96+out*1.858+right*(j-2.5)*.158,right*.073,U*.958,out*.022,BARK.lightened(.027*(j%3)))
	for j in [0.38,1.56]:
		m.bricks(pos+U*j+out*1.894,right*.48,U*.062,out*.029,wood)
	m.ring(pos+U*.91+out*1.934+right*.31,.078,.017,BRASS,9,false,right)
	for j in [-1,1]:
		m.bricks(pos+right*j*1.25+U*1.123+out*1.84,right*.49,U*.065,out*.177,wood)
		m.bricks(pos+right*j*.59+U*1.12+out*1.78,right*.065,U*1.12,out*.117,wood)
	m.bricks(pos+U*2.18+out*1.87,right*.78,U*.094,out*.23,wood)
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
	var foam=m.at(q)
	var curtain=m.at(q)
	var rocks=m.at(q)
	var basin=m.at(q)
	var center=-X*.18+Z*.88
	var prev_bank=center
	for i in 19:
		var dir=X.rotated(U,i*TAU/18.)
		var tip=center+dir*Vector3(1.47,0,1.84)*(1.+.07*sin(i*TAU*5./18.))
		if i: basin.floor_tri(center,tip,prev_bank,Color.WHITE)
		prev_bank=tip
		if dir.x>-.4:
			rocks.gem(tip-U*.04,Vector3(.42,.26+.18*sin(i*2.4),.44),ROCK.lightened(.09),6,.28)
	basin.position.y+=.104
	stream_finish(basin)
	for j in 8:
		var v=Z*(j*.254)
		var upper=v+X*(.51+.16*cos(j*1.4))+U*h
		# The feeding crevice joins the roof even in a tall procedural vault.
		rocks.rod(upper+U*6.5,upper-U*.19,.68,.52,ROCK,6)
		curtain.rod(upper,v+U*.07,.155,.19,MINT,5)
		rocks.gem(upper+X*.66-U*.25,Vector3(.84,.62,.62),ROCK,6,.28)
		for i in 3:
			var p=v-X*(i*.27+.04*cos(j))+U*.117
			foam.gem(p,Vector3(.28,.105-i*.027,.25),Color("b3e7db"),5,.33)
	var mist=ShaderMaterial.new()
	mist.shader=preload("res://cascade.gdshader")
	curtain.finish(1.,false,.68,mist)
	foam.finish(.91,false,.68)
	rocks.finish()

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
		var source=m.at(Vector3(-path_side*5.54,0.,2.))
		source.rotation.y=PI if path_side==1 else 0.
		fall(source,-Z*.88,14.78)
		river()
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
		if style=="ford":
			var source=m.at(Vector3(-2.69,-.26,.88))
			source.rotation.y=PI
			fall(source,Vector3.ZERO,12.35)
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
	wild.lesson=Vector3(0,51.16,195.31)
	a.anchor(wild.lesson)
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
	a.vault(q,X)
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
		if id in wild.rooms: continue
		if c.style in ["bridge","spring","fork","village","wheel","bells","vault","shrine","ford","hall"]: continue
		var p=point(id)
		if id.y in [3,5] and id.x==0: continue
		var kind=rng.randi_range(0,3)
		a.monster_sites.append([p+U*.18+X*1.15,kind])
		if c.r>6.2: a.monster_sites.append([p+Vector3(-1.63,.24,-1.04),rng.randi_range(0,3)])
		if c.style in ["rails","lift","garden","pool","falls","temple"]:
			a.anchor(p+U*4.31)

