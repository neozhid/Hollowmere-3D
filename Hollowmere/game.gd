extends "res://combat.gd"

var test_running=false
var title_camera
var visited_zone=-1
var nearby=""
var changes=0
var respawn_in=0.
var in_menu=false
var travel_time=0.
var fades=0.
var menu_clock=0.
var scene_from=""
var pending_scene=-1
var autosave=0.
var win_timer=0.
var stats=[]
var endgame=false
var waiting_for_save=false
var intro=false
var dark_level=0.
var last_zone=""
var local_hint=""
var survey_clock=0.
func cover_view():
	cam.position=Vector3(-1.45,50.3,201.8)
	cam.look_at(Vector3(3.3,49.67,193.))
	cam.current=true


func _ready():
	get_tree().auto_accept_quit=false
	get_window().title="Hollowmere  ·  "+ProjectSettings.get_setting("application/config/version")
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_title("Hollowmere  ·  "+ProjectSettings.get_setting("application/config/version"))
		DisplayServer.set_icon(preload("res://crest.svg").get_image())
	in_test="test" in args or "photo" in args or "bench" in args or "route" in args or "smoke" in args
	controls.setup(in_test)
	if in_test: bag.slot_prefix="qa_session_"+str(OS.get_process_id())
	world=World.new()
	add_child(world)
	world.build(0,7296)
	make_sky()
	title_camera=Camera3D.new()
	add_child(title_camera)
	cam=title_camera
	cam.fov=65
	cover_view()
	settings(true)
	gui=preload("res://interface.gd").new()
	add_child(gui)
	gui.setup(self)
	soundscape=preload("res://music.gd").new()
	add_child(soundscape)
	soundscape.setup(self)
	open_page("title")
	if "photo" in args and "finale" in args: final_preview()
	elif "photo" in args and "arenas" in args: arena_preview()
	elif "photo" in args and "preview" in args: preview()
	elif "photo" in args: pictures()
	elif "route" in args: test_running=true; await preload("res://route.gd").new().check_path(self)
	elif "smoke" in args: await get_tree().create_timer(.35).timeout; shutdown()
	elif "test" in args or "bench" in args: trial()

func make_sky():
	sky=WorldEnvironment.new()
	add_child(sky)
	env=Environment.new()
	sky.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=world.haze
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=world.haze.lightened(.31)
	env.ambient_light_energy=.64
	env.fog_enabled=true
	env.fog_light_color=world.haze
	env.fog_density=.019
	env.fog_light_energy=.67
	env.glow_enabled=true
	env.glow_intensity=.63
	sun_light=DirectionalLight3D.new()
	sun_light.rotation_degrees=Vector3(-51,-36,0)
	sun_light.light_color=world.sun.lightened(.41)
	sun_light.light_energy=.52
	add_child(sun_light)


func settings(apply_screen=false):
	env.fog_enabled=opts.fog
	env.glow_enabled=opts.light
	env.fog_density=.019 if world.index==0 else .024
	env.fog_light_color=world.haze
	env.background_color=world.haze
	env.ambient_light_color=world.haze.lightened(.24)
	env.ambient_light_energy=.42
	sun_light.light_energy=.24
	sun_light.light_color=world.sun.lightened(.41)
	for a in world.lights: a[0].visible=opts.light or a[2]
	for a in world.motes: a.visible=opts.dust
	for a in world.low_detail: a.visibility_range_end=opts.distance*.69
	get_viewport().use_occlusion_culling=true
	get_viewport().scaling_3d_scale=opts.scale
	get_viewport().msaa_3d=Viewport.MSAA_2X if opts.aa else Viewport.MSAA_DISABLED
	if apply_screen and not in_test:
		var mode=DisplayServer.WINDOW_MODE_FULLSCREEN if opts.full else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode()!=mode: DisplayServer.window_set_mode(mode)
	if is_instance_valid(player):
		player.cam.far=opts.distance
		player.cam.fov=opts.fov
		player.lamp.shadow_enabled=opts.shadow
		player.view.msaa_3d=get_viewport().msaa_3d

var practice=false
func practice_run(b,arena):
	practice=true
	bag=Bag.new()
	if in_test: bag.slot_prefix="qa_session_"+str(OS.get_process_id())
	bag.start(0,1,7296)
	if b>=4: bag.take(0)
	for i in b:
		if b==1 and i==0: continue
		bag.abilities.append(i)
		bag.boss_marks.append(i)
	if b>=3:
		bag.give(14)
		bag.equip(14)
	if arena and b==0: bag.abilities.append(1)
	if arena:
		for id in ["west","east","switch_west","switch_east"]:
			bag.opened.append(str(b)+"/"+id)
	enter(b,"haven" if arena else "home")
	toast(l("Тестування без запису в слот","Practice · saves untouched"))

func new_game(k,id,key):
	practice=false
	bag=Bag.new()
	if in_test: bag.slot_prefix="qa_session_"+str(OS.get_process_id())
	bag.start(k,id,key)
	enter(0,"home",true)
	save()
	intro=true
	toast(l("Наведися на кільце над стежкою й натисни ","Aim at the ring over the trail and press ")+controls.label("guard"),5.)

func load_run(id):
	practice=false
	bag=Bag.new()
	if in_test: bag.slot_prefix="qa_session_"+str(OS.get_process_id())
	if bag.restore(id):
		if bag.camp[0]==3 and 3 in bag.boss_marks and 4 not in bag.visited:
			# An imported 0.4 ending may still point to the forest entrance.
			enter(3,"haven",true)
		else: enter(bag.camp[0],bag.camp[1],true)

func save():
	autosave=0.
	if practice: return true
	var result=bag.save()
	if not result:
		push_warning("Save failed")
		toast(l("Не вдалося зберегти гру","Save failed"))
	return result

func key_for(id):
	return str(world.index)+"/"+id

func remove_world():
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	if is_instance_valid(player):
		remove_child(player)
		player.queue_free()
	player=null
	boss=null
	shots.clear()
	pool.clear()
	effects.clear()
	fields.clear()
	mobs.clear()
	target=null
	focus=null
	hit_delay=0.
	target_time=0.
	cursor=null
	ambient.clear()
	nearby=""
	combat=0.
	respawn_in=0.
	win_timer=0.

func enter(b,id,heal=true):
	if state!="travel": pending_scene=-1
	remove_world()
	world=World.new()
	add_child(world)
	world.build(b,bag.seed_value)
	if not world.topology_ok:
		world.queue_free()
		world=World.new()
		add_child(world)
		world.build(b,7296)
	last_zone=""
	survey_clock=0.
	dark_level=0.
	if world.depths!=null:
		world.depths.sync(bag)
		world.depths.locks.load_progress(bag,id)
	if b not in bag.visited: bag.visited.append(b)
	if key_for(id) not in bag.opened: bag.opened.append(key_for(id))
	bag.camp=[b,id]
	if key_for("east") in bag.opened and key_for("west") in bag.opened: unlock()
	for k in world.table:
		var rec=world.table[k]
		if rec.kind in ["portal","switch","align"]: continue
		if key_for(k) in bag.opened and rec.kind!="camp": rec.mesh.queue_free()
	if b not in bag.boss_marks: world.table.next.mesh.visible=false
	elif world.stage: world.stage.close()
	if b==0 and 1 in bag.boss_marks:
		world.table.crypt.mesh.visible=false
	player=Player.new()
	add_child(player)
	player.setup(self)
	player.position=world.start_point(id)
	player.last_bank=player.position
	if heal:
		player.refill()
		player.heal=0.
	player.cam.current=true
	cam=player.cam
	spawn_population()
	settings()
	state="run"
	safe_time=2.
	fades=.72
	hint_time=0
	if not in_test: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if gui: gui.origin=""; gui.page("")
	if is_instance_valid(soundscape): soundscape.region(b)
	if pending_scene<0: toast(DB.biomes[b][opts.lang])

func spawn_population():
	for i in world.monster_sites.size():
		var site=world.monster_sites[i]
		var k=key_for("hollow"+str(i))
		if k not in bag.history: spawn(site[1],site[0],k)
	for i in 7:
		var m=Model.new()
		world.add_child(m)
		m.gem(Vector3.ZERO,Vector3(.066,.061,.128),world.aura,5)
		for s in [-1,1]:
			m.tri(Vector3.ZERO,Vector3(.23*s,.17,.03),Vector3(.12*s,.08,-.15),world.sun)
		m.finish(1.3)
		ambient.append(m)

func unlock():
	if is_instance_valid(world.gate) and not world.gate.is_queued_for_deletion():
		world.gate.queue_free()

func access(id):
	if not world.table.has(id): return false
	var rec=world.table[id]
	if rec.kind in ["camp","portal","align"]: return rec.mesh.visible
	if rec.kind=="switch" and world.index==6: return key_for(id) not in bag.opened
	if id=="loft" and (not player or player.position.y<rec.pos.y-.78): return false
	if rec.kind in ["bell","gear"]: return key_for("west" if rec.kind=="bell" else "east") not in bag.opened
	if id=="hoard" and key_for("crack") not in bag.opened: return false
	return key_for(id) not in bag.opened

func check_near():
	var best=3.1
	nearby=""
	focus=null
	if is_instance_valid(boss) and boss.region==4:
		for v in boss.devices:
			if not v.get("use",false): continue
			var d=v.p.distance_to(player.cam.global_position)
			if d<best and clear(player.cam.global_position,v.p):
				focus=v
				best=d
		if focus!=null: return
	for id in world.table:
		if not access(id): continue
		var rec=world.table[id]
		if rec.kind=="switch" and world.index==6: continue
		var p=rec.pos+U*(1.46 if rec.kind in ["bell","gear","switch"] else .74)
		if rec.kind=="portal": p=rec.pos+U*1.82
		if rec.kind=="wall": p+=rec.mesh.basis.z*.24
		if rec.kind=="gear": p+=Vector3.BACK*.61
		if rec.kind=="bell": p+=Vector3.BACK*.21
		var d=player.cam.global_position.distance_to(p)
		var dir=player.cam.global_position.direction_to(p)
		var dot=player.forward().dot(dir)
		if rec.kind=="chest":
			# The lid, latch and near edge can be reached independently of the centre.
			if d>3.43 or (dot<.08 and d>1.65): continue
			var eye=player.cam.global_position
			var top=rec.pos+U*.97
			var front=top+Vector3(clampf(eye.x-top.x,-.51,.51),-.23,clampf(eye.z-top.z,-.37,.37))
			var score=eye.distance_to(front)+.91*(1.-dot)-.31
			if score<best and (clear(eye,p) or clear(eye,top) or clear(eye,front)):
				nearby=id
				best=score
			continue
		if dot<-.25 and d>1.66: continue
		d+=maxf(0.,.44-dot)*.71
		if d<best and clear(player.cam.global_position,p-dir*(.73 if rec.kind=="bell" else .01)):
			nearby=id
			best=d

func action_hint():
	if focus!=null:
		return l("Запалити жаровню","Light brazier")
	if nearby=="": return ""
	match world.table[nearby].kind:
		"switch","align": return world.depths.hint(self,nearby)
		"camp": return l("Відпочити біля вогню","Rest at fire")
		"wall": return l("Дослідити печатку","Inspect the seal")
		"chest": return l("Відкрити скриню","Open chest")
		"gear": return l("Повернути колесо","Turn wheel")
		"bell": return l("Вдарити у дзвін","Ring bell")
		"seal": return locked_trial(nearby) if locked_trial(nearby)!="" else l("Пробудити печатку","Awaken seal")
		"portal":
			var b=destination(nearby)
			if practice or (b>World.EXPANDED and b<7): return l("Завершити забіг","Finish run")
			return DB.biomes[b][opts.lang] if b<7 else l("Завершити мандрівку","Complete journey")
		"item": return DB.items[world.table[nearby].item][opts.lang]
	return ""

func destination(id):
	if id=="crypt": return 1
	if world.index==1: return 0
	return 2 if world.index==0 else world.index+1

func interact():
	check_near()
	if focus!=null and is_instance_valid(boss):
		boss.trigger(focus)
		focus=null
		return
	if nearby=="": return
	use_object(nearby)

func locked_trial(id):
	if world.index!=0:
		return world.depths.clue(self,id) if world.depths!=null else ""
	if id=="west" and bag.clues.get("song",0)<3: return l("Ліхтар покаже порядок дзвонів","Lantern light reveals the bell order")
	if id=="east" and bag.clues.get("gears",[])!=[0,0,0]: return l("Спрямуй три стрілки вгору","Point all three needles up")
	return ""

func trial_action(id,kind):
	var j=int(id.right(1))
	if kind=="bell":
		var song=bag.clues.get("song",0)
		if song>=3: return
		if not player.lamp.visible:
			toast(l("Піднеси ліхтар до дзвона","Bring your lantern to the bell"))
			return
		if world.depths.order[song]==j:
			song+=1
			sound("seal")
			toast(l("Пісня святилища","Shrine song")+"  %d / 3"%song if song<3 else l("Мелодія склалася. Пробуди печатку.","Song complete. Awaken the seal."))
		else:
			song=0
			sound("clash")
			toast(l("Хибна нота. Почни з однієї іскри.","Wrong note. Start with a single spark."))
		bag.clues["song"]=song
	else:
		var gears=bag.clues.get("gears",world.depths.initial_gears(bag.seed_value))
		if gears==[0,0,0]: return
		gears[j]=(gears[j]+1)%4
		if j<2: gears[j+1]=(gears[j+1]+1)%4
		bag.clues["gears"]=gears
		if gears==[0,0,0]:
			sound("seal")
			toast(l("Механізм запущено. Пробуди печатку.","The mechanism turns. Awaken the seal."))
		else:
			sound("stone")
			toast(l("Колесо крутить і сусіднє праворуч.","Each wheel drives the one to its right."),1.7)
	world.depths.sync(bag)
	save()

func use_object(id,solved=false):
	if not access(id): return
	var a=world.table[id]
	var key=key_for(id)
	match a.kind:
		"align":
			world.depths.align(self)
			return
		"switch":
			world.depths.use_switch(self,id,"use")
			return
		"gear","bell":
			trial_action(id,a.kind)
			return
		"camp":
			bag.camp=[world.index,id]
			if key not in bag.opened: bag.opened.append(key)
			player.refill()
			save()
			sound("drink")
			if gui: open_page("camp")
			return
		"portal":
			var b=destination(id)
			if practice or (b>World.EXPANDED and World.EXPANDED<6):
				open_page("complete")
				return
			if b==7:
				endgame=true
				save()
				open_page("ending")
				return
			if b==0: travel(0,"haven")
			else: travel(b,"home")
			return
		"seal":
			var need=locked_trial(id)
			if need!="":
				toast(need)
				return
			bag.give(17)
			sound("seal")
			toast(l("Печатку пробуджено  ·  1 / 2","Seal awakened  ·  1 / 2"))
		"wall":
			if not solved:
				open_page("runes")
				return
			sound("roar")
			toast(l("Таємний сховок","Hidden vault"))
		"chest":
			var loot=0
			match id:
				"ford": loot=[6,8,10,9,12,11,3][world.index]
				"loft": loot=[12,15,8,11,10,9,3][world.index]
				"hoard": loot=[14,11,15,12,10,8,9][world.index]
				_: loot=[10,14,9,8,15,12,11][world.index]
			# Climbing and rune vaults pay for optional upgrades. Common supply
			# caches do not hand out the endgame blade or a full belt.
			var rare=id in ["loft","hoard"]
			if not rare and loot in [14,15]: loot=5
			if bag.count(loot)>0 and loot>5: loot=5
			if bag.full(loot):
				for option in [2,1,3,4,0,5]:
					if not bag.full(option):
						loot=option
						break
			if bag.full(loot):
				toast(l("Запас повний · повернись пізніше","Pack full · come back later"))
				return
			bag.give(loot)
			var add_flask=(rare or world.index==0 and id=="ford") and loot!=0 and not bag.full(0)
			if add_flask: bag.give(0)
			sound("seal")
			toast(item_name(loot)+("   ·   "+item_name(0)+" ×1" if add_flask else ""))
		"item":
			var type=a.item
			if bag.full(type):
				toast(item_name(type)+" · "+l("запас повний","full"))
				return
			bag.give(type)
			if type==16:
				bag.notes.append(world.index)
				if gui: open_page("journal")
			toast(item_name(type)+"  +1")
			sound("pick")
	if id=="loft": bag.clues["loft"]=true
	bag.opened.append(key)
	a.mesh.queue_free()
	nearby=""
	if a.kind=="seal" and world.index==0: world.depths.sync(bag)
	if a.kind=="seal" and seal_count()==2:
		unlock()
		toast(l("Брама відчинена","The gate opens"))
	save()

func item_name(id):
	if id==13: return DB.weapons[bag.weapon][opts.lang]
	if id==14 or id==15: return DB.weapons[bag.weapon][9+2*(id-14)+opts.lang]
	return DB.items[id][opts.lang]

func seal_count():
	return int(key_for("east") in bag.opened)+int(key_for("west") in bag.opened)

func travel(b,id):
	state="travel"
	focus=null
	nearby=""
	pending_scene=b
	return_camp=id
	travel_time=.42
	if gui: gui.page("")
	sound("seal")
	if not in_test: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func clear_attacks():
	for e in effects.duplicate():
		if e[2] in ["beam","line"]:
			e[0].queue_free()
			effects.erase(e)
	for a in fields.duplicate():
		if a.ttl<60. and a.type!="ice":
			a.m.queue_free()
			fields.erase(a)
	for a in shots: recycle(a.mesh,a.type)
	shots.clear()
	for a in mobs.duplicate():
		if a.summoned:
			mobs.erase(a)
			a.dead=true
			a.queue_free()
	player.web=0.
	player.cold=0.
	player.venom=0.
	player.burn=0.

func killed(m):
	mobs.erase(m)
	bag.kills+=1
	if 10 in bag.equipped: player.hp=minf(bag.max_hp(),player.hp+6.)
	if m.is_boss:
		var b=world.index
		m.clear_devices()
		for a in m.eggs: a.m.queue_free()
		if b==3: bag.camp=[b,"haven"]
		bag.boss_marks.append(b)
		bag.abilities.append(b)
		world.table.next.mesh.visible=true
		if m.arena: m.arena.close()
		clear_attacks()
		boss=null
		env.fog_density=.019 if opts.fog else 0.
		player.refill()
		win_timer=1.26
		sound("victory")
		save()
	else:
		if not m.summoned:
			bag.history.append(m.uid)
			if m.kind not in bag.seen: bag.seen.append(m.kind)
			var k="drop"+str(bag.kills)
			if bag.kills%4==0:
				var drop=5 if bag.kills%8==0 else 1
				if not bag.full(drop): world.pickup(k,m.position,drop)
		else: sound("hit",m.position)

func die():
	if state!="run": return
	state="dead"
	respawn_in=2.3
	bag.deaths+=1
	save()
	sound("roar")

func objective():
	var b=world.index
	if is_instance_valid(boss):
		return boss.arena.clue()
	if world.depths!=null:
		var clue=world.depths.locks.guide(self)
		if clue!="": return clue
	if b==0 and seal_count()<2:
		var zone=world.depths.locate(player.position)
		if zone==Vector2i(-3,6) and access("west"): return l("Запали ліхтар · дзвони за числом іскор","Light the lantern · ring by spark count") if locked_trial("west")!="" else l("Пробуди печатку за дзвонами","Touch the seal behind the bells")
		if zone==Vector2i(3,6) and access("east"): return locked_trial("east") if locked_trial("east")!="" else l("Пробуди печатку за колесами","Touch the seal behind the wheels")
		if zone.y>=9: return l("Спустися до розвилки за річкою","Descend to the fork past the river")
		if not access("west"): return l("Знайди механізм у східній шахті","Find the east mine mechanism")
		if not access("east"): return l("Знайди дзвони західного святилища","Find the west shrine bells")
		return l("На заході — дзвони, на сході — шахта","Bells to the west, mine to the east")
	if seal_count()<2 and world.depths!=null: return world.depths.guide(self)
	if seal_count()<2: return l("Пробуди печатки","Awaken seals")+"   %d / 2"%seal_count()
	if b in bag.boss_marks: return l("Пройди крізь кільце за ареною","Enter the ring beyond the arena")
	if b==0:
		if 1 not in bag.abilities:
			var z=player.position.z
			if z>=135.: return l("Повернись до брами на розвилці","Return to the gate at the fork")
			if z>96.: return l("Спустися крізь поселення до урвища","Descend through the village to the rim")
			if absf(player.position.x)>32. and z>56. and z<92.: return controls.label("guard")+l(" · Зачепи кільце над дальнім краєм"," · Hook the ring across the gap")
			if z>62.: return l("Обійди розлом по підвісних мостах","Follow the suspension bridges around the rift")
			if z> -18.: return l("Знайди храм під корінням","Find the temple beneath the roots")
			return l("Увійди в кільце павучих катакомб","Enter the catacomb ring")
		return l("Подвійний стрибок через уступ","Double-jump over the ledge")
	if player.position.z< -14.: return l("Увійди на арену","Enter the arena")
	return world.depths.exit_hint(self)

func open_page(page):
	if not gui: return
	if page=="":
		state="run"
		if not in_test: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	else:
		state="menu" if player!=null else "title"
		if not in_test: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if page in ["pause","camp","title",""]: gui.origin=""
	gui.page(page)

func main_menu():
	if player!=null: save()
	practice=false
	remove_world()
	world=World.new()
	add_child(world)
	world.build(0,7296)
	cam=title_camera
	cover_view()
	settings()
	state="title"
	if soundscape: soundscape.region(0)
	open_page("title")

func _input(e):
	if gui and gui.listening!="":
		gui.listen(e)
		return
	if e is InputEventKey and e.echo: return
	if e is InputEventKey and e.pressed and (e.keycode==KEY_F11 or (e.alt_pressed and e.keycode==KEY_ENTER)):
		opts.full=DisplayServer.window_get_mode() not in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		settings(true)
		if not in_test: controls.persist()
		get_viewport().set_input_as_handled()
		return
	if state=="run":
		player.face(e)
		if e.is_action_pressed("use"): interact()
		elif e.is_action_pressed("pack"): open_page("inventory")
		elif e.is_action_pressed("map"): open_page("map")
		elif e.is_action_pressed("journal"): open_page("journal")
		elif e.is_action_pressed("ui_cancel"):
			if gui: open_page("pause")
			else: get_tree().quit()
	elif gui and state in ["menu","title"]:
		if e.is_action_pressed("ui_cancel"): gui.back()
		elif e.is_action_pressed("pack") and gui.current=="inventory": gui.back()
		elif e.is_action_pressed("map") and gui.current=="map": gui.back()
		elif e.is_action_pressed("journal") and gui.current=="journal": gui.back()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="run" and not in_test and gui:
		open_page("pause")
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if player!=null and not in_test: save()
		shutdown()

func _process(dt):
	now+=dt
	world.animate(dt)
	if state=="title":
		menu_clock+=dt
		cam.position.y=50.3+.046*sin(menu_clock*.57)
		cam.rotation.y=-.482+.026*sin(menu_clock*.22)
	if soundscape and state!="quit": soundscape.tick(dt)
	for i in ambient.size():
		var m=ambient[i]
		m.position=Vector3(cos(i+now*.57)*6.,1.+sin(now+i)*.47,7.+2.1*sin(i+now*.32))
		if world.index==0: m.position+=Vector3(0,46.,174.)
		m.rotation.y=now*.61+i
		m.scale.y=1.16+.69*sin(now*13+i)
	if state=="travel":
		# Present a fully covered frame before building the destination.
		if travel_time>0.: travel_time=maxf(0.,travel_time-dt)
		else:
			enter(pending_scene,return_camp,true)
			save()
	if state=="dead" and not test_running:
		respawn_in-=dt
		if respawn_in<=0: enter(bag.camp[0],bag.camp[1])
	if gui: gui.refresh(dt)

func _physics_process(dt):
	if state!="run" or test_running: return
	simulate(dt)

func simulate(dt):
	if hit_delay>0:
		hit_delay-=dt
		return
	bag.elapsed+=dt
	autosave+=dt
	if autosave>65. and not in_test: save()
	hint_time-=dt
	target_time-=dt
	safe_time-=dt
	fades-=dt
	if fades<=0.: pending_scene=-1
	if win_timer>0:
		win_timer-=dt
		if win_timer<=0 and gui:
			open_page("victory")
			return
	player.tick(dt)
	if state!="run": return
	var p=player.position
	survey(dt)
	if p.z< -23. and key_for("deep") not in bag.opened: bag.opened.append(key_for("deep"))
	if p.z< -40 and seal_count()==2 and not boss and world.index not in bag.boss_marks and (world.index!=0 or 1 in bag.abilities):
		boss=Boss.new()
		world.add_child(boss)
		boss.awaken(self)
		mobs.append(boss)
		if boss.kind not in bag.seen: bag.seen.append(boss.kind)
	if p.z< -40 and world.index==0 and 1 not in bag.abilities:
		player.position=Vector3(0,.3,-33.)
		toast(l("Спершу знайди матріархиню","Find the matriarch first"))
	combat=maxf(0.,combat-dt)
	var step=dt*(.35 if player.slow>0 else 1.)
	for m in mobs.duplicate():
		if not is_instance_valid(m) or m.dead: continue
		m.tick(step)
		if m.active and player.position.distance_to(m.position)<18.: combat=3.
	if state!="run": return
	advance_shots(step,dt)
	advance_fields(step)
	check_near()

func survey(dt):
	var p=player.position
	survey_clock-=dt
	if world.depths!=null:
		world.set_crest(player.lamp.visible)
		if world.index>0: world.depths.update(self,dt)
		var d=world.depths
		d.locks.tick(self,dt)
		var dark=d.dark(p)
		var shade=1. if dark else 0.
		var center=d.locate(p)
		if center in d.cells:
			var local=p-d.point(center)
			for side in d.cells[center].doors:
				var q1=center+side
				if q1 not in d.cells: continue
				if d.dark(d.point(q1))!=dark:
					shade=lerpf(shade,.5,smoothstep(3.,9.,local.dot(d.axis(side))))
		dark_level=lerpf(dark_level,shade,1.-exp(-dt*3.1))
		sun_light.light_energy=lerpf(.31,.14,dark_level)
		env.ambient_light_energy=lerpf(.53,.32,dark_level)
		env.fog_light_color=world.haze.lerp(Color("0c1722"),dark_level)
		env.background_color=env.fog_light_color
		env.fog_density=lerpf(.016,.033,dark_level) if opts.fog else 0.
		if p.z>=-9:
			var q=d.locate(p)
			if q not in d.cells: return
			var key="room%d.%d"%[q.x,q.y] if world.index==0 else d.room_key(q)
			if key!=last_zone:
				last_zone=key
				if key not in bag.clues:
					bag.clues[key]=true
					if q in d.wild.rooms:
						toast(l("Цілься в золоте кільце · стрибок відпускає крюк","Aim at a gold ring · jump to release"),2.6)
						return
					var tag=d.cells[q].style
					if world.index>0:
						if q==d.rest_room: toast(l("Вогнище · тут можна відпочити","Camp · rest here"))
						if q==d.secret_id: toast(l("Знайди печатку сховку","Find the vault seal"))
						if q==d.relic_room and world.index==3: toast(l("Світла шапка підкидає вгору","The glowing cap propels you upward"))
						return
					var titles={"village":["Забуте поселення  ·  запали багаття","Lost village  ·  light the fire"],"wheel":["Стара шахта  ·  колеса рухаються разом","The old mine  ·  the wheels turn together"],"bells":["Святилище  ·  читай іскри при світлі ліхтаря","Shrine  ·  read the sparks by lantern light"],"fork":["Захід — святилище  ·  Схід — шахта","West — shrine  ·  East — mine"],"temple":["Храм коріння","Temple of roots"],"ford":["Перестрибни розрив або знайди обхід вище","Jump the gap or find the upper detour"],"rim":["Розлом  ·  два шляхи до нижнього ярусу","The rift  ·  two routes down"],"vault":["За різьбленою печаткою є сховок","A carved seal conceals a vault"]}
					if tag in titles and (tag!="rim" or q==Vector2i(0,5)): toast(titles[tag][opts.lang],3.)
			return
	if survey_clock<=0:
		survey_clock=.21
		for n in range(-1,2): bag.clues["walk%d.%d"%[world.index,roundi(p.z/5.)+n]]=true

func shutdown(exit_code=0):
	if state=="quit": return
	state="quit"
	if soundscape:
		soundscape.silence()
	if not in_test: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if in_test: OS.delay_msec(120)
	await get_tree().create_timer(.21,true,false,true).timeout
	get_tree().quit(exit_code)

func trial():
	test_running=true
	if "test" in args:
		await preload("res://qa.gd").new().run(self)
		return
	new_game(3,1,7296)
	for level in [0,1,2]:
		controls.preset(level)
		settings()
		for i in 25: await get_tree().process_frame
		var times=[]
		var last=Time.get_ticks_usec()
		for j in 124:
			await get_tree().process_frame
			var current=Time.get_ticks_usec()
			times.append((current-last)*.001)
			last=current
			player.rotation.y=.33*sin(j*.053)
			player.tick(.016)
		times.sort()
		print("PERF ",level," mean fps ",snappedf(1000.*times.size()/times.reduce(func(a,b):return a+b),.1)," p95 ",snappedf(times[117],.1),"ms calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	shutdown()

func final_preview():
	test_running=true
	if "world" in args:
		practice_run(0,false)
		await get_tree().physics_frame
		fades=0.
		hint_time=0.
		for shot in [["spring",Vector3(0,48.08,202.2),Vector3(-world.flip*3.51,49.25,199.54)],["ford",Vector3(0,46.1,184.),Vector3(-1.26,46.52,180.)],["rift",Vector3(0,28.12,89.1),Vector3(6.,23.,71.)],["sink",Vector3(1.,42.08,147.51),Vector3(0.,42.35,144.)],["arches",Vector3(0.,.16,-25.),Vector3(0.,2.57,-21.)]]:
			player.position=shot[1]
			player.cam.look_at(shot[2],U)
			survey(.016)
			await snap("pass"+shot[0])
		shutdown()
		return
	for b in [4,5,6]:
		practice_run(b,true)
		await get_tree().physics_frame
		player.position=Vector3(0,.26,-45.)
		player.shield=500.
		player.cam.look_at(Vector3(0,[2.,4.92,2.35][b-4],-54),U)
		simulate(.016)
		fades=0.
		hint_time=0.
		for k in [98,82,160][b-4]:
			boss.tick(.016)
		await snap(["passice","passdragon","passnight"][b-4])
		if b==4:
			boss.wave()
			hint_time=0.
			for k in 149: boss.tick(.016)
			await snap("passsnow")
		if b==5:
			for k in 258: boss.tick(.016)
			player.position=Vector3(0,.15,-47.4)
			player.cam.look_at(boss.position+U*3.,U)
			await snap("passwing")
			boss.wave()
			for k in 132: boss.tick(.016)
			player.cam.look_at(boss.position+U*2.94,U)
			hint_time=0.
			await snap("passfang")
		if b==6:
			boss.wave()
			player.position=Vector3(0,.15,-49.5)
			player.cam.look_at(Vector3(0,2.,-54),U)
			for k in 183: boss.tick(.016)
			hint_time=0.
			await snap("passsplit")
	shutdown()

func arena_preview():
	test_running=true
	for b in [3,0,1,2,4,5,6]:
		practice_run(b,true)
		await get_tree().physics_frame
		var wall=world.table.crack
		player.position=wall.pos+wall.mesh.basis.z*4.28+U*.12
		player.cam.look_at(wall.pos+U*1.64,U)
		player.lamp.visible=true
		player.tick(.016)
		fades=0.
		hint_time=0.
		await snap("passvault"+str(b))
		open_page("runes")
		await snap("passlock"+str(b))
		open_page("")
		if b>=4: continue
		player.position=Vector3(0,.18,-45.2)
		player.lamp.visible=b==3
		player.cam.look_at(Vector3(0,[2.3,3.6,2.42,3.31][b],-54),U)
		simulate(.016)
		if boss==null: continue
		var steps=[99,101,39,112]
		for k in steps[b]:
			boss.tick(.016)
			if k%20==0: await get_tree().physics_frame
		hint_time=0.
		await snap("passboss"+str(b))
		if b==3:
			player.position=Vector3(-1.33,.2,-51.6)
			player.cam.look_at(boss.arena.hearts[0].maw,U)
			await snap("passpod")
		if b==2:
			boss.wave()
			boss.tick(.25)
			hint_time=0.
			await snap("passmirror")
			open_page("bindings")
			await snap("passbind")
	shutdown()

func preview():
	test_running=true
	for b in [0,1,2,3,4,5,6]:
		practice_run(b,false)
		await get_tree().physics_frame
		var d=world.depths
		var span=d.wild.spans[0]
		var views=[[span.route[0],span.route[1]+U*3.07]]
		if b!=0:
			var p=d.point(d.trial_room("west"))
			views.append([p+Vector3.BACK*3.27,p+U*(2.82 if b in [1,5] else 1.72)])
		if b in [0,1,3]:
			var p=world.spawn_point
			views.append([p,p-Vector3.BACK*5.+U*1.20])
		var gate1=d.locks.stages[0].panels[0]
		var approach=gate1.p+Vector3.BACK*4.1
		approach.y=d.elevation(approach.x,approach.z)
		views.append([approach,gate1.p+U*1.89])
		if b==0:
			views.append([Vector3(1.6,32.02,108.),Vector3(-5.4,33.3,108.)])
			views.append([Vector3(1.6,48.,197.4),Vector3(5.5,49.54,199.36)])
		if b==4: views.append([Vector3(0,0,-3.),Vector3(0,1.4,-12.)])
		var creature=[2,6,8,13,15,21,23][b]
		var scene_pos=d.point(d.ramp_start)
		views.append([scene_pos+Vector3.BACK*3.45,scene_pos+U*1.09])
		for i in views.size():
			if i==views.size()-1:
				var demo=spawn(creature,scene_pos,"preview")
				demo.position=scene_pos+U*(.96 if demo.flies else .02)
				demo.hanging=false
				demo.body.pose(.39,.0,false,false,false)
			player.position=views[i][0]+U*.05
			player.cam.look_at(views[i][1],U)
			player.lamp.visible=i>0
			player.tick(1./60.)
			if b!=0: d.mechanisms(self,.2)
			d.locks.tick(self,.2)
			survey(.15)
			check_near()
			fades=0.
			hint_time=0.
			await snap("pass%d_%d"%[b,i])
	shutdown()

func pictures():
	test_running=true
	await snap("title")
	await click_ui("new")
	await click_ui("slot/1")
	if gui.current=="confirm": await click_ui("replace")
	await snap("choose")
	gui.seed_value=7296
	await click_ui("start")
	if not player:
		print("FAIL NEW GAME")
		shutdown(1)
		return
	for i in 10:
		await get_tree().physics_frame
		simulate(.016)
	fades=0
	await snap("hud")
	hint_time=0
	bag.elapsed=25.
	player.position=Vector3(-.36,48.1,199.36)
	player.cam.rotation.x=.044
	check_near()
	await snap("Hollowmere")
	bag.opened.append_array(["0/east","0/west"])
	for shot in [["rift",0,28.12,84.68,0,-.47],["village",0,32.7,112,0,-.09],["bells",-54,31,112,0,0],["mine",54,31.,112,0,0],["bridge",31,22.,90,PI*.5,-.12]]:
		if shot[0]=="bells":
			bag.opened.erase("0/east")
			bag.opened.erase("0/west")
		player.position=Vector3(shot[1],shot[2],shot[3])
		player.rotation.y=shot[4]
		player.cam.rotation.x=shot[5]
		check_near()
		survey(1.)
		hint_time=0.
		await snap(shot[0])
	player.rotation.y=0.
	player.position=world.spawn_point
	survey(1.)
	player.cam.rotation.x=0.
	bag.weapon=0
	player.kind=0
	player.data=DB.weapons[0]
	player.outfit()
	player.position=Vector3(0,48.,200.)
	player.cam.rotation=Vector3.ZERO
	player.hook()
	for j in 11: player.cable.tick(1./60.)
	check_near()
	hint_time=0.
	await snap("hook")
	for j in 66: player.cable.tick(1./60.)
	for s in ["inventory","map","options","bindings","journal","camp","travel","runes"]:
		open_page(s)
		await snap(s)
	enter(1,"home")
	bag.opened.append_array(["1/east","1/west"])
	player.position=Vector3(0,.45,-44)
	await get_tree().physics_frame
	simulate(.016)
	fades=0
	await snap("boss")
	for b in range(1,World.EXPANDED+1):
		practice_run(b,false)
		await get_tree().physics_frame
		player.position=world.depths.point(world.depths.wing.west)+Vector3(0,.14,4.2)
		player.lamp.visible=b%2==1
		player.tick(.016)
		survey(.016)
		fades=0
		hint_time=0
		await snap(str(b))
		if b>=4:
			practice_run(b,true)
			await get_tree().physics_frame
			player.position=Vector3(0,.19,-45.)
			player.cam.rotation=Vector3.ZERO
			simulate(.016)
			boss.tick(.016)
			fades=0.
			hint_time=0.
			await snap("boss"+str(b))
	open_page("practice")
	await snap("practice")
	shutdown()

func snap(label):
	for i in 5: await get_tree().process_frame
	gui.fade=1.
	gui.queue_redraw()
	await RenderingServer.frame_post_draw
	var im=get_viewport().get_texture().get_image()
	print("SNAP ",label," ",im.save_png("user://"+label+".png"))

func click_ui(key):
	for i in 3: await get_tree().process_frame
	for h in gui.hits:
		if h[1]!=key: continue
		var q=h[0].get_center()+gui.position
		for down in [true,false]:
			var ev=InputEventMouseButton.new()
			ev.button_index=MOUSE_BUTTON_LEFT
			ev.pressed=down
			ev.position=q
			ev.global_position=q
			get_viewport().push_input(ev,true)
			await get_tree().process_frame
		print("CLICK ",key," ",state," ",gui.current)
		return
	print("MISSING UI ",key)
