extends "res://sculpt.gd"
const DB=preload("res://content.tres")
const Water=preload("res://water.gdshader")
const Rays=preload("res://shafts.gdshader")
const ORN=Color("b7864a")
const ASH=Color("392c2b")
const GOLD=Color("ffdf8a")
var index:int
var rock:Color
var floor_tint:Color
var flora:Color
var sun:Color
var aura:Color
var haze:Color
var table={}
var lights=[]
var motes=[]
var fires=[]
var portals=[]
var panels=[]
var traps=[]
var islands=[]
var topology_ok=false
var hooks=[]
var fx=[]
var cover=[]
var flip=1
var alcove=0
var gate
var secret
var rain
var wave
var rng=RandomNumberGenerator.new()
var low_detail=[]
var t=0.
var path_points=[]
var bg_music=0
var uniforms
var basin_z=8
var depths
var spawn_point=SPAWN
var monster_sites=[]
var extras=[]
var light_runes=[]
var seals={}
var chapter_gate
func start_point(id):
	if id=="home": return spawn_point
	if id=="village" and index!=0 and depths!=null: return depths.point(depths.rest_room)+U*.18
	if id=="village": return Vector3(0,32.15,108.7)
	return Vector3(.54*flip,.23,-33.8)
func height_at(p):
	return floor_y(p.x,p.z)
func near_pit(p):
	return (depths==null and index==6 and absf(p.z-8.)<3.5 and absf(p.x)>1.9) or (depths!=null and depths.in_void(p))
func set_crest(v):
	for k in light_runes:
		k.visible=v
const EXPANDED=6
const MID=Vector3(0,0,-54)
const SPAWN=Vector3(0,.13,16)

func build(b:int, key:int):
	index=b
	rng.seed=key+7087*b
	dice.seed=rng.seed
	flip=1 if rng.randf()>.5 else -1
	alcove=rng.randi_range(-2,2)
	uniforms=DB.biomes[b]
	rock=Color(uniforms[4])
	floor_tint=Color(uniforms[5])
	flora=Color(uniforms[6])
	sun=Color(uniforms[7])
	aura=Color(uniforms[8])
	haze=Color(uniforms[9])
	if index==0:
		spawn_point=Vector3(0,48.14,201.5)
		depths=preload("res://descent.gd").new()
		depths.configure(self)
	elif index<=EXPANDED:
		depths=preload("res://expedition.gd").new()
		depths.configure(self)
	shell()
	if depths==null: waters()
	architecture()
	if depths!=null: depths.build()
	if index==0 or depths==null: landmarks()
	dress()
	vegetation()
	dust()
	finish()
	# Walkable samples used by steering, the map and the topology test.
	path_points=[Vector3(0,0,15),Vector3(0,0,2),Vector3(0,0,-9),Vector3(0,0,-19),Vector3(0,0,-24),Vector3(flip*3,0,-29),Vector3(0,0,-35),MID]
	topology_ok=validate_layout()

# Validate the randomized outline and cover. Gates count as open for this
# check. route.gd additionally exercises elevations with the controller.
func validate_layout():
	if depths!=null: return depths.validate()
	var raster=AStarGrid2D.new()
	raster.region=Rect2i(-26,-69,53,89)
	raster.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	raster.update()
	for z in range(-69,20):
		var west=span(z,-1)+1.25
		var east=span(z,1)-1.25
		for x in range(-26,27):
			if x<west or x>east or (abs(z-8)<4 and abs(x)>1) or (z in [-21,-38] and abs(x)>1):
				raster.set_point_solid(Vector2i(x,z),true)
	for q in cover:
		for x in range(roundi(q.x)-1,roundi(q.x)+2):
			for z in range(roundi(q.z)-1,roundi(q.z)+2):
				raster.set_point_solid(Vector2i(x,z),true)
	for q in [table.east.pos,table.west.pos,table.next.pos,table.haven.pos]:
		var goal=Vector2i(roundi(q.x),roundi(q.z))
		if raster.get_id_path(Vector2i(0,16),goal).is_empty(): return false
	return true

func width(z:float):
	if z>20 or z< -70: return -10.
	var wide=0.
	if z>=-20:
		wide=8.8+4.3*exp(-pow((z-11.)/6.,2.))+8.*exp(-pow((z+8.)/8.,2.))
		wide+=1.1*sin(z*.38+index)
		if z< -15: wide=lerpf(wide,3.6,(-z-15.)/5.)
		if z>17: wide-=1.2*(z-17.)
	elif z>=-38:
		wide=3.6+3.*sin((-z-20.)/18.*PI)
	else:
		wide=maxf(3.4,sqrt(maxf(0,16.4*16.4-pow(z+54,2))))
	return wide

func offset(z):
	return flip*3.2*sin((-z-20.)*PI/18.) if z< -20 and z> -38 else 0.

func span(z,s):
	var w=width(z)
	if z>-17 and z<4 and s==-flip:
		w+=(3.+index*.6)*exp(-pow((z+3.+alcove)/4.1,2))
	if z > -19 and z< -1:
		if s==flip: w+=6.2*exp(-pow((z+9.+alcove)/3.5,2))
		else: w+=3.*exp(-pow((z+6.)/4.,2))
	if z< -39 and z> -68: w+=1.1*sin(index+z*.63+s)
	return offset(z)+s*w

func floor_y(x:float,z:float):
	if z>=-18 and depths!=null: return depths.elevation(x,z)
	var river=clampf(3.5-absf(z-8.),0.,1.) if index!=4 else 0.
	if index==6: river*=7.
	var bank=clampf((absf(x)-5.)/8.,0.,1.)*clampf(1.-abs(z+9.)/10.,0.,1.)
	var hills=bank*(1.9+.45*sin(z*.6+index)+.25*cos(x))
	if z< -38.: hills+=.15*sin(x*.5+index)*cos(z*.46)
	return hills-river*1.2

func pos(x,z):
	return Vector3(x,floor_y(x,z),z)

func bake(v,col):
	var edge=absf(v.x-offset(v.z))/maxf(1.,width(v.z))
	var k=.11+.24*edge+.11*cos(.5*v.z+.36*v.x)+.03*sin(v.z*3.)
	if v.y>1.: k+=.013*v.y
	return col.darkened(clampf(k,-.15,.6))

func shell():
	vertex_tint=bake
	var prev=[]
	var sides=[[],[]]
	var crown=[]
	for z in range(-70,-17 if depths!=null else 21):
		var row=[]
		for i in 31:
			var x=lerpf(span(z,-1),span(z,1),i/30.)
			if i>0 and i<30: x+=rng.randf_range(-.08,.08)
			var q=pos(x,z)
			if z!= -18: q.y+=rng.randf_range(-.048,.048)
			row.append(q)
			if not prev.is_empty() and i>0:
				var col=floor_tint.lerp(rock,.27+rng.randf_range(-.055,.08))
				if absf(x)<2.6 and z> -38: col=col.lerp(sun,.097)
				quad(prev[i-1],row[i-1],q,prev[i],col)
		for j in 2:
			var s=j*2-1
			var p=row[j*30]
			var wall=[p]
			for i in 5:
				var r=[.4,1.4,1.,-1.,-4.][i]
				wall.append(Vector3(p.x+s*(r+rng.randf_range(-.6,.55)),[2.6,5.1,9.,12.,16.][i]+rng.randf_range(-.7,.7),z))
			if z> -70:
				var last=sides[j]
				for i in 5:
					var shade=rock.lightened(.02+rng.randf()*.13)
					if s>0: quad(last[i],wall[i],wall[i+1],last[i+1],shade)
					else: quad(last[i],last[i+1],wall[i+1],wall[i],shade)
			sides[j]=wall
		var ridge=Vector3(0,18.7,z)
		var cap=[sides[0][-1],ridge,sides[1][-1]]
		if not crown.is_empty():
			for j in 2: quad(crown[j],crown[j+1],cap[j+1],cap[j],rock)
		crown=cap
		prev=row
	if depths!=null:
		for j in 2:
			var start=Vector3(sides[j][0].x,0,-18.)
			for k in range(1,5): tri(start,sides[j][k],sides[j][k+1],rock)
			tri(start,sides[j][5],crown[1],rock)
		# The hall terminates under a solid arch above the tunnel.
		quad(sides[0][0]+U*4.58,sides[1][0]+U*4.58,sides[1][0]+U*17.,sides[0][0]+U*17.,rock)
	for z in ([-70] if depths!=null else [-70,20]):
		var p=Vector3(0,7,z)
		box(p,Vector3(24,18,1),rock)
	finish(0,true)
	for i in range(-69,-19 if depths!=null else 20,3):
		for s in [-1,1]:
			var p=pos(span(i,s),i)
			var sz=rng.randf_range(1.,2.7)
			gem(p+U*1.8,Vector3(sz,rng.randf_range(2.7,6.),2.5),rock.lightened(.13*rng.randf()),7,.34)
			# precise shell collision below
			for j in 2:
				var h=rng.randf_range(2.,8.)
				var a=p+Vector3(-s*rng.randf_range(.2,4.),13.-p.y,j*1.5)
				rod(a,a-U*h+X*rng.randf_range(-.9,.9),rng.randf_range(.5,2.4),0.,rock.lightened(rng.randf()*.1),6)
			if i%2!=0:
				var t1=p+Vector3(-s*1.5,-.2,0)
				rod(t1,t1+U*rng.randf_range(1.,4.),.72,.05,rock.lightened(.1))
		var cut=4.2 if i>=-3 and i<9 and index==0 else -1.
		for s in [-1,1]:
			var p=Vector3(span(i,s)*.56+cut*s,15,i)
			gem(p,Vector3(width(i)*.68+1.,rng.randf_range(2.,4.),4.4),rock,8,.27)
	finish(0,true)
	vertex_tint=Callable()

func waters():
	var mat=ShaderMaterial.new()
	mat.shader=Water
	mat.set_shader_parameter("deep",Color("145263") if index==0 else haze.darkened(.32))
	mat.set_shader_parameter("rim",Color("70ffef") if index==0 else sun if index==5 else aura)
	mat.set_shader_parameter("speed",0. if index==4 else 1.)
	var h=-.3 if index!=4 else .055
	if index==6: h=-6.45
	for j in 6:
		for i in 26:
			var p=Vector3(i-13,h,j+5)
			quad(p,p+Z,p+Z+X,p+X,Color.WHITE)
	finish(0,false,1,mat)
	if index in [0,2,4,5]:
		for j in 6:
			var p=Vector3(11.+j*.06,h,6.+j*.68)
			rod(p+U*(9.+.45*j)+X*1.3,p,.35,.47,Color("aaf7fb") if index!=5 else sun,7)
			gem(p,Vector3(.91,.48,.89),aura,6,.35)
		finish(.98,false,.68)
		add_light(Vector3(8,2,7),aura,8,2.3)
	for j in 15:
		var z=4.52+j*.5
		var wood=[Color("896348"),Color("675757"),Color("54b0cf"),Color("964535"),Color("a7cbd6"),Color("4a3935"),Color("443c68")][index]
		box(Vector3(0,-.08,z),Vector3(rng.randf_range(3.6,4.),.21,.42 if index==6 else .463),wood.darkened(rng.randf()*.27),rng.randf_range(-.035,.035))
		for s in [-1,1]: box(Vector3(s*1.43,.034,z),Vector3(.09,.027,.09),ASH)
	solid(Vector3(0,-.125,8),Vector3(3.8,.3,7.95))
	for s in [-1,1]:
		for j in 4:
			var p=Vector3(s*1.82,0,4.3+2.45*j)
			rod(p-U,p+U*1.19,.145,.124,ASH)
			rod(p+U*.93,p+U*1.05,.165,.165,ORN)
			if index in [2,4,6]:
				rod(p+U*.51,p+U*1.61,.22,.014,aura,5)
			elif j<3:
				rod(p+U,p+Z*1.22+U*.79,.046,.046,ORN)
				rod(p+Z*1.22+U*.79,p+Z*2.45+U,.046,.046,ORN)
			else:
				gem(p+U*1.45,Vector3(.17,.25,.17),GOLD)
		solid(Vector3(s*1.85,.32,8),Vector3(.18,.86,7.55))
	finish()
	if index==0:
		var ray=ShaderMaterial.new()
		ray.shader=Rays
		var root=at(Vector3(3,0,3))
		for z in [0.,.65,1.3]:
			root.quad(Vector3(-3.7,0,z),Vector3(3.7,0,z),Vector3(-.3,16,z),Vector3(-7.7,16,z),Color.WHITE)
		root.finish(1,false,.2,ray)
		add_light(Vector3(2,5,2),Color("fff3ae"),14,6.)

func add_light(p,col,r,e,fire=false):
	var o=OmniLight3D.new()
	add_child(o)
	o.position=p
	o.light_color=col
	e*=.75 if not fire else .88
	o.light_energy=e
	o.omni_range=r
	o.omni_attenuation=1.22
	o.distance_fade_enabled=true
	o.distance_fade_begin=18
	o.distance_fade_length=19
	lights.append([o,e,fire])
	return o

func arch(p:Vector3,r:float,h:float,passage=false):
	var col=rock.lightened(.19)
	for side in [-1,1]:
		var foot=p+X*side*r
		for j in 5:
			var q=foot+U*h*(j+.5)/5.
			box(q,Vector3(1.19,h/5.-.032,1.42),col.darkened(rng.randf()*.26))
		for c in [.25,h-.18]:
			box(foot+U*c,Vector3(1.65,.48,1.75),col.lightened(.09))
			box(foot+U*(c+.24),Vector3(1.71,.07,1.78),ORN)
		solid(foot+U*h*.5,Vector3(1.36,h,1.59))
		if passage:
			box(foot+Vector3(side*5,4,0),Vector3(10,11,1.2),rock,0,true)
			for i in 3: gem(foot+Vector3(side*(2+i*2),3,-.25),Vector3(1.9,6.,1.6),rock.lightened(.04*i),7,.24)
	var c=p+U*h
	for i in 15:
		var a=PI*(i+.5)/15.
		var d=Vector3(cos(a),sin(a),0)
		var q=c+r*d
		bricks(q,Vector3(-d.y,d.x,0)*r*.112,-d*(.59 if i!=7 else .86),Z*.74,col.darkened(.08*(i%3)))
		if i%2: rod(c+d*(r-.6)+Z*.78,c+d*(r+.47)+Z*.78,.037,.037,ORN)
	finish(0,true)
	for s in [-1,1]:
		var a=p+Vector3(r*s,1.95,.77)
		rod(a-U*.67,a,.036,.036,GOLD)
		gem(a+U*.15,Vector3(.14,.3,.15),aura,4)
	ring(c+U*(r-.37)+Z*.85,.54,.044,GOLD,4)
	gem(c+U*(r-.37)+Z*.85,Vector3(.13,.27,.12),aura,5)
	finish(1.4)

func camp(p,id):
	for j in 11:
		var a=j*TAU/11
		gem(p+Vector3(cos(a),.12,sin(a))*.82,Vector3(.24,.22,.25),rock.lightened(.25),6,.2)
	for j in 6:
		var l=Vector3(cos(j),0,sin(j))
		rod(p+l*.64+U*.13,p-l*.31+U*.49,.13,.105,ASH)
	var flame=at(p)
	for j in 9:
		var a=Vector3(rng.randf_range(-.39,.39),.28,rng.randf_range(-.39,.39))
		flame.rod(a,a*.53+U*rng.randf_range(.53,1.36),.24,.012,Color("ff6328") if j%2 else GOLD,5)
	flame.finish(1.6)
	fires.append(flame)
	add_light(p+U*1.4,Color("ff9040"),9,6.,true)
	mark(id,"camp",p)
	# Only the spring has a clear pitch. Settlement and arena fires have a hearth.
	if id!="home" or index!=0:
		for side in [-1,1]:
			var post=p+Z*.94*side
			rod(post-U*.11,post+U*1.32,.064,.045,ASH)
			rod(post+U*1.06,post+U*1.17,.081,.079,ORN)
		rod(p+U*1.24-Z*1.06,p+U*1.24+Z*1.06,.045,.047,ASH)
		rod(p+U*.93,p+U*1.24,.024,.024,ORN)
		gem(p+U*.89,Vector3(.26,.21,.26),Color("383236"),8,.035)
		ring(p+U*1.03,.224,.024,ORN,9,true)
		finish()
		return
	var a=p+X*2.32-Z*.91
	var peak=a+U*1.83
	for i in [-1,1]:
		var foot=a+X*i*1.22
		var mid=foot.lerp(peak,.52)-U*.12
		for s in [-1,1]:
			rod(foot+Z*s*1.04,peak+Z*s*1.04,.058,.048,ASH)
			rod(mid+Z*s,foot+Z*s*1.27+X*i*.18,.023,.018,ORN)
		quad(foot-Z*1.11,foot+Z*1.11,mid+Z*1.11,mid-Z*1.11,Color("915132"))
		quad(mid-Z*1.11,mid+Z*1.11,peak+Z*1.11,peak-Z*1.11,Color("b3703c"))
		tri(foot+Z,a+X*i*.56+Z,peak+Z,Color("d49959"))
		tri(foot-Z,a-Z,peak-Z,Color("683e31"))
	rod(peak-Z*1.29,peak+Z*1.29,.067,.064,ORN)
	solid(a+U*.75,Vector3(1.86,1.51,2.13))
	finish()

func mark(id,kind,p):
	table[id]={"kind":kind,"pos":p,"mesh":at(p)}
	return table[id].mesh

func chest(id,p):
	var m=mark(id,"chest",p)
	m.box(U*.33,Vector3(1.22,.68,.8),Color("773e22"))
	m.rod(Vector3(-.61,.68,0),Vector3(.61,.68,0),.399,.399,Color("a46132"),10)
	for s in [-1,1]:
		m.box(X*s*.47+U*.39,Vector3(.093,.78,.84),ORN)
		m.rod(X*s*.47+U*.68,X*s*.56+U*.68,.416,.416,ORN,10)
	m.box(U*.61+Z*.42,Vector3(.28,.27,.066),ORN)
	m.finish()
	m.gem(U*.6+Z*.48,Vector3(.09,.13,.07),GOLD,4)
	m.finish(1.6)

func shrine(id,p):
	var m=mark(id,"seal",p)
	m.rod(Vector3.ZERO,U*.29,.77,.66,rock.lightened(.19),8)
	m.rod(U*.29,U*1.23,.48,.35,rock.lightened(.26),6)
	m.rod(U*1.14,U*1.26,.48,.48,ORN,6)
	m.finish()
	m.gem(U*1.95,Vector3(.31,.61,.31),GOLD,5)
	m.ring(U*1.95,.82,.034,aura,4)
	m.finish(1.48)
	add_light(p+U*1.96,sun,5.,1.94)

func portal(id,p):
	var m=mark(id,"portal",p)
	m.ring(U*1.82,1.93,.28,rock.lightened(.21),14)
	m.ring(U*1.82,1.64,.07,ORN,26)
	m.finish()
	m.ring(U*1.82,1.51,.067,aura,28)
	m.gem(U*1.82,Vector3(.17,.46,.15),GOLD,4)
	m.finish(1.7)
	m.gem(U*1.82,Vector3(1.57,1.68,.23),aura,16)
	m.finish(.92,false,.3)
	portals.append(m)

func architecture():
	if depths==null: camp(Vector3(3.25,0,13.8),"home")
	camp(Vector3(-1.65*flip,0,-33.7),"haven")
	if depths==null and index in [2,4]: arch(Vector3(0,0,2.5),3.45,3.35+index*.55)
	arch(Vector3(0,0,-21),2.85,3.35,true)
	arch(Vector3(0,0,-38),3.02,3.18,true)
	arch(Vector3(0,0,-65),3.5,4.4)
	portal("next",Vector3(0,0,-65))
	if index==0:
		portal("crypt",Vector3(3.15*flip,0,-28.8))
		box(Vector3(0,.89,-37.6),Vector3(9.,1.79,3.5),rock.lightened(.07),0,true)
		box(Vector3(0,1.846,-37.6),Vector3(9.1,.15,3.51),floor_tint,0,true)
		for j in 3:
			box(Vector3(0,1.1,-35.81)+U*j*.31,Vector3(.83-j*.27,.06,.05),GOLD)
		# Decorative blocks on the arena side form a return stair.
		for j in 6:
			var h=1.85-j*.3
			box(Vector3(0,h*.5,-39.75-j*.75),Vector3(4,h,.76),rock.lightened(.17),0,true)
	gate=at(Vector3(0,39.5,135)) if index==0 else at(Vector3(0,0,-21))
	for i in range(-5,6):
		gate.box(Vector3(i*.45,2.85,0),Vector3(.427,5.8,.44),rock.lightened(.07 if i%2 else .11))
	gate.solid(U*4,Vector3(5.2 if index==0 else 14.,8 if index==0 else 14.,.5))
	gate.finish()
	gate.ring(U*1.89+Z*.26,.96,.05,GOLD,4)
	gate.ring(U*1.89+Z*.26,.55,.04,aura,4)
	gate.finish(1.3)
	if depths==null: outer_hall()
	for s in [-1,1]:
		for z in [-45,-61]: anchor(pos(s*8.,z)+U*4.6)
		ruin(pos(s*9,-51),2.9)
		ruin(pos(s*8,-59),1.67)
	for j in 4:
		var p=pos(3*cos(j*PI*.5),-54+3*sin(j*PI*.5))
		rod(p-U*.33,p+U*.045,.62,.55,rock.lightened(.22))
	ring(MID+U*.17,5.,.044,ORN,32,true)
	ring(MID+U*.17,5.46,.065,ORN,32,true)
	finish()
	for z in [15.,0.,-10.,-22.,-31.,-45.,-56.,-65.]:
		if depths!=null and z> -18: continue
		add_light(Vector3(0,4.,z),aura if z<0 else sun,14,2.55)

func outer_hall():
	for s in [-1,1]:
		var q=pos(10.*s,-8.+s*3.+alcove)
		shrine("east" if s>0 else "west",q)
		for d in [0.,1.,2.]:
			var m=pos(s*(5.6+d*.42),-5.-d*5.+s*1.65)
			var h=[2.55,4.75,1.28][int(d)]
			ruin(m,h)
		for z in [-4,-16]: anchor(pos(s*4.,z)+U*4.6)
	var q=pos(flip*13.,-9.-alcove)
	secret=at(q)
	secret.box(U*1.51,Vector3(.5,4.15,4.2),rock.lightened(.05),0,true)
	secret.finish()
	for k in 4: secret.rod(U*(.48+k*.5)+X*(-flip)*.29+Z*.23*(k%2),U*(.98+k*.5)+X*(-flip)*.29+Z*.23*((k+1)%2),.043,.035,aura)
	secret.finish(1.2)
	for s in [-1,1]:
		var a=q+Z*s*2.72
		gem(a+U*.85,Vector3(1.78,4.,1.85),rock.lightened(.11),7,.2)
		solid(a+U,Vector3(2.2,5.,1.75))
		box(a+X*flip*2.15+U,Vector3(5.,5.,1.14),rock,0,true)
	gem(q+U*3.74,Vector3(2.9,1.27,3.),rock,6,.3)
	solid(q+U*3.94,Vector3(4.,2.,6.))
	table["crack"]={"kind":"wall","pos":q-X*flip*.66,"mesh":secret}
	chest("hoard",pos(flip*15.45,q.z))
	chest("cache",pos(-flip*9.,-10.+rng.randi_range(-3,2)))
	chest("ford",pos(-4.2,13.4))
	pickup("journal",Vector3(2.,0,15),16)
	for j in 5:
		var x=rng.randf_range(2.2,4.25)*(-1 if j%2 else 1)
		var z=1.-j*4.26+rng.randf_range(-.6,.6)
		pickup("loot"+str(j),pos(x,z),rng.randi_range(1,5))

func ruin(p,h):
	var stone=rock.lightened(.21)
	var m=at(p)
	m.box(U*.19,Vector3(1.97,.52,1.97),stone)
	m.rod(U*.35,U*h,.89,.7,stone.darkened(.18),7)
	m.rod(U*(h-.27),U*(h-.13),.78,.8,ORN,7)
	m.rod(U*(h-.13),U*(h+.12),.88,.88,stone,7)
	m.gem(U*(h+.12),Vector3(1.05,.3,.93),floor_tint,7,.25)
	m.finish(0,true)
	var block=OccluderInstance3D.new()
	var volume=BoxOccluder3D.new()
	volume.size=Vector3(1.,h,.99)
	block.occluder=volume
	block.position=U*h*.5
	m.add_child(block)
	panels.append(m)
	cover.append(p)

func anchor(p,right=X):
	ring(p,.41,.084,ORN,16,false,right)
	rod(p+U*.4,p+U*6,.037,.037,ASH,5)
	finish()
	gem(p,Vector3(.115,.25,.125),GOLD,4)
	ring(p,.375,.019,Color("ffc666"),12,false,right)
	finish(1.5)
	hooks.append(p)

func pickup(id,p,type):
	var m=mark(id,"item",p)
	table[id]["item"]=type
	if type==16:
		m.box(U*.07,Vector3(.48,.13,.32),GOLD,.33)
	else:
		m.gem(U*.235,Vector3(.16,.24,.16),Color(DB.items[type][4]),5)
		m.rod(U*.39,U*.52,.073,.085,GOLD,6)
	m.finish(1.26)

func dress():
	var lit=at(Vector3.ZERO)
	var web=at(Vector3.ZERO)
	for j in 92:
		var z=rng.randf_range(-68.,17.)
		var s=1 if j%2 else -1
		var p=pos(span(z,s)-s*rng.randf_range(1.25,3.6),z)
		if z< -18. and z> -39.: continue
		if depths!=null and z> -39.: continue
		if z> -18. and z<0. and absf(p.x)<14.: continue
		var h=rng.randf_range(.67,3.8)
		if index==0 or index==3:
			if j%3==0 or index==3:
				var size=h*(.54 if index==0 else 1.35)
				var cap=p+U*size
				rod(p,cap,size*.12,size*.075,Color("ddb276"))
				gem(cap,Vector3(.56,.32,.56)*size,(sun if j%3 else flora),8,.07)
				lit.rod(cap-U*.075*size,cap,size*.46,size*.52,aura,9)
				for v in 6:
					var a=v*TAU/6.
					lit.gem(cap+Vector3(cos(a)*.31,.17,sin(a)*.31)*size,Vector3(.062,.042,.074)*size,GOLD,4)
			else:
				var root=Vector3(p.x+1.23*s,13,p.z)
				var q=root
				for k in 7:
					var step=root.lerp(p,(k+1.)/7.)+Vector3(sin(k)*.53,.25,cos(k))
					rod(q,step,.46-k*.046,.4-k*.046,Color("4f3930"))
					rod(step,step+Vector3(-s*1.55,-1.,.3),.17,.026,Color("604131"))
					q=step
					gem(step,Vector3(.72,.35,.84),flora.darkened(.36),6,.31)
		elif index==1:
			if j%3==0:
				rod(p,p+U*h,.66,.5,rock.lightened(.24))
				box(p+U*h,Vector3(1.3,.23,1.),rock.lightened(.29))
				box(p+U*(h+.54),Vector3(.72,.91,.53),rock.lightened(.18))
			else:
				var q=p+U*(.75+h)
				web.rod(q,q+U*10.,.034,.093,Color("e2d8ff"),4)
				web.gem(q,Vector3(.53,.98,.5),Color("dbcfef"),8,.14)
				for k in 4:
					web.rod(q+U*(k*.33-.6),q+U*(k*.33-.56),.51,.51,Color("998ebc"),7)
			if j%5==0: weave(web,p+U*3.,2.5)
		elif index in [2,4]:
			for k in 4:
				var q=p+Vector3(rng.randf_range(-1.7,1.7),h*(1.+.45*k),rng.randf_range(-1.,1.))
				var col=flora.lerp(aura,.33) if j%5 else sun
				rod(p,q,h*.21,h*.15,col.darkened(.21),5)
				lit.rod(q,q+(q-p)*.19,h*.15,.01,col,5)
		elif index==5:
			for k in 4:
				var q=p+Z*.7*k
				rod(q-U*2.,q+U*(h+k*.59),.84,.8,rock.lightened(k*.024),6)
				lit.rod(q+U*(h+k*.59),q+U*(h+k*.59+.051),.71,.71,sun,6)
		else:
			var q=p+U*(h+1.2)
			gem(q,Vector3(1.22,1.62,1.21),rock.lightened(.17),5,.27)
			lit.ring(q,1.74,.024,aura,9,true)
		if j%7==1:
			var q=p+U*.53
			for k in 3:
				lit.rod(q-U*.5,q+Vector3(.32*(k-1),.12+.43*(k%2),.13*k),.22,.04,aura,5)
	if index==1:
		for s in [-1,1]:
			for z in [-6,-22,-39,-53,-64]:
				weave(web,Vector3(s*4.,5,z),3.9)
			for z in [-25,-29,-33]:
				var p=Vector3(offset(z)+s*2.6,0,z)
				rod(p,p+U*4.8,.22,.21,ASH)
				rod(p+U*4.6,p+U*4.6-X*s*3.,.28,.28,ASH)
	if index in [4,6]:
		for i in 11:
			var a=i*TAU/11.
			var p=MID+Vector3(sin(a),0,cos(a))*13
			if abs(p.x)<4.: continue
			ruin(p,6.5)
			lit.rod(p+U*6.78,p+U*8.7,.6,0.,aura,5)
	lit.finish(1.16)
	web.finish(1.,false,.44)
	finish(0,true)

func weave(m,p,r):
	var rows=[]
	for j in 10:
		var a=j*TAU/10.
		var d=Vector3(cos(a),sin(a),.22*sin(a*3))*r
		m.rod(p,p+d*1.45,.021,.033,Color("d7daff"),3)
		rows.append(d)
	for j in 10:
		for k in range(1,6):
			var a=p+rows[j]*k*.184
			var b=p+rows[(j+1)%10]*k*.184
			var q=(a+b)*.5-U*.14
			m.rod(a,q,.018,.015,Color("dacedf"),3)
			m.rod(q,b,.015,.018,Color("dacedf"),3)

func vegetation():
	for j in 3:
		var temp=at(Vector3.ZERO)
		if j<2:
			for k in 11:
				var dir=Vector3(cos(k*2.4),0,sin(k*2.4))
				var l=dir.cross(U)
				var p=dir*.18
				var h=rng.randf_range(.22,.82)*(1. if j==0 else .6)
				var q=p+dir*.2+U*h*.82
				var t1=p+dir*.63+U*h
				var c=flora.lerp(floor_tint,rng.randf()*.68)
				temp.quad(p,q+l*.105,t1,q-l*.105,c)
				temp.tri(q-l*.105,t1+U*.05,q,c.lightened(.22))
		else: temp.gem(Vector3.ZERO,Vector3(.35,.29,.35),rock.lightened(.14),5,.26)
		var model=temp.finish().mesh
		temp.queue_free()
		for chunk in 5:
			var transforms=[]
			for i in 175:
				var z=rng.randf_range(-69.+chunk*17.5,-51.5+chunk*17.5)
				if depths!=null and z> -23.: continue
				var x=lerpf(span(z,-1),span(z,1),rng.randf())
				if abs(x-offset(z))<2.4 or (absf(z+54.)<11 and abs(x)<10): continue
				if z>11. and absf(x)<6.: continue
				if z< -31 and z> -37: continue
				if index!=0 and index!=3 and j<2 and i%3: continue
				var scale1=rng.randf_range(.36,1.68)
				var b=Basis(U,rng.randf()*TAU).scaled(Vector3.ONE*scale1)
				transforms.append(Transform3D(b,pos(x,z)-U*.04))
			if transforms.is_empty(): continue
			var mm=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=model
			mm.instance_count=transforms.size()
			for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
			var m=MultiMeshInstance3D.new()
			m.multimesh=mm
			var material=StandardMaterial3D.new()
			material.vertex_color_use_as_albedo=true
			material.vertex_color_is_srgb=true
			material.cull_mode=BaseMaterial3D.CULL_DISABLED
			m.material_override=material
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end=40.
			add_child(m)
			low_detail.append(m)

func dust():
	for i in 5:
		var m=at(Vector3.ZERO)
		for j in 126:
			var q=Vector3(rng.randf_range(-12.,12.),rng.randf_range(.05,8.),rng.randf_range(-68.,-20. if depths!=null else 19.))
			var sz=rng.randf_range(.008,.038)
			m.gem(q,Vector3.ONE*sz,GOLD if index==0 else aura,3)
		m.finish(1.7)
		motes.append(m)

func animate(dt):
	for j in islands.size(): islands[j].position.y=4.7+.31*cos(t*.38+j)
	t+=dt
	for a in lights:
		if a[2]: a[0].light_energy=a[1]*(.98+.065*sin(t*11)+.084*cos(t*8.1))
	for i in motes.size():
		motes[i].position=Vector3(sin(t*.45+i),.43*sin(t*.83+i),cos(t*.42+i*.67))
	for a in fires:
		a.scale.y=1.+sin(t*9.)*.112+cos(t*17.)*.09
		a.rotation.y=t
	for p in portals: p.rotation.y=.27*sin(t)

func landmarks():
	# A high gallery is accessible after the first return from the crypt.
	var p=Vector3(-4.71,48.,203.13) if index==0 else Vector3(-flip*9.7,0.,.3)
	var ledge=at(p)
	ledge.box(U*.74,Vector3(4.3,2.34,3.8),rock.lightened(.12),0,true)
	ledge.box(U*1.95,Vector3(4.32,.14,3.82),floor_tint,0,true)
	for k in 4:
		var q=Vector3(flip*2.16,.29+k*.44,.14)
		ledge.rod(q-Z*.54,q+Z*.54,.027,.028,ORN)
	ledge.finish()
	chest("loft",p+U*2.05)
	anchor(p+U*5.1)
	var inset=at(Vector3.ZERO)
	var glow=at(Vector3.ZERO)
	match index:
		0:
			for s in [-1,1]:
				var foot=MID+Vector3(11.5*s,0,-6.)
				inset.rod(foot,foot+U*8.,1.26,.59,Color("643c29"),8)
				for j in 7:
					var q=foot+Vector3(cos(j)*2.3,7.2+j*.28,sin(j)*2.68)
					inset.rod(foot+U*5.,q,.38,.107,ASH)
					inset.gem(q,Vector3(2.8,1.71,2.44),flora.darkened(.29),7,.18)
		1:
			for z in [11.9,6.,1.8,-13.]:
				for s in [-1,1]:
					inset.box(Vector3(s*2.67,2.44,z),Vector3(.41,5.3,.5),ASH,0,true)
					inset.box(Vector3(s*2.67,3.95,z),Vector3(.49,.3,.56),ORN)
					inset.rod(Vector3(s*1.05,4.7,z),Vector3(s*2.64,3.13,z),.18,.18,ASH)
				inset.box(Vector3(0,4.95,z),Vector3(6.8,.6,.52),ASH)
				inset.rod(Vector3(0,4.94,z),Vector3(0,3.56,z),.035,.035,ORN)
				glow.gem(Vector3(0,3.48,z),Vector3(.16,.32,.16),sun,5)
			for s in [-1,1]:
				inset.box(Vector3(.78*s,.068,5.),Vector3(.067,.065,18.3),Color("827c77"))
				for z in [-13.,-8.,-3.]:
					var q=pos(14.*s,z)
					inset.box(q+U*.7,Vector3(1.26,1.45,2.5),rock.lightened(.26))
					inset.box(q+U*1.43,Vector3(1.42,.22,2.65),rock.lightened(.37))
					inset.ring(q+U*1.56,.38,.036,ORN,4,true)
			traps.append([Vector3(1.38,.16,-13),1.62,"web"])
		2:
			for j in 5:
				var a=Vector3(0,5.6+cos(j)*.54,9.-j*6.)
				glow.ring(a,2.7+.26*j,.034,aura,6)
				glow.ring(a,1.8,.027,sun,4)
				inset.rod(a-U*1.22,a+U*.23,.02,.47,flora,6)
				glow.rod(a+U*.23,a+U*1.7,.47,.04,aura,6)
			for i in 4:
				var a=MID+Vector3(cos(.785+i*PI*.5)*13,2.4,sin(.785+i*PI*.5)*13)
				glow.ring(a,1.85,.068,sun,6)
				glow.rod(a,a+U*10,.037,.05,aura)
			traps.append([Vector3(-2.46,.15,-13),1.45,"frost"])
		3:
			for s in [-1,1]:
				for j in 5:
					var q=Vector3(s*(6.5+j*.38),0,10.-j*6.)
					if j>=2: continue
					var y=5.+sin(j)*1.5
					inset.rod(q-U,q+U*y,.48,.256,Color("bb855e"))
					inset.gem(q+U*y,Vector3(2.22,1.2,2.42),flora.lightened(.13),9,.14)
					glow.rod(q+U*(y-.65),q+U*(y-.49),1.39,1.98,aura,9)
					for k in 5:
						var end=q+U*(y-.49)+Vector3(cos(k),0,sin(k))*1.27
						glow.rod(end,end-U*(.5+.17*k),.016,.02,sun)
			traps.append([Vector3(-2.9,.1,-10.),2.15,"poison"])
			traps.append([Vector3(3.1,.14,-14.),1.5,"poison"])
		4:
			for s in [-1,1]:
				for i in 5:
					if i in [1,2]: continue
					var q=Vector3(s*9.4,0,-17.+i*6.2)
					inset.rod(q-U,q+U*5.9,.64,.49,rock.lightened(.21),9)
					inset.rod(q+U*5.85,q+U*6.49,.89,.93,floor_tint,8)
					inset.rod(q+U*6.52,q+U*9.54,.94,.014,aura,6)
					glow.rod(q+U*6.33,q+U*6.42,.965,.966,aura,7)
				for i in 7:
					var q=Vector3(s*(4+i),0,-64.)
					inset.box(q+U*4.3,Vector3(.9,9.,1.4),rock.lightened(.23))
					inset.rod(q+U*8.8,q+U*(11.+cos(i)),.77,.03,aura,5)
					glow.box(q+U*5.7+Z*.75,Vector3(.29,2.4,.12),sun)
				var q=Vector3(3.52*s,6.,2.5)
				inset.box(q+Z*.94-U*1.5,Vector3(1.22,3.4,.063),Color("273957"))
				glow.ring(q+Z+U*(-1.32),.42,.034,GOLD,4)
			traps.append([Vector3(.27,.14,-16.),1.79,"frost"])
		5:
			for s in [-1,1]:
				for j in 4:
					var q=Vector3(s*(6.95+j*.28),.04,9.-5.1*j)
					if j>=2 and j<5: continue
					inset.rod(q-U,q+U*3.56,1.26,.64,rock,7)
					inset.rod(q+U*3.56,q+U*4.75,.64,1.34,rock.lightened(.14),7)
					glow.rod(q+U*4.68,q+U*4.95,1.36,1.17,sun,8)
					for v in 5:
						var l=q+Vector3(cos(v)*.77,4.87,sin(v)*.77)
						glow.rod(l,l+U*(1.37+sin(v)),.38,.02,flora,5)
				for j in 7:
					inset.ring(Vector3(s*3.5,7.2+.82*j,-2.),.58,.096,Color("655351"),8,j%2==1)
				glow.rod(Vector3(s*11.,10.,-51),Vector3(s*10.,.1,-51),.62,.85,sun)
			traps.append([Vector3(2.5,.13,-5.),1.56,"fire"])
			traps.append([Vector3(-1.5,.17,-12.),1.39,"fire"])
		6:
			for j in 12:
				var a=j*TAU/12.
				var node=at(Vector3(cos(a)*9.7,4.,-54+sin(a)*9.7))
				node.gem(Vector3.ZERO,Vector3(2.,.96,2.04),rock.lightened(.16),7,.18)
				node.rod(-U*.37,-U*2.42,1.2,.075,rock,7)
				node.finish(0,true)
				node.ring(Vector3.ZERO,2.36,.027,aura,12,true)
				node.finish(1.44)
				islands.append(node)
			for z in [12.,6.,0.,-6.]:
				glow.ring(Vector3(0,2.,z),4.15,.039,flora,8)
				for s in [-1,1]:
					glow.gem(Vector3(s*4.2,2.,z),Vector3(.18,.68,.18),aura,4)
			traps.append([Vector3(.61,.05,-11.),1.84,"void"])
	inset.finish(0,true)
	glow.finish(1.22)
