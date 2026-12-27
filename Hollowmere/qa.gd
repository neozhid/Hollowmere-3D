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
	g.use_object("crack")
	check(g.gui.current=="runes" and not g.gui.puzzle.won,"vault locked")
	var puz=g.gui.puzzle
	for j in 9:
		for r in 4:
			if puz.won or puz.turns[j]==puz.ANSWER[j]: break
			g.gui.activate("tile/"+str(j))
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
	for k in 6:
		g.new_game(k,2,91)
		await frame()
		pl=g.player
		var m=g.spawn(2,pl.position+Vector3(0,0,-2.05),"target")
		await frame()
		pl.cam.look_at(m.center(),U)
		pl.attack(.9)
		for j in 21:
			pl.afters(1./60.)
			g.advance_shots(1./60.)
		check(m.hp<m.top,"weapon %d damage"%k)
		if k==3:
			pl.shield=0.
			pl.parry=.2
			pl.guarding=true
			pl.hurt(20,m)
			check(m.stun>1 and pl.hp==100,"parry")
		print("KIT ",k," target HP ",m.hp)
	g.new_game(1,3,526)
	for b in [1,0,2,3,4,5,6]:
		g.enter(b,"home")
		check(g.world.topology_ok,"layout "+str(b))
		await frame()
		trials()
		g.use_object("east")
		g.use_object("west")
		await frame()
		for i in range(15,-36,-1):
			var p=Vector3(g.world.offset(i),.94,i)
			if b==0 and i>=-9: p.y=g.world.floor_y(0,i)+.72
			if i<-34 and b==0: continue
			var down=g.ray(p+U*.5,p-U*1.5)
			check(not down.is_empty(),"ground %s/%s"%[b,i])
		for m in g.mobs: m.active=true; m.alert=4.
		g.player.position=Vector3(0,.25,-9)
		for j in 60: g.simulate(1./60)
		g.player.position=Vector3(0,.2,-44.)
		g.player.shield=500.
		g.hit_delay=0.
		g.simulate(1./60)
		check(is_instance_valid(g.boss),"boss spawn "+str(b))
		if not is_instance_valid(g.boss): continue
		var m=g.boss
		for stage in m.phase_cap:
			for i in 4: m.skill(g.player)
			for i in 10: g.simulate(1./60)
			check(m.immune and not m.devices.is_empty(),"phase shield")
			for a in m.devices.duplicate():
				g.player.position=a.p-U*(1.1 if b==6 else 1.36)
				g.check_near()
				check(g.focus!=null,"node reachable %d/%d"%[b,stage])
				g.interact()
			check(not m.immune,"shield broken")
			for j in 9:
				if m.dead or m.immune: break
				m.damage(900.)
			if m.dead: break
		check(b in g.bag.abilities,"ability "+str(b))
		check(g.world.table.next.mesh.visible,"portal")
		check(g.effects.filter(func(e): return e[2] in ["wall","beam"]).is_empty(),"obstacles removed")
		print("BOSS ",b," phase ",m.phase," hp ",m.hp)
		await frame()
	check(g.bag.boss_marks.size()==7,"seven marks")
	await class_battles()
	await menus()
	await controls_and_terrain()
	print("QA TOTAL ",tests," FAILED ",fails)
	g.shutdown(0 if not fails else 1)

func class_battles():
	# Positioning and resources are controlled. Damage, rays, phases and
	# equipment go through the same methods as player combat.
	for b in range(7):
		g.enter(b,"home")
		await frame()
		var pl=g.player
		for k in range(6):
			g.bag.weapon=k
			pl.kind=k
			pl.data=g.DB.weapons[k]
			g.bag.boss_marks.erase(b)
			pl.position=Vector3(0,.3,-44.)
			var m=g.Boss.new()
			g.world.add_child(m)
			m.awaken(g)
			g.boss=m
			g.mobs.append(m)
			await frame()
			var strikes=0
			while not m.dead and strikes<55:
				if m.immune:
					for v in m.devices.duplicate():
						pl.position=v.p-U*1.15
						g.check_near()
						g.interact()
					if m.immune: break
				var dist=6.3 if k<3 else 2.25
				pl.position=m.position+Vector3(0,.03,dist)
				pl.rotation.y=0
				pl.cam.look_at(m.center(),U)
				pl.mp=100.
				pl.stamina=100.
				pl.recovery=0.
				pl.attack(.86)
				for j in 53:
					pl.afters(1./60.)
					g.advance_shots(1./60.)
				strikes+=1
			check(m.dead and b in g.bag.boss_marks,"class/boss "+str(k)+"/"+str(b)+" HP "+str(m.hp))
			if k==5 and m.dead: check(strikes>=7,"no instant axe kill")
			if not m.dead:
				m.clear_devices()
				g.mobs.erase(m)
				g.boss=null
				m.queue_free()
			await frame()
		print("KITS x GUARDIAN ",b," done")

func menus():
	g.main_menu()
	await frame()
	var gui=g.gui
	gui.activate("new")
	gui.activate("slot/3")
	if gui.current=="confirm": gui.activate("replace")
	gui.activate("class/2")
	gui.activate("start")
	await frame()
	check(g.player.kind==2 and g.bag.slot==3,"menu to new game")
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
	check(g.bag.weapon==2 and g.bag.slot==3,"continue game")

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
	var victim=g.spawn(2,pl.position+Vector3(0,0,-3.5),"tether")
	await frame()
	pl.cam.look_at(victim.center(),U)
	pl.attack(0.)
	check(pl.cable.active and victim.hp==victim.top,"no instant hook damage")
	for j in 8: pl.afters(1./60.)
	check(victim.hp<victim.top,"hook contact")
	for j in 40: pl.afters(1./60.)
	check(not pl.cable.active,"hook returned")
	pl.recovery=0.
	pl.stamina=100.
	pl.hook(false)
	check(pl.hook_cd>=4.,"grapple cooldown")
	for j in 11: pl.afters(1./60.)
	check(victim.drag>0. or victim.dead,"light enemy pull")
	for j in 80: pl.afters(1./60.)
	pl.recovery=0.
	pl.cam.rotation=Vector3.ZERO
	pl.stamina=100.
	pl.attack(0.)
	var far=0.
	for j in 72:
		pl.afters(1./60.)
		far=maxf(far,pl.cable.head.position.distance_to(pl.cam.global_position))
	check(far<=14.01 and not pl.cable.active,"hook range")
	g.enter(5,"home")
	await frame()
	pl=g.player
	pl.position=Vector3(4.,.2,8.)
	for i in 34:
		await frame()
		pl.tick(1./60.)
	var y=pl.position.y
	for i in 65:
		await frame()
		pl.tick(1./60.)
		check(absf(pl.position.y-y)<.004,"lava stability")
	check(pl.is_on_floor() and y>-.31 and y<-.13 and pl.hp==100,"walkable ice crust")
	pl.shield=0.
	g.patch(Vector3(0,.1,-51.),3.,4.,"fire")
	pl.position=Vector3(0,1.05,-51.)
	g.advance_fields(.91)
	check(pl.hp==100,"ground fire vertical bounds")
	pl.position.y=.19
	g.advance_fields(.05)
	check(pl.hp<100,"fire contact")
	g.enter(2,"home")
	await frame()
	pl=g.player
	pl.slow=3.
	var m=g.spawn(2,Vector3(0,.24,12),"slowcheck")
	await frame()
	m.velocity.z=3.
	var prev=m.position.z
	m.approach(Vector3.BACK,3.,.35/60.)
	check(m.position.z-prev>0 and m.position.z-prev<.025,"time dilation affects physics")
	g.shoot(Vector3(2.31,2.15,12),Vector3.BACK,"enemy",10.,m)
	g.shoot(Vector3(-2.31,2.15,12),Vector3.BACK,"arrow",10.,null)
	g.advance_shots(.35/60.,1./60.)
	check(g.shots.size()==2 and absf(g.shots[0].mesh.position.z-12.06242)<.001 and absf(g.shots[1].mesh.position.z-12.85)<.001,"projectile time domains")
	g.enter(0,"village")
	await frame()
	g.survey(1.)
	g.open_page("map")
	g.gui.pin(Vector2(300,350))
	g.save()
	check(g.bag.restore(1) and g.bag.camp[1]=="village" and g.bag.clues.has("pin0_1") and g.bag.clues.has("room0.6"),"survey and village save")
	g.gui.pin(Vector2.ZERO,true)
	g.open_page("")
	check(not g.bag.clues.has("pin0_1"),"clear pin")
	g.bag.give(0,15)
	check(g.bag.count(0)==6,"flask cap")
	g.bag.split(0)
	g.bag.merge_all()
	check(g.bag.count(0)==6,"merge respects inventory")
	for seed_number in [1,27,134,7296,11785,783922,999999]:
		var d=preload("res://descent.gd").new()
		g.world.rng.seed=seed_number
		d.configure(g.world)
		check(d.validate(),"reachable graph "+str(seed_number))
	print("REGRESSION checks complete")
