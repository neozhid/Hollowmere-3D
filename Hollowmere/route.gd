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
	p.move(1./60)
	if g.world.index==0 and (p.hp<=0 or before.distance_to(p.position)>1.2) and trace_y>0:
		print("FALL ",before," to ",p.position," vel ",p.velocity," hp ",p.hp)
		if p.hp<=0: trace_y=-1
	p.dash=0.
	p.grapple=0.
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
		print(errors.back())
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

func follow(seq):
	for s in seq:
		if not await walk(s[0]*18.,s[1]*18.): return false
		print("WALKED ",p.position)
		if p.hp<=0: return false
	return true
func grotto():
	p.shield=1600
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

func check_path(game):
	g=game
	g.new_game(2,2,232 if "ford" in g.args else 7296)
	if "short" in g.args: stamp=2
	for b in ([0] if stamp==2 else [0,1,0,2,3,4,5,6]):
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
			if b!=0: await walk(0,-7.5)
			for s in ([-1,1] if b!=0 else []):
				var z=-7.5+s*1.65
				var dest=w.table["east" if s>0 else "west"].pos
				await walk(0,z)
				await walk(9.3*s,z)
				await walk(9.3*s,dest.z)
				use("east" if s>0 else "west")
				await walk(9.3*s,z)
				await walk(0,z)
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
