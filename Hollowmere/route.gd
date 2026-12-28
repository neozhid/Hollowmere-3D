extends RefCounted
## Route integration test. Uses the controller & collisions at fixed 60 Hz.
var g
var p
var errors=[]
var stamp=0
var trace_y=100.
func frame():
	await g.get_tree().physics_frame
	var before=p.position
	p.tick(1./60)
	g.world.depths.locks.tick(g,1./60.)
	if g.world.index>0: g.world.depths.mechanisms(g,1./60.)
	if g.world.index==0 and (p.hp<=0 or before.distance_to(p.position)>1.2) and trace_y>0:
		print("FALL ",before," to ",p.position," vel ",p.velocity," hp ",p.hp)
		if p.hp<=0: trace_y=-1
	g.check_near()

func walk(x,z,tolerance=.52):
	var end=Vector3(x,0,z)
	var start=p.position
	var count=ceil(start.distance_to(end)*14.)+64
	Input.action_press("forward")
	for i in int(count):
		var delta=end-p.position
		delta.y=0
		if delta.length()<tolerance: break
		p.rotation.y=atan2(-delta.x,-delta.z)
		await frame()
	Input.action_release("forward")
	for j in 10: await frame()
	if Vector2(end.x-p.position.x,end.z-p.position.z).length()>tolerance+.38:
		errors.append("walk "+str(end)+" stuck at "+str(p.position))
		print(errors.back()," from ",start)
		for i in p.get_slide_collision_count(): print(p.get_slide_collision(i).get_normal(),p.get_slide_collision(i).get_collider().get_parent().position)
		return false
	return true

func use(id):
	var d=g.world.table[id].pos-p.position
	p.rotation.y=atan2(-d.x,-d.z)
	g.check_near()
	if g.nearby!=id:
		print("interaction miss ",id," got ",g.nearby," at ",p.position)
		errors.append("use "+id)
		return
	g.interact()

func cross_span(span,dest):
	var path=span.route.duplicate()
	if span.ids[0]==dest: path.reverse()
	for j in range(1,path.size()):
		for wait in 140:
			if p.travel_cd<=0. and p.stamina>=19. and p.is_on_floor() and not p.air_hook and not p.cable.active: break
			await frame()
		var origin=p.position
		var goal=path[j]
		p.cam.look_at(goal+Vector3.UP*3.07,Vector3.UP)
		p.hook(false)
		for t in 100:
			await frame()
			if t>16 and p.is_on_floor() and not p.cable.active: break
		p.cam.rotation=Vector3.ZERO
		if p.position.distance_to(goal)>1.92:
			errors.append("crossing "+str(origin)+" #"+str(j)+" "+str(p.position)+" vs "+str(goal))
			print(errors.back())
			return false
	return true

func unlock_tier(d,panel):
	var gates=d.locks
	var lock=gates.stages[panel.stage]
	if lock.open: return true
	if not await walk(panel.p.x,panel.p.z+4.12,.24): return false
	var picks=[]
	match lock.mode:
		gates.MIRROR:
			for j in 3:
				for n in (4-((lock.value>>(j*2))&3))%4: picks.append(j)
		gates.FROST:
			for n in range(1,8):
				var lights=lock.value
				for j in 3:
					if n & (1<<j): lights^=gates.MASKS[j]
				if lights==7:
					for j in 3:
						if n & (1<<j): picks.append(j)
					break
		gates.BALANCE:
			for j in 3:
				if (lock.target^lock.value)&(1<<j): picks.append(j)
		gates.BLOOM: picks=[0,1,2]
		_: picks=lock.order.duplicate()
	p.lamp.visible=true
	for i in picks:
		for wait in 260:
			if p.mp>=25. and p.stamina>=12. and p.hook_cd<=0 and not p.cable.active and p.recovery<=0. and (lock.mode!=gates.BLOOM or gates.ready_flower(i)): break
			await frame()
		p.cam.look_at(panel.targets[i].p,Vector3.UP)
		if lock.mode in [gates.BLOOM,gates.FROST]: p.light_pulse()
		else: p.hook(false)
		for wait in 32: await frame()
	p.cam.rotation=Vector3.ZERO
	print("TIER ",lock.key," ",lock.open," ",lock.value," at ",p.position," inputs ",picks)
	if not lock.open: errors.append("tier "+lock.key)
	return lock.open

func follow(seq):
	var d=g.world.depths
	var prev=null
	for s in seq:
		var id=Vector2i(s[0],s[1])
		var prev_id=prev if prev!=null else d.locate(p.position)
		if prev_id in d.locks.doors and prev_id+d.N==id:
			if not await unlock_tier(d,d.locks.doors[prev_id]): return false
		if id in d.broken:
			var pair=d.broken[id]
			if not await walk(pair[0].x,pair[0].z,.18): return false
			if not await cross_span({"ids":[prev_id,id],"route":pair},id): return false
			prev=id
			continue
		if id in d.wild.rooms and prev in d.wild.rooms[id].ids:
			if not await cross_span(d.wild.rooms[id],id): return false
		if not await walk(s[0]*18.,s[1]*18.): return false
		prev=id
		if p.hp<=0: return false
	return true
func grotto():
	p.shield=1600
	p.lamp.visible=true
	var side=g.world.flip
	if "ford" in g.args:
		await walk(0,182.61)
		p.rotation.y=0.
		Input.action_press("forward")
		for j in 48:
			if j==9: Input.action_press("jump")
			if j==11: Input.action_release("jump")
			await frame()
		Input.action_release("forward")
		await walk(0,162.)
	else:
		if not await follow([[0,11],[side,11],[side,10],[side,9],[0,9]]): return false
	if not await follow([[0,8],[-1,8],[-2,8],[-3,8],[-3,7],[-3,6]]): return false
	print("REACHED bells")
	for n in g.world.depths.order:
		var id="bell"+str(n)
		var q=g.world.table[id].pos
		await walk(q.x,q.z+1.36)
		use(id)
		await walk(-54.,108.47)
	# Approach the central bell from the side.
	await walk(-56,107)
	await walk(-56,103.6)
	await walk(-54,103.8)
	use("west")
	await walk(-56,103.9)
	await walk(-56,108.3)
	if not await follow([[-3,6],[-2,6],[-1,6],[-1,7],[-1,8],[0,8],[1,8],[2,8],[3,8],[3,7],[3,6]]): return false
	print("REACHED mine")
	for j in 3:
		var id="gear"+str(j)
		var q=g.world.table[id].pos
		await walk(q.x,q.z+1.96)
		for step in 4:
			if g.bag.clues.has("gears") and g.bag.clues.gears[j]==0: break
			use(id)
	await walk(55.9,108.74)
	await walk(55.9,104.1)
	await walk(54.,103.76)
	use("east")
	await walk(55.9,104.1)
	await walk(55.9,108.58)
	if g.seal_count()!=2:
		print("Trial failed ",g.bag.clues)
		return false
	if not await follow([[3,6],[2,6],[1,6],[1,7],[1,8],[0,8],[0,7],[0,6],[0,5]]): return false
	print("REACHED rim")
	var k=1 if "ford" in g.args else -1
	if not await follow([[k,5],[2*k,5],[2*k,4],[2*k,3],[k,3],[0,3],[0,2],[k,2],[k,1],[k,0],[0,0],[0,-1]]): return false
	return true

func itinerary(d,src,dest):
	var fringe=[src]
	var prev={src:null}
	while not fringe.is_empty():
		var id=fringe.pop_front()
		if id==dest: break
		for side in d.cells[id].doors:
			var q=id+side
			if not q in prev and q in d.cells:
				prev[q]=id
				fringe.append(q)
	var result=[]
	var q=dest
	while q!=null:
		result.push_front([q.x,q.y])
		q=prev[q]
	return result

func expedition():
	var d=g.world.depths
	print("ENTER ",d.chapter)
	var here=d.HOME
	p.shield=5000.
	var order=["west","east"] if d.chapter!=6 else []
	if d.chapter==4 and d.ice_first()=="east": order.reverse()
	for label in order:
		var dest=d.trial_room(label)
		if not await follow(itinerary(d,here,dest)): return false
		var id="switch_"+label
		var pos=g.world.table[id].pos
		if d.chapter in [1,5]:
			for j in 100:
				if p.stamina>=9 and p.hook_cd<=0. and not p.cable.active: break
				await frame()
			p.cam.look_at(pos+Vector3.UP*1.48,Vector3.UP)
			p.hook(false)
			for j in 65: await frame()
		elif d.chapter in [3,4]:
			p.lamp.visible=true
			p.cam.look_at(pos+Vector3.UP*1.48,Vector3.UP)
			while not d.inhale(label): d.biome_time+=.1
			p.light_pulse()
		else:
			await walk(pos.x,pos.z+1.66)
			for j in 4:
				if not g.access(id): break
				use(id)
		p.cam.rotation=Vector3.ZERO
		var center=d.point(dest)
		await walk(center.x,center.z)
		if g.access(id):
			errors.append("trial locked "+id+" in "+str(d.chapter))
			print(errors.back())
			return false
		here=dest
	if not await follow(itinerary(d,here,Vector2i.ZERO)): return false
	if d.chapter==6:
		await walk(d.viewpoint.x,d.viewpoint.z,.24)
		p.cam.look_at(Vector3(0.,1.8,-6.21),Vector3.UP)
		g.check_near()
		if g.nearby!="alignment": return false
		g.interact()
		p.cam.rotation=Vector3.ZERO
		await walk(0,0)
	if not d.passage.ready: return false
	if d.chapter==1:
		await walk(0,-11.05)
		for j in 130: await frame()
		if p.position.y>.45: print("lift failed ",p.position); return false
	return await walk(0,-17.)
func spans():
	var tested=0
	for chapter in 7:
		g.practice_run(chapter,false)
		p=g.player
		p.shield=500.
		await frame()
		for span in g.world.depths.wild.spans:
			p.position=span.route.front()+Vector3.UP*.1
			p.velocity=Vector3.ZERO
			p.stamina=100.
			for j in 14: await frame()
			var start=p.position
			p.position.y-=7.
			await frame()
			if p.position.distance_to(start)>.38:
				errors.append("unsafe return "+str(start))
			p.hp=100.
			for index in [1,0]:
				p.lamp.visible=index==0
				if not await cross_span(span,span.ids[index]): break
				tested+=1
		print("CROSSED ",chapter," total ",tested," errors ",errors.size())
	print("SPANS: ",tested," directions, ",errors.size()," failures")
	g.shutdown(0 if errors.is_empty() else 1)

func check_path(game):
	g=game
	g.new_game(2,2,232 if "ford" in g.args else 7296)
	if "spans" in g.args:
		await spans()
		return
	if "short" in g.args: stamp=2
	var sequence=[0] if stamp==2 else [0,1,0,2,3,4,5,6]
	if "chapters" in g.args:
		sequence=range(1,g.World.EXPANDED+1)
		stamp=3
	if "fungus" in g.args:
		sequence=[3]
		stamp=3
	if "later" in g.args:
		sequence=range(4,g.World.EXPANDED+1)
		stamp=3
	for n in sequence.size():
		var b=sequence[n]
		if sequence.size()==8: stamp=n
		if b>g.World.EXPANDED: continue
		var w
		if stamp==2:
			g.bag.abilities.append(1)
			g.bag.boss_marks.append(1)
			g.enter(0,"haven")
		else:
			g.enter(b,"home")
		w=g.world
		p=g.player
		await frame()
		if stamp!=2:
			if b==0 and not await grotto():
				errors.append("grotto route")
				break
			if b!=0 and not await expedition():
				errors.append("expedition "+str(b))
				continue
			await walk(0,-22.)
			await walk(w.flip*3.1,-27.2)
			if b==0:
				use("crypt")
				g.state="run"
				if "grotto" in g.args: break
			else:
				await walk(w.flip*2.,-32.)
				await walk(0,-34.)
		if stamp==2:
			if "early" not in g.args:
				for k in 18: await frame()
			p.rotation.y=0.
			Input.action_press("forward")
			for j in 76:
				if j==4 or j==24: Input.action_press("jump")
				if j==6 or j==26: Input.action_release("jump")
				await frame()
				if j in [4,12,24,34,41,59]: print("Jump ",j," ",p.position," v ",p.velocity," count ",p.jump_count)
			Input.action_release("forward")
			if p.position.z> -39.:
				errors.append("double jump "+str(p.position))
				print(errors.back())
		if stamp!=0:
			await walk(0,-43.)
		print("Path ",stamp," b=",b," at ",p.position," seals=",g.seal_count()," errors=",errors.size())
		stamp+=1
	print("ROUTE: ",errors.size()," failures")
	g.shutdown(0 if errors.is_empty() else 1)
