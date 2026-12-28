extends Node3D
const DB=preload("res://content.tres")
const Model=preload("res://models.gd")
const Mob=preload("res://foe.gd")
const Boss=preload("res://boss.gd")
const U=Vector3.UP
const World=preload("res://cavern.gd")
const Player=preload("res://player.gd")
const Bag=preload("res://satchel.gd")
const Options=preload("res://controls.gd")
var world
var player
var bag=Bag.new()
var controls=Options.new()
var opts=controls.prefs
var mobs=[]
var boss=null
var target=null
var target_time=0.
var shots=[]
var fields=[]
var temporaries=[]
var effects=[]
var pool={}
var hazards=[]
var state="title"
var hint=""
var hint_time=0.
var combat=0.
var soundscape
var gui
var env
var sky
var sun_light
var now=0.
var cursor=null
var cam
var in_test=false
var regions=[]
var last_time=0.
var pending=""
var args=OS.get_cmdline_user_args()
var last_anchor=0
var focus=null
var ambient=[]
var hit_delay=.0
var return_camp=""
var safe_time=0.

func l(ua,en): return ua if opts.lang==0 else en
func toast(msg,duration=2.7):
	hint=msg
	hint_time=duration
func sound(k,p=null,volume=0.):
	if is_instance_valid(soundscape): soundscape.fx(k,p,volume)

func ray(a,b):
	var q=PhysicsRayQueryParameters3D.create(a,b,1)
	q.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(q)
func clear(a,b):
	return ray(a,b).is_empty()
func safe(p):
	for id in ["home","haven","village"]:
		if id not in world.table: continue
		if p.distance_to(world.table[id].pos)<3.9: return true
	return false

func under_cross(reach,limit):
	var best=null
	var val=0.
	var p=player.cam.global_position
	var f=player.forward()
	for m in mobs:
		if not is_instance_valid(m) or m.dead: continue
		var d=m.center()-p
		var r=d.length()
		if r>reach+m.radius or r<.02: continue
		var alignment=d.normalized().dot(f)
		if alignment<limit-m.radius*.19/maxf(1.,r): continue
		var score=alignment-.003*r
		if score>val and clear(p,m.center()):
			best=m
			val=score
	return best

func device(a,dir,reach,limit):
	if not is_instance_valid(boss): return null
	var pick=null
	var score=limit
	for v in boss.devices:
		var d=v.p-a
		var align=d.normalized().dot(dir)
		if d.length()<=reach+.8 and align>score and clear(a,v.p):
			pick=v
			score=align
	return pick

func strike_node(a,dir,reach,limit,method="hit"):
	if world.depths!=null and world.depths.locks.hit(self,a,dir,reach,method):
		player.hitmark=.18
		return true
	if world.index>0 and world.depths!=null and world.depths.tool(self,a,dir,reach,limit,method):
		player.hitmark=.18
		return true
	if not is_instance_valid(boss): return false
	var n=device(a,dir,reach,limit)
	if n!=null:
		boss.trigger(n)
		player.hitmark=.18
		return true
	for egg in boss.eggs:
		var d=egg.p+U*.52-a
		if d.length()<reach+.65 and d.normalized().dot(dir)>limit:
			egg.m.queue_free()
			boss.eggs.erase(egg)
			spark(egg.p,Color("ffaacc"))
			return true
	return false

func sweep(reach,amount,stagger,back):
	var from=player.cam.global_position
	var aim=player.forward()
	strike_node(from,aim,reach,.38)
	for m in mobs.duplicate():
		if not is_instance_valid(m) or m.dead: continue
		var q=m.center()-from
		var dot=q.normalized().dot(aim)
		if q.length()>reach+m.radius or (dot<.45 and q.length()>1.63) or dot<-.05: continue
		if not clear(from,m.center()): continue
		var sneak=back and m.basis.z.dot(q.normalized())>.49
		var bonus=1.76 if sneak else 1.
		if m.is_boss and m.region==1 and m.stun>0: bonus*=1.12
		m.damage(amount*bonus*player.blade_hit(m),stagger)
		sound("clash",m.center(),-5.)
		player.shake=maxf(player.shake,.066)
		hit_delay=.045

func fracture(power):
	var axis=-player.basis.z
	var hit=[]
	for j in 7:
		var p=player.position+axis*(1.+j*1.1)
		var ground=ray(p+U*.93,p-U*1.27)
		if ground.is_empty() or not clear(player.cam.global_position,p+U*.73): break
		p=ground.position
		spark(p+U*.18,world.sun)
		for m in mobs.duplicate():
			if m in hit or m.dead: continue
			if m.position.distance_to(p)<1.32+m.radius and clear(p+U*.35,m.center()):
				hit.append(m)
				m.damage(power,1.12)
	hit_delay=.07

func area(p,r,amount,stagger):
	for m in mobs.duplicate():
		if is_instance_valid(m) and p.distance_to(m.position)<=r and clear(p+U,m.center()):
			m.damage(amount,stagger)
	var flash=Model.new()
	world.add_child(flash)
	flash.position=p+U*.24
	flash.ring(Vector3.ZERO,r,.068,Color(DB.weapons[bag.weapon][8]),30,true)
	flash.finish(1.6)
	effects.append([flash,.37,"wave",.37])

func line(a,b,col,life):
	if a.distance_to(b)<.001: return
	var node=Model.new()
	world.add_child(node)
	node.rod(a,b,.024,.026,col,5)
	node.finish(1.5)
	effects.append([node,life,"line",life])

func spark(p,c):
	var node=acquire("spark",c)
	node.position=p
	node.rotation.y=randf()*TAU
	effects.append([node,.22,"spark",.22])

func acquire(key,c):
	if not pool.has(key): pool[key]=[]
	if not pool[key].is_empty():
		var obj=pool[key].pop_back()
		obj.visible=true
		obj.scale=Vector3.ONE
		return obj
	var m=Model.new()
	world.add_child(m)
	if key=="spark":
		for j in 9:
			var a=Vector3(sin(j*2.4),sin(j*6.9),cos(j*2.4))
			m.rod(a*.25,a*.61,.043,.003,Color("ffcc6b"),4)
	elif key=="arrow":
		m.rod(Vector3.BACK*.41,Vector3.FORWARD*.15,.018,.01,c,5)
		m.rod(Vector3.ZERO,Vector3.FORWARD*.2,.047,.001,Color.WHITE,4)
	else:
		m.gem(Vector3.ZERO,Vector3(.12,.12,.21),c,6)
		m.rod(Vector3.BACK*.52,Vector3.ZERO,.005,.083,Color.WHITE)
	m.finish(1.63)
	return m

func recycle(obj,key):
	obj.visible=false
	pool[key].append(obj)

func shoot(p,dir,typ,power,shooter):
	var enemy=shooter!=null
	var color={"poison":"93e54a","enemy":"ff5c42","arrow":"ffcf84","fire":"ff7720","frost":"70eaff","magic":"85bbff"}[typ]
	var node=acquire(typ,Color(color))
	node.position=p
	if abs(dir.y)<.995: node.look_at(p+dir,U)
	shots.append({"mesh":node,"v":dir*(10.7 if enemy else 51. if typ=="arrow" else 32.),"type":typ,"power":power,"evil":enemy,"source":shooter,"ttl":3.2})

func advance_shots(dt,own_dt=-1.):
	for i in range(shots.size()-1,-1,-1):
		var s=shots[i]
		var a=s.mesh.position
		var step=dt if s.evil or own_dt<=0 else own_dt
		var b=a+s.v*step
		s.ttl-=step
		var wall=ray(a,b)
		var gone=not wall.is_empty() or s.ttl<=0
		if not wall.is_empty(): b=wall.position
		if s.evil:
			var foot=player.position
			var near=Geometry3D.get_closest_point_to_segment(foot+U*.88,a,b)
			if near.distance_to(foot+U*clampf(near.y-foot.y,.36,player.cam.position.y))<.49:
				if player.dash>0 and 8 in bag.equipped:
					s.evil=false
					s.v*=-2.
					s.power*=2.
					sound("clash")
				else:
					player.hurt(s.power,s.source if is_instance_valid(s.source) else null,s.type)
					gone=true
		else:
			if strike_node(a,s.v.normalized(),a.distance_to(b),.93):
				gone=true
			else:
				for m in mobs.duplicate():
					if not is_instance_valid(m) or m.dead: continue
					var q=Geometry3D.get_closest_point_to_segment(m.center(),a,b)
					var high=m.height*.64
					var v=m.center()+U*clampf(q.y-m.center().y,-high,high)
					if q.distance_to(v)<m.radius+.14:
						var precise=q.y>m.center().y+m.height*.21
						var mult=1.62 if precise and bag.weapon==2 else 1.
						m.damage(s.power*mult,.54 if s.type=="frost" else .12,s.type)
						gone=true
						break
		# A lethal boss hit recycles the whole volley in killed().
		if shots.is_empty(): return
		if gone:
			recycle(s.mesh,s.type)
			shots.remove_at(i)
		else: s.mesh.position=b

func patch(p,r,duration,element):
	var m=Model.new()
	world.add_child(m)
	p.y=maxf(p.y,.17)
	m.position=p
	var c=Color({"web":"d4c7ff","poison":"b5e94e","ice":"5bddff","warm":"ffcb5b","root":"f79a44","frost":"7cb6fc","fire":"ff4e12","void":"d48bff"}[element])
	m.ring(Vector3.ZERO,r,.048,c,21,true)
	if element=="web":
		for j in 9: m.rod(Vector3.ZERO,Vector3(cos(j*.7),0,sin(j*.7))*r,.017,.017,c,4)
	m.finish(1.42)
	m.rod(Vector3.ZERO,U*.034,r,r,c,22)
	m.finish(1.07,false,.32)
	fields.append({"m":m,"r":r,"ttl":duration,"age":0.,"type":element,"col":c})

func advance_fields(dt):
	for j in range(fields.size()-1,-1,-1):
		var a=fields[j]
		a.ttl-=dt
		a.age+=dt
		var p=a.m.position
		if a.ttl<=0:
			a.m.queue_free()
			fields.remove_at(j)
			continue
		if a.age<.72 and a.type not in ["ice","warm"]:
			a.m.scale=Vector3.ONE*(.85+.15*sin(a.age*19.))
			continue
		a.m.scale=Vector3.ONE
		if not a.has("up"):
			a.up=true
			if a.type in ["root","fire","poison","void"]:
				for i in 9:
					var q=Vector3(cos(i),0,sin(i))*a.r*.64
					a.m.rod(q,q+U*(1.+sin(i)*.36)+Vector3(.21,0,.24),.193,.01,a.col,5)
				a.m.finish(1.1,false,.62)
		if a.type=="ice":
			for m in mobs:
				if m.position.distance_to(p)<=a.r: m.chill=1.35
		elif player.grapple<=0 and player.is_on_floor() and absf(p.y-player.position.y)<.36 and Vector2(p.x,p.z).distance_to(Vector2(player.position.x,player.position.z))<=a.r and clear(p+U*.32,player.position+U*.5):
			match a.type:
				"web": player.web=.77
				"warm": player.cold=0.
				"void":
					player.velocity+=player.position.direction_to(p)*dt*37.
					player.hurt(7,null,a.type)
				_: player.hurt(8,null,a.type)
	for j in range(effects.size()-1,-1,-1):
		var e=effects[j]
		e[1]-=dt
		if e[1]<=0:
			if e[2]=="spark": recycle(e[0],"spark")
			elif e[2]=="beam":
				var q=Geometry3D.get_closest_point_to_segment(player.position+U,e[4],e[5])
				if q.distance_to(player.position+U)<1.26: player.hurt(19,null,"magic")
				e[0].queue_free()
			else: e[0].queue_free()
			effects.remove_at(j)
		elif e[2]=="melt": e[0].scale=Vector3.ONE*minf(1.,e[1]*1.6)
		elif e[2] in ["spark","wave"]: e[0].scale=Vector3.ONE*(1.02-e[1]/e[3])

func beam(a,b):
	var dest=a+a.direction_to(b)*25.
	var w=ray(a,dest)
	if not w.is_empty(): dest=w.position
	var m=Model.new()
	world.add_child(m)
	m.rod(a,dest,.093,.148,Color("ff8056"))
	m.finish(1.55)
	effects.append([m,.78,"beam",.78,a,dest])

func obstacle(p,size,dur):
	if player.position.distance_to(p)<3.: return
	var m=Model.new()
	world.add_child(m)
	m.position=p
	if world.index==2:
		for j in 9:
			var base=Vector3((j-4.)*.434,-.26,sin(j*2.)*.07)
			var tip=base+U*size.y*(.89+.17*sin(j*3.72))+Vector3((j-4.)*.083,0,0)
			m.rod(base,tip,.34,.2,world.flora.darkened(.52+.045*(j%3)),5)
			m.rod(tip,tip+U*.59,.206,.005,world.aura,5)
		m.finish(.94,true)
	else:
		m.rod(-U*.85,U*(size.y-.16),.2,1.61,world.rock.lightened(.08),9)
		m.rod(U*(size.y-.16),U*size.y,1.61,1.53,world.floor_tint,9)
		m.finish(0,true)
		m.ring(U*(size.y-.14),1.6,.038,world.sun,9,true)
		m.ring(U*(size.y+.02),.73,.026,world.aura,4,true)
		m.finish(1.35)
	effects.append([m,dur,"wall",dur])

func ice_step(p):
	var floe=Model.new()
	world.add_child(floe)
	floe.position=Vector3(p.x,-.233,p.z)
	floe.rod(-U*.046,U*.004,.84,.71,Color("3c9cac"),7)
	for j in 5:
		var d=Vector3(sin(j*1.256),0,cos(j*1.256))
		floe.rod(d*.15+U*.008,d*.64+U*.01,.008,.021,Color("a6fff7"),4)
	floe.finish(.95,false,.83)
	effects.append([floe,1.6,"melt",1.6])

func shatter():
	if world.cover.size()<=6: return
	var q=world.cover.pop_back()
	patch(q,2.85,8.,"root")
	for m in world.panels:
		if is_instance_valid(m) and m.position.distance_to(q)<1.:
			spark(q+U,world.sun)
			m.queue_free()
			break

func spotted(m):
	if m.kind not in bag.seen: bag.seen.append(m.kind)
	m.voice()

func spawn(id,p,key,copy=false):
	var m=Mob.new()
	world.add_child(m)
	m.init(self,id,p,key)
	mobs.append(m)
	if copy:
		m.summoned=true
		m.hp=19.
		m.alert=9.
		m.last_pos=player.position
		m.active=true
	return m

func clone(id,p):
	spawn(id,p,"minion",true)
