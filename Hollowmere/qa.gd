extends RefCounted
var fails=0
var tests=0
var g
const U=Vector3.UP

func check(ok,what):
	tests+=1
	if not ok:
		fails+=1
		print("FAIL #",tests," ",what)

func frame():
	await g.get_tree().physics_frame

func run(game):
	g=game
	if "world" in g.args:
		await examine_world()
		print("QA TOTAL ",tests," FAILED ",fails)
		g.shutdown(0 if fails==0 else 1)
		return
	if "finale" in g.args:
		for id in [4,5,6]:
			g.practice_run(id,true)
			await frame()
			g.player.position=Vector3(0,.23,-44.)
			g.player.shield=500.
			g.simulate(.016)
			var m=g.boss
			await last_battle(m)
			check(m.dead and g.access("next"),"end of fight "+str(id))
			g.win_timer=0.
			print("FINALE ",id," ",m.hp)
		print("QA TOTAL ",tests," FAILED ",fails)
		g.shutdown(0 if fails==0 else 1)
		return
	g.new_game(3,1,7296)
	var pl=g.player
	for i in 8:
		await frame()
		g.simulate(1./60)
	check(pl.is_on_floor(),"player falls to ground")
	pl.shield=0.
	pl.hurt(32.)
	pl.hurt(32.)
	check(pl.hp==68,"damage + iframes")
	check(pl.drink(0) and pl.hp==100,"using flask")
	g.use_object("ford")
	g.bag.equip(6)
	check(6 in g.bag.equipped,"chest and armour")
	g.bag.split(0)
	g.bag.merge_all()
	check(g.bag.count(0)==4,"stack split/merge")
	trials()
	g.use_object("east")
	g.use_object("west")
	await frame()
	check(not is_instance_valid(g.world.gate),"door removed")
	check(not g.access("hoard"),"no vault loot through wall")
	g.use_object("crack")
	check(g.gui.current=="runes" and not g.gui.puzzle.won,"vault locked")
	var puz=g.gui.puzzle
	play_vault(puz)
	check(puz.won and not g.access("crack"),"conduit solved")
	g.use_object("hoard")
	g.bag.equip(14)
	g.save()
	check(g.bag.power()>1.,"vault equipment")
	pl.shield=0.
	pl.hurt(600.)
	check(g.state=="dead","death")
	g.enter(0,"home")
	await frame()
	check(g.bag.count(14)==1 and g.player.hp==100,"respawn retains weapon")
	g.save()
	var f=FileAccess.open(g.bag.filename(1),FileAccess.WRITE)
	f.store_string("qa: invalid")
	f.close()
	check(g.bag.restore(1),"recover backup")
	g.save()
	transfer()
	key_profiles()
	test_seeds()
	test_vaults()
	await controls_and_terrain()
	await menus()
	await campaign()
	await trials_and_creatures()
	await examine_world()
	for order in [[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		g.practice_run(3,true)
		await frame()
		g.player.position=Vector3(0,.14,-45)
		g.player.shield=500.
		g.simulate(.016)
		var m=g.boss
		await colony(m,order)
		check(m.dead and g.access("next"),"practice victory "+str(order))
		g.win_timer=0.
	print("QA TOTAL ",tests," FAILED ",fails)
	g.shutdown(0 if fails==0 else 1)

func test_seeds():
	var a=g.World.new()
	for b in 7:
		a.index=b
		var kinds={}
		var layouts={}
		for j in 16:
			a.rng.seed=9021+j*1147+b*7087
			a.flip=1 if a.rng.randf()>.5 else -1
			var d=preload("res://descent.gd").new() if b==0 else preload("res://expedition.gd").new()
			d.configure(a)
			check(d.validate() and d.wild.spans.size()>0,"seed topology %d/%d"%[b,j])
			for cut in d.CUTS:
				var found=false
				for id in d.cells:
					if id.y!=cut or d.N not in d.cells[id].doors: continue
					found=true
					if id in d.wild.rooms:
						check(id+d.N not in d.wild.rooms[id].ids,"stage boundary inside span")
				check(found,"missing stage boundary %d/%d"%[b,cut])
			for span in d.wild.spans: kinds[span.kind]=true
			layouts[hash(d.wild.rooms.keys())]=true
			var other=d.get_script().new()
			other.configure(a)
			check(other.cells==d.cells and other.wild.spans==d.wild.spans,"repeatable seed %d/%d"%[b,j])
		if b!=0: check(kinds.size()==5 and layouts.size()>4,"varied terrain %d"%b)
	a.free()

func key_profiles():
	var controls=preload("res://controls.gd").new()
	var key="user://qa_input_%d"%OS.get_process_id()
	controls.path=key+"_08.cfg"
	controls.legacy_path=key+"_07.cfg"
	var old=ConfigFile.new()
	old.set_value("keys","lamp",KEY_F)
	old.set_value("keys","special",KEY_R)
	old.set_value("keys","pack",KEY_B)
	old.set_value("keys","grapple",KEY_G)
	old.save(controls.legacy_path)
	controls.setup()
	check(controls.binds.lamp==KEY_R and controls.binds.pack==KEY_B,"upgrade untouched lamp")
	old.set_value("keys","lamp",KEY_H)
	old.set_value("keys","map",KEY_R)
	old.set_value("keys","special",KEY_M)
	old.save(controls.legacy_path)
	controls.setup()
	check(controls.binds.lamp==KEY_H and controls.binds.map==KEY_R,"custom lamp and R")
	check("grapple" not in controls.binds and controls.binds.slow==KEY_T and controls.binds.guard==-2,"single hook and slow time")
	controls.rebind("map",KEY_G)
	controls.rebind("lamp",KEY_F)
	controls.persist()
	controls.setup()
	check(controls.binds.map==KEY_G and controls.binds.lamp==KEY_F and controls.binds.pack==KEY_B,"keep new rebind")
	old.load(controls.legacy_path)
	check(old.get_value("keys","lamp")==KEY_H,"0.7 config intact")
	DirAccess.remove_absolute(controls.path)
	DirAccess.remove_absolute(controls.legacy_path)
	g.controls.apply_keys()

func transfer():
	var old=g.Bag.new()
	old.slot_prefix="qa_earlier"
	old.start(0,2,99412)
	old.camp=[3,"haven"]
	old.boss_marks=[1,0,2,3]
	check(old.save(),"save earlier campaign")
	var later=g.Bag.new()
	later.slot_prefix="qa_import_"+str(Time.get_ticks_usec())
	later.previous_prefix=old.slot_prefix
	check(later.restore(2) and later.seed_value==99412 and later.boss_marks==old.boss_marks,"import earlier slot")
	later.camp=[4,"home"]
	later.give(0,50)
	later.give(5,50)
	check(later.count(0)==6 and later.count(5)==8,"limited flask and resin capacity")
	check(later.save() and later.read_slot(2).camp[0]==4,"new slot has priority")
	check(old.read_slot(2).camp[0]==3 and old.read_slot(2).stacks[0][1]==4,"earlier slot preserved")
	DirAccess.remove_absolute(later.filename(2))

func take_portal(id,destination):
	var portal=g.world.table[id]
	g.player.position=portal.pos+Vector3.BACK*2.82+U*.12
	g.player.cam.look_at(portal.pos+U*1.82,U)
	g.check_near()
	check(g.nearby==id,"portal in reach "+g.key_for(id))
	g.interact()
	if destination==7:
		check(g.endgame and g.gui.current=="ending","final portal reaches ending")
		return
	check(g.state=="travel" and g.pending_scene==destination,"destination "+str(destination))
	for k in 40:
		if g.state!="travel": break
		await frame()
	check(g.state=="run" and g.world.index==destination and g.bag.camp[0]==destination,"transfer "+str(destination))

func campaign():
	g.new_game(0,2,526)
	for b in [0,1,0,2,3,4,5,6]:
		if b>g.World.EXPANDED: continue
		await frame()
		if b!=g.world.index:
			check(false,"campaign interrupted before "+str(b))
			return
		check(g.world.topology_ok,"connected "+str(b))
		var d=g.world.depths
		for stage in 2:
			var lock=d.locks.stages[stage]
			if b==0 and 1 in g.bag.abilities:
				check(lock.open and g.bag.camp==[0,"haven"],"back at the grotto hearth "+lock.key)
				for panel in lock.panels:
					check(panel.hull.collision_layer==0 and not panel.mesh.visible,"return passage remains open "+lock.key)
				continue
			check(not lock.panels.is_empty() and not lock.open,"closed tier on entry "+lock.key)
			for id in d.cells:
				if id.y!=d.CUTS[stage] or d.N not in d.cells[id].doors: continue
				check(id in d.locks.doors and d.locks.doors[id] in lock.panels,"every parallel doorway locked "+str(id))
			for panel in lock.panels:
				for x in [-1.12,0.,1.12]:
					var p=panel.p+Vector3(x,1.51,0.)
					var hit=g.ray(p+Vector3.BACK,p+Vector3.FORWARD)
					check(hit.get("collider")==panel.hull,"closed door collision "+lock.key)
		if b==0:
			if 1 not in g.bag.abilities:
				for lock in d.locks.stages:
					for key in lock.order:
						d.locks.activate(g,lock,key,lock.panels[0].p)
						if lock.open: break
					check(lock.open,"grotto tier "+lock.key)
				trials()
		else:
			for id in d.cells:
				var foot=d.point(id)
				var floor_hit=g.ray(foot+U*1.4,foot-U*1.1)
				check(not floor_hit.is_empty(),"room floor "+str(id))
				check(not g.ray(foot+U*1.6,foot+U*29.).is_empty(),"room ceiling "+str(id))
			if b==4:
				d.pressure=1.
				g.player.cold=1.
				g.player.position=d.hearths[0]
				d.update(g,1.5)
				check(d.pressure==0. and g.player.cold==0.,"hearth warms player")
				d.use_switch(g,"switch_west","use")
				check(g.access("switch_west"),"ice requires a flash")
			if b==5:
				var river=d.warm_spots[Vector2i(-3,8)]
				check(river.heat.visible and not river.glow.visible,"hot sluice at entry")
			if b==6:
				d.use_switch(g,"switch_east","hit")
				check(g.access("switch_east"),"dagger cannot close distortion")
				for id in d.crossings: check(d.in_void(d.point(id)-U*3.),"fall under suspended span")
			check(d.wild.valid(d) and d.wild.spans.size()>0,"playable seeded spans "+str(b))
			for span in d.wild.spans:
				for k in span.route.size():
					var pos=span.route[k]
					check(not g.ray(pos+U*.78,pos-U*.3).is_empty(),"landing "+str(pos))
					check(g.clear(pos+U*.35,pos+U*3.07),"clear landing "+str(pos))
					if k>0:
						var prev=span.route[k-1]
						check(g.clear(prev+U*1.56,pos+U*3.07) and g.clear(pos+U*1.56,prev+U*3.07),"visible rings "+str(pos))
			# Aim at the front face. A collision inside the old slab hid the prompt.
			var wall=g.world.table.crack
			g.player.position=wall.pos+wall.mesh.basis.z*1.63
			g.player.rotation.y=wall.mesh.rotation.y
			g.check_near()
			check(g.nearby=="crack","vault reachable "+str(b))
			g.player.position=g.world.table.hoard.pos
			check(not g.access("hoard"),"chest locked from behind")
			g.use_object("crack")
			var puzzle=g.gui.puzzle
			play_vault(puzzle)
			check(g.access("hoard") and g.gui.current=="","vault solves "+str(b))
			g.use_object("hoard")
			check(not g.access("hoard"),"vault reward cannot repeat")
			if b==6:
				g.player.position=d.viewpoint+Vector3.RIGHT*2.
				d.align(g)
				check(not d.passage.ready,"wrong viewpoint")
				g.player.position=d.viewpoint+U*.04
				g.player.cam.look_at(d.point(Vector2i.ZERO)+U*1.81-Vector3.BACK*6.2,U)
				d.align(g)
			else:
				var order=["west","east"]
				if b==4 and d.ice_first()=="east": order.reverse()
				if b==2:
					d.use_switch(g,"switch_east","use")
					check(g.access("switch_east"),"no beam before source")
				for label in order:
					var id="switch_"+label
					g.player.lamp.visible=true
					if b==3:
						d.biome_time=1.94 if label=="west" else .66
						d.use_switch(g,id,"flash")
						check(g.access(id),"closed pores reject flash")
						d.biome_time+=1.31
					for j in 4:
						if g.access(id): d.use_switch(g,id,"flash" if b in [3,4] else "hook" if b in [1,5] else "use")
					check(not g.access(id),"switch "+id)
					if label==order[0]:
						check(not d.passage.ready and is_instance_valid(g.world.gate),"incomplete crossing stays locked")
						check(g.bag.restore(2),"reload trial")
						d.sync(g.bag)
						check(d.solved(g.bag,label) and not d.passage.ready,"trial persisted")
			check(d.passage.ready,"physical crossing active "+str(b))
			g.player.cam.rotation=Vector3.ZERO
			if b==5:
				for rec in d.warm_spots.values():
					check(not rec.heat.visible and rec.glow.visible,"valve cools its circuit")
			if b==6:
				for id in d.pads: check(d.warm_spots[id].glow.visible,"shortcuts unlocked")
		g.use_object("west")
		g.use_object("east")
		await frame()
		check(g.seal_count()==2 and not is_instance_valid(g.world.gate),"both seals "+str(b))
		if b==0 and 1 not in g.bag.abilities:
			await take_portal("crypt",1)
			continue
		var pl=g.player
		pl.lamp.visible=false
		pl.position=Vector3(0,.23,-44.)
		pl.shield=500.
		g.hit_delay=0.
		g.simulate(1./60.)
		check(is_instance_valid(g.boss),"boss spawn "+str(b))
		if not is_instance_valid(g.boss): continue
		var m=g.boss
		if b<3:
			for stage in m.phase_cap: ritual(m)
		elif b==3: await colony(m,[0,1,2])
		else: await last_battle(m)
		check(b in g.bag.boss_marks and m.dead and g.access("next"),"victory "+str(b))
		print("BOSS ",b," phase ",m.phase," hp ",m.hp)
		g.win_timer=0.
		await frame()
		check(g.save(),"save after victory")
		var saved=g.bag.read_slot(2)
		check(b in saved.boss_marks,"saved guardian")
		await take_portal("next",0 if b==1 else 2 if b==0 else b+1)
	for i in range(1,g.World.EXPANDED+1):
		g.practice_run(i,true)
		await frame()
		check(g.practice and g.seal_count()==2 and not is_instance_valid(g.world.gate),"practice "+str(i))
		g.open_page("map")
		await frame()
		g.open_page("")
		g.save()
		check(g.World.EXPANDED in g.bag.read_slot(2).boss_marks,"practice leaves campaign intact")

func trials_and_creatures():
	g.practice_run(0,false)
	await frame()
	var locks=g.world.depths.locks
	var lock=locks.stages[0]
	var panel=lock.panels[0]
	g.player.position=panel.p+Vector3.BACK*3.7
	var eye=g.player.cam.global_position
	var aim=eye.direction_to(panel.targets[lock.order[0]].p)
	check(locks.hit(g,eye,aim,6.4,"flash") and lock.value==0,"wrong tool leaves chime closed")
	check(locks.hit(g,eye,aim,6.4,"hook") and lock.value==1,"first chime")
	lock.value=0
	locks.load_progress(g.bag,"home")
	check(lock.value==1 and not lock.open,"restore partial chime")
	locks.activate(g,lock,lock.order[2],panel.p)
	check(lock.value==0 and not lock.open,"wrong chime resets sequence")
	for i in lock.order: locks.activate(g,lock,i,panel.p)
	locks.load_progress(g.bag,"home")
	for frame1 in lock.panels:
		check(lock.open and frame1.hull.collision_layer==0 and not frame1.mesh.visible,"restored open chime")
	check(not locks.stages[1].open,"other tier stays closed")
	g.player.position=g.world.spawn_point
	for i in g.DB.creatures.size():
		var mob=g.spawn(i,g.player.position+Vector3.FORWARD*2.8,"probe/"+str(i))
		mob.tick(.016)
		check(mob.body.variant==i and mob.body.visible and mob.body.get_child_count()>0,"model "+str(i))
		mob.rotation.y=0.
		mob.damage(6.)
		var after=mob.hp
		mob.damage(6.)
		if mob.species in ["knight","giant"]:
			check(after-mob.hp<2. and (mob.wind>0. if mob.species=="knight" else mob.block>0.),"defence "+str(i))
		elif i==2: check(mob.breakaway>0.,"hound evades combo")
		if i==6: check(not mob.hanging,"hit dislodges hanging spider")
		mob.dead=true
		g.mobs.erase(mob)
		mob.queue_free()
	await frame()

func menus():
	g.main_menu()
	await frame()
	var gui=g.gui
	gui.activate("new")
	gui.activate("slot/3")
	if gui.current=="confirm": gui.activate("replace")
	check(gui.current=="choose","kit overview")
	gui.activate("start")
	await frame()
	check(g.player.kind==0 and g.bag.slot==3,"menu to new game")
	g.open_page("inventory")
	gui.activate("sort")
	gui.activate("split")
	check(g.bag.count(0)==4,"sort and split")
	gui.back()
	g.open_page("pause")
	gui.activate("settings")
	gui.activate("quality/0")
	gui.activate("check/shadow")
	gui.activate("lang")
	check(g.opts.lang==1 and g.opts.shadow,"options")
	gui.activate("bindings")
	gui.activate("key/use")
	var e=InputEventKey.new()
	e.physical_keycode=KEY_P
	e.pressed=true
	gui.listen(e)
	check(g.controls.binds.use==KEY_P,"rebind")
	gui.activate("defaults")
	gui.back()
	gui.back()
	check(gui.current=="pause","back stack")
	gui.back()
	g.use_object("home")
	gui.activate("travel")
	gui.activate("go/0/home")
	check(g.state=="travel","fast travel")
	g.enter(0,"home")
	g.player.shield=0
	g.player.hurt(999.)
	g.test_running=false
	g._process(2.5)
	g.test_running=true
	check(g.state=="run" and g.player.hp>0,"death respawn")
	g.main_menu()
	g.load_run(3)
	check(g.bag.weapon==0 and g.bag.slot==3,"continue game")

func trials():
	if g.world.index!=0 or g.seal_count()==2: return
	g.player.lamp.visible=false
	g.use_object("west")
	g.use_object("bell"+str(g.world.depths.order[0]))
	check(g.seal_count()==0 and not g.bag.clues.has("song"),"lantern and trial lock")
	g.player.lamp.visible=true
	for n in g.world.depths.order: g.use_object("bell"+str(n))
	for j in 3:
		for k in 4:
			if g.bag.clues.has("gears") and g.bag.clues.gears[j]==0: break
			g.use_object("gear"+str(j))
	check(g.locked_trial("west")=="" and g.locked_trial("east")=="","both trial solutions")

func controls_and_terrain():
	g.new_game(0,1,7296)
	await frame()
	var pl=g.player
	for i in 20:
		await frame()
		pl.tick(1./60.)
	check(pl.is_on_floor(),"grounded")
	g.bag.abilities=[0,1,2,3,4,5]
	Input.action_press("jump")
	await frame()
	pl.tick(1./60.)
	Input.action_release("jump")
	for i in 12:
		await frame()
		pl.tick(1./60.)
	Input.action_press("jump")
	await frame()
	pl.tick(1./60.)
	Input.action_release("jump")
	check(pl.jump_count==2 and pl.velocity.y>4 and pl.velocity.y<6.,"limited additional jump")
	for k in 2:
		pl.dodge_cd=0.
		pl.dash=0.
		Input.action_press("dodge")
		await frame()
		pl.tick(1./60.)
		Input.action_release("dodge")
		check((pl.dash>0)==(k==0),"one air dash per landing")
		await frame()
		pl.tick(1./60.)
	for j in 78:
		await frame()
		pl.tick(1./60.)
	check(not pl.air_dodge and pl.is_on_floor(),"ground resets jump")
	pl.position=g.world.spawn_point
	pl.rotation=Vector3.ZERO
	pl.cam.rotation=Vector3.ZERO
	await frame()
	pl.hook_cd=0.
	pl.stamina=100.
	check(g.controls.defaults.lamp==KEY_R and not g.controls.binds.has("special"),"R replaces group pull")
	var victim=g.spawn(2,pl.position+Vector3(0,0,-3.5),"tether")
	await frame()
	pl.cam.look_at(victim.center(),U)
	pl.hook()
	check(pl.hook_hint==-1,"inward arrows")
	check(pl.cable.active and victim.hp==victim.top,"no instant hook damage")
	for j in 8: pl.cable.tick(1./60.)
	check(victim.hp==victim.top-7 and victim.drag>0,"hook contact and pull")
	for j in 40: pl.cable.tick(1./60.)
	check(not pl.cable.active and pl.travel_cd==0. and pl.hook_cd<1.3,"separate cooldowns")
	check(pl.blade_hit(victim)>1.5 and pl.blade_hit(victim)>2. and pl.blade_hit(victim)==1.,"two cut combo")
	pl.hook_cd=0.
	pl.stamina=100.
	pl.cam.rotation=Vector3.ZERO
	pl.hook()
	var far=0.
	for j in 72:
		pl.cable.tick(1./60.)
		far=maxf(far,pl.cable.head.position.distance_to(pl.cam.global_position))
	check(far<=12.01 and not pl.cable.active,"hook range")
	pl.shield=0.
	pl.grapple=.22
	g.patch(pl.position,2.,1.1,"fire")
	g.advance_fields(.78)
	check(pl.hp==100,"airborne grapple protected from ground")
	pl.grapple=0.
	pl.hook_cd=0.
	pl.air_hook=false
	victim.dead=true
	var heavy=g.spawn(8,pl.position-Vector3.BACK*5.63,"heavy")
	await frame()
	var start=pl.position
	pl.cam.look_at(heavy.center(),U)
	pl.hook()
	check(pl.hook_hint==1,"outward arrows")
	for j in 58:
		await frame()
		pl.tick(1./60.)
	check(pl.position.distance_to(start)>2.8 and pl.position.distance_to(heavy.position)<2.25 and heavy.drag<=0.,"heavy pulls player into melee")
	check(not pl.cable.active and pl.grapple==0.,"hook releases after contact")
	pl.position=start
	pl.velocity=Vector3.ZERO
	pl.stamina=100.
	pl.hook_cd=0.
	var obstacle=g.world.solid(start-Vector3.BACK*2.9+U*1.2,Vector3(3.,3.,.55))
	await frame()
	pl.cam.look_at(heavy.center(),U)
	var before=heavy.hp
	pl.hook()
	check(pl.hook_hint==0,"wall occludes heavy target")
	for j in 48:
		await frame()
		pl.tick(1./60.)
	check(heavy.hp==before and pl.position.distance_to(start)<.5 and not pl.cable.active,"wall blocks pull")
	obstacle.queue_free()

func play_vault(p):
	var solution=solve_vault(p)
	g.gui.activate("retry")
	for i in solution:
		g.gui.activate("tile/"+str(i))
		if p.won: break

func test_vaults():
	var p=preload("res://runes.gd").new()
	for b in 7:
		var layouts={}
		for key in 32:
			p.reset(key+781,b)
			var signature=hash([p.cells,p.links,p.goals,p.start,p.target])
			layouts[signature]=true
			check(not p.won,"unsolved vault on entry")
			var moves=solve_vault(p)
			p.reset(key+781,b)
			check(hash([p.cells,p.links,p.goals,p.start,p.target])==signature,"repeatable vault")
			for i in moves: p.spin(i)
			check(p.won,"solvable vault %d seed %d"%[b,key])
		check(layouts.size()>4,"variety in vault "+str(b))

func walk_links(p,v,used):
	if used.size()==p.links.size(): return []
	for j in p.links.size():
		if j in used or v not in p.links[j]: continue
		var to=p.links[j][1-p.links[j].find(v)]
		var tail=walk_links(p,to,used+[j])
		if tail!=null: return [to]+tail
	return null

func walk_roots(p,visited):
	if p.won: return []
	var i=p.start
	if not visited.is_empty():
		var prev=visited.back()
		var entry=p.incoming if visited.size()==1 else p.STEP.find(p.coord(visited[-2])-p.coord(prev))
		var pair=p.ends(prev)
		var pos=p.coord(prev)+p.STEP[pair[1-pair.find(entry)]]
		if not p.inside(pos): return null
		i=pos.y*3+pos.x
	if i in visited: return null
	var clicks=[]
	var entry=p.incoming if visited.is_empty() else p.STEP.find(p.coord(visited.back())-p.coord(i))
	for k in 4:
		if entry in p.ends(i):
			var tail=walk_roots(p,visited+[i])
			if tail!=null: return clicks+tail
		p.spin(i)
		clicks.append(i)
		if p.won: return clicks
	return null

func solve_vault(p):
	var moves=[]
	match p.kind:
		0:
			var result=walk_roots(p,[])
			if result!=null: return result
		1:
			for n in range(1,5): moves.append_array([p.cells.find(n),p.cells.rfind(n)])
		2,3,5:
			var choices=[]
			for i in p.cells.size():
				if p.kind!=2 or p.cells[i]: choices.append(i)
			var last=0
			for i in range(1,1<<choices.size()):
				var mask=i^(i>>1)
				var bit=mask^last
				var index=0
				while (bit>>index)>1: index+=1
				p.spin(choices[index])
				last=mask
				if p.won:
					for j in choices.size():
						if mask&(1<<j): moves.append(choices[j])
					return moves
		4:
			var queue=[p.start]
			var route={p.start:[]}
			while not queue.is_empty():
				var a=queue.pop_front()
				for d in p.STEP:
					var v=p.slide(a,d)
					if route.has(v): continue
					route[v]=route[a]+[v]
					if v==p.target: return route[v]
					queue.append(v)
		6:
			var result=walk_links(p,p.start,[])
			if result!=null: return result
	return moves

func hit_hook(point):
	var pl=g.player
	if pl.cable.active: pl.cable.reel()
	pl.cam.look_at(point,U)
	pl.stamina=100.
	pl.hook_cd=0.
	pl.travel_cd=0.
	pl.air_hook=false
	pl.grapple=0.
	pl.dash=0.
	pl.hook()
	for j in 65:
		if not pl.cable.active or pl.grapple>0: break
		pl.cable.tick(1./60.)

func slash_at(point):
	var pl=g.player
	pl.cam.look_at(point,U)
	pl.stamina=100.
	pl.recovery=0.
	pl.attack()

func ritual(m):
	var pl=g.player
	var a=m.arena
	var before=m.phase
	match m.region:
		0:
			if before==2: pl.position=m.devices[0].p
			for k in 95: m.tick(1./60.)
			check(a.cast=="roots","roots have windup")
			pl.position+=Vector3(0,0,-3)
			for k in 84: m.tick(1./60.)
			check(not m.immune and (before==1 or m.stun>0.),"roots can be baited")
		1:
			if before==1:
				pl.position=m.CENTER+Vector3(0,.16,7.3)
				for k in 95: m.tick(1./60.)
				check(a.cast=="drop","silk tension")
				var strand=m.devices[a.active]
				m.trigger(strand,"blade")
				check(m.immune,"dagger cannot pull silk")
				hit_hook(strand.p)
				check(not m.immune and m.stun>0.,"sever active strand")
			else:
				pl.position=m.position+Vector3(0,.12,3)
				m.illuminate()
				check(not m.immune and m.stun>0. and m.devices.is_empty(),"dazzle on ground")
		2:
			check(m.devices.size()==before and not a.aligned,"prism count")
			if before==2:
				for k in 224: m.tick(1./60.)
				check(m.immune and g.effects.any(func(f): return f[2]=="beam"),"misaligned ray fires outward")
			for prism in m.devices:
				pl.position=prism.p+Vector3(0,-1.39,3.5)
				for k in 4:
					if prism.turns>0: hit_hook(prism.p)
			check(m.immune and a.aligned,"aim prism chain before impact")
			for j in 260:
				if not m.immune: break
				m.tick(1./60.)
			check(not m.immune and not m.shield_mesh.visible,"reflected light shield")
	for k in 24:
		if m.dead or m.phase!=before: break
		pl.position=m.position+Vector3(0,0,2.17)
		slash_at(m.center())
	check(m.dead or m.phase>before,"phase advancement "+str(m.region))

func colony(m,order):
	var a=m.arena
	var pl=g.player
	pl.lamp.visible=false
	print("HEARTS ",order)
	for id in order:
		var h=a.hearts[id]
		pl.position=m.CENTER+U*.14
		for j in 270: m.tick(1./60.)
		m.trigger(h,"hook")
		check(h.transfer==0. and not h.broken,"missed inhale")
		m.trigger(h,"blade")
		check(h.growth==0.,"sever spore")
		for j in 200: m.tick(1./60.)
		check(a.inhaling() and h.growth>=1.,"regrowth")
		check(g.mobs.filter(func(f): return f.summoned and not f.dead).size()<=4,"brood limit")
		pl.position=h.stem-h.axis*2.6
		pl.position.y=.2
		hit_hook(h.p)
		for j in 40: m.tick(1./60.)
		check(h.broken and not h.open,"backflow")
		var hp=m.hp
		m.trigger(h,"blade",50.)
		check(m.hp==hp,"sealed petals")
		if id>0:
			pl.position=m.CENTER+U*.08
			pl.velocity=Vector3.ZERO
			hit_hook(h.ring)
			check(pl.grapple>0.,"cast from center "+str(id))
			for k in 78:
				pl.move(1./60.)
				if pl.cable.active: pl.cable.tick(1./60.)
				if k%12==0: await frame()
			check(pl.position.distance_to(h.ledge)<1.9,"land on shelf "+str(id)+" "+str(pl.position))
		else: pl.position=h.core-h.axis*1.99-U*1.19
		for j in 140: m.tick(1./60.)
		check(h.open,"open petals")
		for j in 16:
			if not h.alive: break
			slash_at(h.core)
		check(not h.alive,"cut heart "+str(id))
		if h.alive: return
	check(m.dead and a.living==0,"all hearts cut")

func wait_for(m,mode,n=900):
	for k in n:
		if m.arena.mode==mode: return true
		m.tick(1./60.)
	check(false,"timeout "+mode+" at "+m.arena.mode)
	return false

func fly_to(ring,landing):
	var pl=g.player
	pl.velocity=Vector3.ZERO
	hit_hook(ring)
	check(pl.grapple>0.,"hook latches "+str(ring)+" at "+str(pl.position))
	for k in 90:
		pl.move(1./60.)
		if pl.cable.active: pl.cable.tick(1./60.)
		if k%15==0: await frame()
	check(pl.is_on_floor() and pl.position.distance_to(landing)<.43,"safe landing "+str(pl.position)+" expected "+str(landing))

func reveal(m):
	var pl=g.player
	pl.lamp.visible=true
	pl.mp=100.
	slash_at(m.arena.edge)
	check(m.arena.mode=="mark" and not m.immune,"lantern pins the outline "+str(m.arena.current))
	pl.lamp.visible=false

func last_battle(m):
	var pl=g.player
	var a=m.arena
	pl.lamp.visible=false
	var center=m.CENTER
	if m.region==4:
		pl.position=a.stoves[0].p+Vector3(0,-1.1,1.)
		a.frost=.91
		g.check_near()
		g.interact()
		for k in 90: m.tick(1./60.)
		check(a.stoves[0].time>0. and a.frost<.3,"fire warms player")
		check(a.mode=="wind","king delays sword")
		var q=a.target
		pl.position=center
		for k in 90: m.tick(1./60.)
		check(a.target==q and a.footprint>0,"lunge stays locked and leaves tracks")
		for phase in [1,2]:
			if phase==2:
				check(a.copies.size()==2 and a.snow[0].visible,"two snow doubles")
				if a.copies.is_empty(): return
				var hp=m.hp
				var c=a.copies[0]
				pl.position=c.m.position+Vector3.BACK*1.9
				slash_at(c.p)
				check(c.delay>0 and m.hp==hp,"decoy dissolves")
			for k in 24:
				if m.dead or m.phase!=phase: break
				pl.position=m.position+Vector3.BACK*1.88
				slash_at(m.center())
		return
	m.damage(m.top)
	check(m.hp==m.top,"direct damage cannot bypass "+str(m.region))
	check(g.ray(center+Vector3(5.9,1,5.8),center+Vector3(5.9,-3,5.8)).is_empty(),"gap is open")
	if m.region==5:
		check(not g.clear(center+Vector3(3.24,1.,.4),center+Vector3(3.24,1.,4.7)),"solid basalt")
		if not wait_for(m,"bank"): return
		check(not m.trigger(m.devices[0],"hook"),"wing needs ledge")
		pl.position=center+Vector3(0,.075,6.3)
		await fly_to(a.shelves[1].hook.global_position,a.shelves[1].p)
		hit_hook(m.devices[1].p)
		check(m.phase==2 and m.body.torn==2,"catch moving wing")
		if m.phase!=2: return
		pl.position=center+Vector3(0,.08,4.)
		for step in ["rake","bite","tail","draw","blast","open"]:
			if not wait_for(m,step): return
		check(not a.covers[2].visible and a.covers[0].visible,"tail breaks one bank")
		pl.position=m.devices[0].p+m.basis.z*1.52
		pl.position.y=.03
		for k in 15:
			if m.dead: break
			slash_at(m.devices[0].p)
		return
	pl.position=center
	m.tick(.016)
	reveal(m)
	for k in 650: m.tick(1./60.)
	check(m.immune and m.devices.is_empty(),"trace fades and can be pinned again")
	reveal(m)
	for k in 3:
		if m.devices.is_empty(): return
		slash_at(m.devices[0].p)
	if not wait_for(m,"roam"): return
	await frame()
	check(a.rocks[2].position.y>3. and m.phase==2,"ruins move on separate planes")
	for i in [1,2]:
		var point=a.hooks[i-1][0].global_position
		await fly_to(point,point-U*2.82)
		m.tick(.016)
		reveal(m)
		if m.devices.is_empty(): return
		slash_at(m.devices[0].p)
		check(a.cut[i],"cut rune "+str(i))
		var home=a.hooks[2][0].global_position
		await fly_to(home,home-U*2.91)
	if not wait_for(m,"lure"): return
	check(a.extinguished==4 and a.ray.visible,"last ray")
	pl.position=center
	if not wait_for(m,"own"): return
	pl.position=center+Vector3.BACK*3.
	m.tick(.016)
	check(m.immune and m.devices.is_empty(),"leave the ray to reset possession")
	pl.position=center
	if not wait_for(m,"own"): return
	slash_at(m.devices[0].p)
	check(m.dead,"cut possessed shadow")

func examine_world():
	var count=0
	for id in 7:
		g.practice_run(id,false)
		await frame()
		var pl=g.player
		var w=g.world
		var d=w.depths
		if id==3:
			# A ranged sundew must put distance between itself and a nearby player.
			pl.position=Vector3(0,.06,-50.)
			var mob=g.spawn(12,pl.position+Vector3.FORWARD*2.61,"flight")
			mob.active=true
			mob.alert=6.
			mob.asleep=false
			var dist=pl.position.distance_to(mob.position)
			for k in 54:
				if k%10==0: await frame()
				mob.tick(1./60.)
			check(pl.position.distance_to(mob.position)>dist+1.8,"sundew escapes instead of pivoting")
		if id==0:
			for z in [198.,173.,151.]:
				var x=d.stream_x(z)
				check(d.wading(Vector3(x,d.elevation(x,z),z)),"river bed "+str(z))
		g.use_object("crack",true)
		await frame()
		for name1 in w.table:
			var record=w.table[name1]
			if record.kind!="chest": continue
			g.bag.take(5,g.bag.count(5))
			var p=record.pos
			var reached=false
			for j in 12:
				var start=p+Vector3.BACK.rotated(U,j*TAU/12.)*1.25
				var hit=g.ray(start+U*.68,start-U*.55)
				if hit.is_empty() or absf(hit.normal.y)<.64: continue
				if not g.clear(hit.position+U*.16,hit.position+U*1.8): continue
				pl.position=hit.position+U*.046
				pl.cam.look_at(p+U*.83,U)
				g.check_near()
				if g.nearby!=name1: continue
				g.interact()
				reached=not g.access(name1) and g.key_for(name1) in g.bag.opened
				if reached: break
			check(reached,"chest "+str(id)+"/"+name1+" at "+str(p))
			count+=1
		if id>=5:
			pl.hp=100.
			pl.position=Vector3(5.9,-3.66,-48.2)
			pl.velocity=Vector3.DOWN
			pl.move(1./60.)
			check(pl.hp==82. and pl.position.z< -49. and pl.position.y>0.,"arena recovery "+str(id))
	print("CHESTS tested ",count)
