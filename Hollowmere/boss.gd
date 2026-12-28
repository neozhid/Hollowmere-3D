extends "res://foe.gd"
const CENTER=Vector3(0,0,-54)
var region
var t=0.
var devices=[]
var immune=false
var next_wave=0.
var eggs=[]
var volley=0
var shield_mesh
var phase_cap=2
var ring_center=Vector3.ZERO
var lit=0.
var pulse_ring
var ring_age=0.
var ring_speed=0.
var breath=0.
var arena


func awaken(g):
	game=g
	is_boss=true
	region=g.world.index
	kind=26+region
	active=true
	size1=[2.05,2.52,1.92,2.46,1.,1.,1.][region]
	hp=float([355,298,364,390,429,468,513][region])
	top=hp
	dmg=[17,13,15,11,13,20,16][region]
	pace=[2.3,3.3,2.47,0.,3.78,1.96,3.4][region]
	species=["druid","queen","keeper","colony","king","dragon","night"][region]
	height=(.58 if region==1 else 1.02)*size1
	radius=.86*size1
	phase_cap=3 if region in [3,6] else 2
	start=CENTER
	spawn(species,[Color("925837"),Color("d1549e"),Color("53ddee"),Color("e88846"),Color("8accfe"),Color("de4a1f"),Color("a367f7")][region],CENTER)
	if region==4: height=1.78
	if region in [3,5,6]:
		collision_layer=0
		collision_mask=0
		if region!=5: body.hide()
		radius=0.
	if region<=3:
		arena=preload("res://mycelium.gd").new() if region==3 else preload("res://ritual.gd").new()
		add_child(arena)
		arena.top_level=true
		arena.global_transform=Transform3D.IDENTITY
		arena.b=self
		arena.g=g
	else:
		arena=g.world.stage
		arena.b=self
		arena.g=g
	if region==2:
		shield_mesh=Model.new()
		add_child(shield_mesh)
		shield_mesh.gem(U*height,Vector3(1.,1.24,1.)*size1*1.16,game.world.aura,12)
		shield_mesh.finish(1.,false,.14)
	wave()

func title(): return DB.biomes[region][2+game.opts.lang]

func wave():
	phase+=1
	wind=0.
	stun=0.
	resting_time=0.
	next_wave=2.4
	lit=0.
	if is_instance_valid(pulse_ring): pulse_ring.queue_free()
	pulse_ring=null
	game.clear_attacks()
	telegraph.hide()
	velocity=Vector3.ZERO
	poison=0.
	volley=0
	breath=0.
	immune=true
	if region>=3: devices.clear()
	else: clear_devices()
	for egg in eggs: egg.m.queue_free()
	eggs.clear()
	if is_instance_valid(game.soundscape):
		game.soundscape.fx(["growl","chirp","spell","spores","wind","roar","fizz"][region],center(),3.,.72+.083*phase)
	arena.begin()

func illuminate():
	lit=3.2
	arena.illuminate()

func clear_devices():
	if region>=4:
		devices.clear()
		return
	for a in devices:
		if is_instance_valid(a.m):
			a.m.hide()
			a.m.queue_free()
	devices.clear()

func trigger(a,method="use",power=0.):
	if not a in devices: return false
	return arena.trigger(a,method,power)

func damage(amount,interrupt=0.,element=""):
	if dead or region in [3,5,6]: return
	if immune:
		game.sound("clash",position,-6)
		return
	if region==1 and phase==2 and stun<=0 and resting_time<=0 and basis.z.dot(position.direction_to(game.player.position))>.21:
		amount*=.27
	amount*=1. if stun<=0 else 1.12
	# Preserve phase timing across upgrades and timed finishers.
	amount=minf(amount,top*.162)
	if phase<phase_cap:
		var stop=top*(1.-float(phase)/phase_cap)
		amount=minf(amount,maxf(0,hp-stop))
	super.damage(amount,0.,element)
	if not dead and phase<phase_cap and hp<=top*(1.-float(phase)/phase_cap)+.1:
		wave()

# A broken wing, an exposed breast or a cut shadow cannot skip the next phase.
func wound(amount):
	if dead: return
	var stop=top*(1.-float(phase)/phase_cap)
	super.damage(minf(hp-stop,amount) if phase<phase_cap else minf(hp,amount))
	if not dead and phase<phase_cap and hp<=stop+.05: wave()

func wound_organ(amount):
	if dead or region!=3: return
	super.damage(hp if amount>=hp-.01 else amount)
	if not dead and hp<=top*(1.-phase/3.)+.05: wave()

func hatch(p):
	var a=Model.new()
	game.world.add_child(a)
	a.position=p
	a.gem(U*.57,Vector3(.42,.66,.42),Color("e4b4ff"))
	a.finish(1.1)
	eggs.append({"m":a,"p":p,"time":3.7})

func shockwave(speed):
	if is_instance_valid(pulse_ring): pulse_ring.queue_free()
	ring_age=0.
	ring_speed=speed
	pulse_ring=Model.new()
	add_child(pulse_ring)
	ring_center=Vector3(position.x,.15,position.z)
	pulse_ring.top_level=true
	pulse_ring.global_transform=Transform3D(Basis.IDENTITY,ring_center)
	pulse_ring.ring(U*.016,1.,.021,game.world.sun,40,true)
	pulse_ring.ring(U*.011,.947,.01,game.world.aura,40,true)
	pulse_ring.finish(1.66)
	pulse_ring.position.y=.2
	game.sound("danger",position)

func tick_ring(dt,pl):
	if not is_instance_valid(pulse_ring): return
	ring_age+=dt
	var r=maxf(.96,(ring_age-.55)*ring_speed)
	pulse_ring.scale=Vector3(r,1.,r)
	if r>15.:
		pulse_ring.queue_free()
		pulse_ring=null
	elif ring_age>.75 and absf(Vector2(pl.position.x-ring_center.x,pl.position.z-ring_center.z).length()-r)<.41:
		if pl.is_on_floor() and pl.grapple<=0 and absf(pl.position.y-ring_center.y)<.46:
			pl.hurt(13,self,"poison" if region==3 else "fire")

func tick(dt):
	if dead: return
	var pl=game.player
	if pl.position.z> -37.5: return
	t+=dt
	update_status(dt)
	if dead: return
	lit=maxf(0.,lit-dt)
	breath-=dt
	tick_ring(dt,pl)
	next_wave-=dt
	arena.tick(dt)
