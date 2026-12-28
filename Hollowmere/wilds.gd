extends RefCounted
## Pair two ordinary cells into a 36 m cavern. All other edges keep their
## original sockets so the quest graph, map and geometry agree.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GOLD=Color("ffd57b")
const BEAM=Color("744739")
var rooms={}
var spans=[]
var shortcuts={}
var landings=[]
var lesson
var chapter
var variant_names=["ravine","shaft","lake","terraces","ruins"]

func plan(d,region,rng):
	chapter=region
	var safe=[]
	var edges=[]
	var main=[]
	var side=[]
	var reserved=[Vector2i.ZERO,d.ramp_start]
	if region>0:
		reserved.append_array([d.rest_room,d.secret_id,d.relic_room])
		reserved.append_array(d.wing.values())
		reserved.append_array(d.crossings)
		reserved.append_array(d.currents.keys())
		reserved.append_array(d.bending.keys())
		reserved.append_array(d.ice)
		# Bounded relief variation preserves the steepest legal ramp.
		for id in d.cells:
			if id in reserved: continue
			var lo=-1.46
			var hi=1.46
			for delta in d.cells[id].doors:
				var dh=d.cells[id+delta].h-d.cells[id].h
				lo=maxf(lo,dh-4.94)
				hi=minf(hi,dh+4.94)
			if lo<hi: d.cells[id].h+=rng.randf_range(lo,hi)
		for id in d.cells:
			if id in reserved or id.y<1: continue
			for step in [Vector2i.RIGHT,Vector2i.DOWN]:
				var nb=id+step
				if nb in reserved or nb not in d.cells or step in d.cells[id].doors: continue
				if absf(d.cells[id].h-d.cells[nb].h)<4.96: edges.append([id,nb])
		for j in mini(3,edges.size()):
			var pair=edges.pop_at(rng.randi_range(0,edges.size()-1))
			d.link(pair[0],pair[1])
			for i in 2:
				if pair[i] not in shortcuts: shortcuts[pair[i]]=[]
				shortcuts[pair[i]].append(pair[1-i])
		for key in d.routes[0]: main.append(Vector2i(key[0],key[1]))
	for id in d.cells:
		if id in reserved: continue
		if region==0 and (abs(id.x)!=1 or id.y not in [1,2]): continue
		for step in [Vector2i.DOWN,Vector2i.RIGHT]:
			var nb=id+step
			if nb not in d.cells or step not in d.cells[id].doors or nb in reserved: continue
			if step==Vector2i.DOWN and nb.y in d.CUTS: continue
			if region==0 and (nb.y!=2 or id.y!=1 or id.x!=d.path_side): continue
			var pair=[nb,id] if nb.y>=id.y else [id,nb]
			if id in main and nb in main: safe.append(pair)
			else: side.append(pair)
	# Draw independently from main path and detours. The generator never
	# uses the player's current inventory or a global random stream.
	var kinds=[0,1,2,3,4]
	for candidates in [safe,side]:
		var budget=2 if candidates==safe else 3
		while not candidates.is_empty() and budget>0:
			var pair=candidates.pop_at(rng.randi_range(0,candidates.size()-1))
			if rooms.has(pair[0]) or rooms.has(pair[1]): continue
			var a=d.point(pair[0])
			var b=d.point(pair[1])
			if kinds.is_empty(): kinds=[0,1,2,3,4]
			var mode=kinds.pop_at(rng.randi_range(0,kinds.size()-1))
			if region==0: mode=2
			var side1=(b-a).cross(U).normalized()*(1 if rng.randi()%2 else -1)
			var route=[a]
			var climb=spans.is_empty() or mode==1
			var count=3 if climb or mode==0 else 4
			for j in range(1,count):
				var t=float(j)/count
				var p=a.lerp(b,t)
				var out=sin(PI*t)*rng.randf_range(.9,2.86)
				if mode==1:
					out=sin(t*TAU)*2.62
					p.y-=sin(t*PI)*2.34
				if mode==3: out=sin(PI*t)*4.97
				if mode==4: out=.29*sin(t*TAU)
				p+=side1*out+U*sin(t*PI)*rng.randf_range(-.24,.42)
				if climb:
					p=a.lerp(b,t)*Vector3(1,0,1)+U*((a.y if j==1 else b.y)+3.61)+side1*(1.45 if j==1 else -1.45)
				route.append(p)
			route.append(b)
			var rec={"climb":climb,"ids":pair,"kind":mode,"route":route,"h":rng.randf_range(14.,20.),"side":side1}
			spans.append(rec)
			for id in pair: rooms[id]=rec
			budget-=1

func valid(d):
	for span in spans:
		for i in range(1,span.route.size()):
			var a=span.route[i-1]
			var b=span.route[i]
			# Check both approaches with only the basic ring, no upgrades.
			if maxf((a+U*1.56).distance_to(b+U*3.07),(b+U*1.56).distance_to(a+U*3.07))>11.4: return false
			if span.h<absf(b.y-a.y)+5.: return false
		for id in span.ids:
			if id not in d.cells: return false
	return true

func fallen(d,p):
	return p.y<d.elevation(p.x,p.z)-5.8

func footing(p):
	for q in landings:
		if absf(q.y-p.y)<.31 and Vector2(q.x-p.x,q.z-p.z).length()<1.38: return q+U*.14
	return null

func build(d,id):
	var span=rooms[id]
	if id!=span.ids[0]: return
	var a=d.w.get_ref()
	var m=d.part(d.point(id))
	var glow=d.part(m.position)
	var bottom=minf(0.,span.route.back().y-m.position.y)-21.
	var top=span.h
	var flow=span.kind==2
	# A continuous outer cap seals the two vaults above their shared arch.
	var length_axis=span.route.back()-span.route.front()
	length_axis.y=0.
	m.box(length_axis*.5+U*(top+3.55),Vector3(18.+absf(length_axis.x),.48,18.+absf(length_axis.z)),a.rock)
	var rock=a.rock.lerp(a.floor_tint,.15)
	for k in 2:
		var key=span.ids[k]
		var base=d.point(key)-m.position
		var inward=span.ids[1-k]-key
		var ridge=base*Vector3(1.,0.,1.)
		var apex=ridge+U*(top+3.2)+span.side*1.72
		var river=Vector3.ZERO
		var decor=d.part(m.position)
		# The sides keep a clear strip at every doorway. High shelves and
		# mineral seams continue down past the edge of the player's route.
		for door in [d.N,d.E,d.S,d.W]:
			var dir=d.axis(door)
			var side=dir.cross(U)
			var center=ridge+dir*9.
			if door==inward:
				# A high, open arch between adjoining volumes.
				for sign1 in [-1,1]:
					var lip=center+side*sign1*9.+U*top
					m.tri(lip,center+U*top,apex,rock)
				continue
			var open=door in d.cells[key].doors
			var half=d.cells[key].doors.get(door,1.45)
			var rise=d.edge(key,door) if open else 0.
			var threshold=base+dir*9.+U*rise
			var peak=threshold+U*4.16
			var inner=base+dir*2.72
			if open:
				m.floor_quad(inner-side*half,inner+side*half,threshold+side*half,threshold-side*half,a.floor_tint)
				for s in [-1,1]:
					m.rod(inner+side*s*half-U*.17,threshold+side*s*half-U*.17,.17,.16,rock)
					glow.gem(inner+side*s*half+U*.09,Vector3(.12,.12,.12),a.aura,5)
			else: river=center
			for sign1 in [-1,1]:
				var v=side*sign1
				var low=center+v*9.+U*bottom
				var high=center+v*9.+U*top
				var jamb=threshold+v*half
				var shoulder=jamb+U*3.85
				var ribs=center+v*5.65-dir*d.rand_size(.44,1.25)
				var floor1=center+v*half+U*bottom
				for band in 4:
					var ledge=ribs+U*(base.y-10.+band*5.86+.87*sin(band+v.x))+v*.48
					var lip=ledge-dir*1.57
					decor.gem(ledge,Vector3(2.32,1.05,2.21),rock.lerp(a.flora,.17),6,.32)
					decor.gem(lip-U*.4,Vector3(.78,1.46,.73),rock,5,.3)
					for j in 3:
						var root=lip+v*(j-1)*.52
						var tip=root+U*(1.46+.7*cos(j+band*1.84))-dir*(.46+.2*j)
						if chapter==3:
							decor.rod(root,tip,.19,.14,BEAM)
							decor.gem(tip,Vector3(.71,.4,.73),a.flora,7,.19)
							glow.rod(tip-U*.20,tip-U*.16,.34,.62,a.aura,6)
						elif chapter in [2,4,5]:
							decor.rod(root-U*.68,tip,.42,.24,a.flora.lerp(rock,.52),5)
							glow.rod(tip,tip+U*.39-dir*.13,.24,.006,a.aura if chapter!=5 else a.sun,5)
						elif chapter in [0,1]:
							var toe=root-U*(1.84+.97*sin(j*1.54))
							decor.rod(root,toe,.063,.018,a.flora if chapter==0 else a.rock.lightened(.25),5)
							glow.gem(toe,Vector3(.048,.13,.048),a.aura,4)
						else:
							decor.gem(tip,Vector3(.36,.7,.41),a.flora.darkened(.58),5,.28)
							glow.rod(tip-U*.64,tip-U*1.4,.031,.014,a.sun,4)
				var crown=center+v*half+U*top
				var arch=center+U*top
				# Shared vertical borders and irregular projecting rock strata.
				var prev=[low,ribs+U*bottom,floor1]
				for t in [.31,.52,.77,1.]:
					var level=lerpf(bottom,top,t)
					var row=[low.lerp(high,t),ribs+U*level-dir*d.rand_size(.03,1.07),floor1.lerp(crown,t)]
					for j in 2: m.quad(prev[j],prev[j+1],row[j+1],row[j],d.tint(rock))
					prev=row
					if t<1.: m.gem(row[1],Vector3(1.68,2.71,1.84),d.tint(rock),6,.32)
				m.tri(high,prev[1],apex,rock)
				m.tri(prev[1],crown,apex,d.tint(rock))
				m.tri(crown,arch,apex,rock)
				if open:
					m.quad(center+U*bottom,floor1,jamb,threshold,rock)
					m.quad(shoulder,peak,arch,crown,rock)
					m.rod(shoulder+v*.31,peak+U*.23,.39,.25,d.tint(rock),6)
				else:
					m.quad(center+U*bottom,floor1,crown,arch,rock)
				m.floor_tri(ridge+U*bottom,center+U*bottom,low,rock.darkened(.55))
				for j in 3:
					var tip=high.lerp(crown,d.rand_size(.05,.87))-dir*d.rand_size(.2,2.6)
					m.rod(tip+U*2.,tip-U*d.rand_size(1.45,7.2),d.rand_size(.31,1.3),.015,d.tint(rock),6)
		decor.finish()
		if chapter==5 and not flow:
			var below=ridge-U*12.8
			glow.box(below,Vector3(18.,.12,18.),Color("fc5719"))
			for j in 10:
				var rock_tip=below+X*6.*sin(j*1.34)+Z*7.32*cos(j*2.11)
				decor.rod(rock_tip,rock_tip+U*(1.+4.84*absf(sin(j))),1.3,.72,rock,6)
			decor.finish()
		if flow:
			var water=d.part(m.position+ridge)
			var y=minf(0.,span.route.back().y-m.position.y)-6.85
			water.quad(Vector3(-9,y,-9),Vector3(-9,y,9),Vector3(9,y,9),Vector3(9,y,-9),Color.WHITE)
			d.stream_finish(water)
			if river!=Vector3.ZERO:
				var waterfall=river.lerp(ridge,.23)
				var spray=d.part(m.position)
				var cascade=ShaderMaterial.new()
				cascade.shader=preload("res://cascade.gdshader")
				for j in range(-2,3):
					var v=(river-ridge).cross(U).normalized()
					var src=waterfall+U*(top+3.84)+v*j*.52
					var toe=waterfall+U*(y-.14)+v*j*.6
					spray.rod(src,toe,.29,.39,a.aura.lerp(a.rock,.48),5)
					glow.gem(toe,Vector3(1.15,.53,1.12),a.aura,6,.17)
				spray.finish(.92,false,.73,cascade)
		# Entrance island and earth where the three approach paths join it.
		for axis in [X,Z,-X,-Z]:
			var side=axis.cross(U)
			var corner=base+axis*2.72+side*2.37
			var cut=base+axis*2.37+side*2.72
			var first=base+axis*2.72-side*2.37
			m.floor_tri(base,first,corner,a.floor_tint)
			m.floor_tri(base,corner,cut,a.floor_tint)
			m.quad(corner,first,first-U*.64,corner-U*.64,rock)
			m.quad(cut,corner,corner-U*.64,cut-U*.64,rock)
		m.rod(base-U*.57,base-U*8.7,3.14,1.,rock,8)
		for j in 7:
			var ang=j*TAU/7.
			m.gem(base+X.rotated(U,ang)*2.52-U*1.94,Vector3(.93,1.32,1.09),d.tint(rock),6,.31)
		a.add_light(d.point(key)+U*5.,a.aura,15.4,4.61)
		var loot_key="cache_%d_%d"%[key.x,key.y]
		if k==1 and abs(key.x)>=2: a.chest(loot_key,m.position+base+span.side*1.86)
	# Suspended platforms have a flat top and a real underside. No invisible
	# catwalk through the void. The list is also used by the rescue system.
	for i in span.route.size():
		var p=span.route[i]
		var q=p-m.position
		landings.append(p)
		if i>0 and i<span.route.size()-1:
			if span.kind==4:
				for j in range(-3,4):
					var across=(span.route.back()-span.route.front()).cross(U).normalized()
					m.bricks(q-U*.115+across*j*.45,across*.226,U*.115,across.cross(U)*d.rand_size(1.31,1.69),BEAM.lightened(.026*j))
				for sign1 in [-1,1]:
					var rope=q+span.side*sign1*1.4
					m.rod(rope,rope+U*(top-rope.y+1.),.06,.053,BEAM)
			else:
				m.rod(q-U*.43,q,1.83,1.67,a.floor_tint,9)
				m.rod(q-U*5.,q-U*.43,.49,1.83,rock,8)
				if span.kind==3 and not span.climb: m.rod(q-U*1.26,q+span.side*5.6-U*2.,1.26,1.87,rock)
			for k in 6:
				var v=X.rotated(U,k*PI/3.)
				var tip=q+v*1.18+U*.036
				glow.rod(tip,q+v.rotated(U,.59)*1.18+U*.036,.033,.033,a.aura,4)
		# A visible chain reaches the actual vault; only the ring is a target.
		a.anchor(p+U*3.07,span.side)
		glow.rod(q+U*8.9,q+U*(top-q.y+2.),.034,.024,GOLD,4)
	var tower=span.route.back()-m.position-span.side*5.48+length_axis.normalized()*4.56
	landmark(m,glow,tower,a,span.kind)
	m.finish(0,true,1.,d.stone)
	glow.finish(1.31)

func landmark(m,g,p,a,kind):
	var base=p-U*1.2
	m.rod(base-U*18.,base,1.4,1.89,a.rock,7)
	for j in 5:
		var step=base+U*(j*.45)
		m.rod(step,step+U*.41,1.92-j*.12,1.86-j*.12,a.rock.lightened(.12),9)
	var crown=base+U*2.1
	for j in 6:
		var v=X.rotated(U,j*TAU/6.)
		var toe=crown+v*1.25
		var h=2.8+float(j%3)*1.25
		if chapter in [0,3]:
			m.rod(toe,toe+U*h,.32,.2,BEAM)
			m.gem(toe+U*h,Vector3(1.32,.76,1.36),a.flora,8,.2)
			g.rod(toe+U*(h-.45),toe+U*(h-.39),.84,1.06,a.aura)
		elif chapter==1:
			m.rod(toe,toe+U*7.,.16,.14,BEAM)
			m.rod(toe+U*7.,crown+U*9.,.13,.096,BEAM)
			g.rod(toe+U*4.,crown+U*6.,.026,.04,a.aura)
		elif chapter==5:
			m.rod(toe,toe+U*h,.63,.56,a.rock,6)
			g.rod(toe+U*h,toe+U*(h+1.45),.47,.01,a.sun,5)
		else:
			m.rod(toe,toe+U*h,.44,.34,a.flora,6)
			g.rod(toe+U*h,toe+U*(h+1.4),.34,.006,a.aura,6)
	g.ring(crown+U*6.4,1.43+kind*.12,.076,a.sun,8)
	g.gem(crown+U*6.4,Vector3(.41,1.05,.5),a.aura,6)
