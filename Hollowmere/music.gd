extends Node
var g
var cache={}
var tracks=[]
var beds=[]
var volume=[]
var loops=[]
var cooldown=.0
var rng=RandomNumberGenerator.new()
var idx=-1
const THEMES=["realm","danger","battle","guardian"]

func sample(id,looping=false):
	if id in cache: return cache[id]
	var bytes=FileAccess.get_file_as_bytes("res://audio/"+id+".pcm")
	if bytes.size()==0:
		push_error("Missing audio "+id)
		return null
	var audio=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=16000
	audio.stereo=false
	audio.data=bytes
	if looping:
		audio.loop_mode=AudioStreamWAV.LOOP_FORWARD
		audio.loop_end=bytes.size()/2
	cache[id]=audio
	return audio

func setup(game):
	g=game
	for i in 4:
		var player=AudioStreamPlayer.new()
		player.volume_db=-80
		add_child(player)
		tracks.append(player)
		volume.append(0.)
	region(0)

func region(b):
	if idx==b: return
	idx=b
	for key in cache.keys():
		if key.begins_with("realm") or key.begins_with("guardian"): cache.erase(key)
	for i in 4:
		var id=THEMES[i]+(str(b) if i in [0,3] else "")
		var song=sample(id,true)
		tracks[i].stream=song
		tracks[i].volume_db=-80
		volume[i]=0.
		if song: tracks[i].play()
	for n in beds: n.queue_free()
	beds.clear()
	for d in [["fire",Vector3(3.25,.5,13.8)],["fire",Vector3(-2,.6,-34)],["cave",Vector3(0,3,-10)],["cave",Vector3(0,3,-53)],[["water","cave","water","spores","cave","fire","spores"][b],Vector3(5,.15,8)]]:
		var p=AudioStreamPlayer3D.new()
		add_child(p)
		p.position=d[1]
		if b==0 and p.position.z>0: p.position=Vector3(2.47,48.5,202.6) if d[0]=="fire" else Vector3(4,46.,180.)
		p.unit_size=5.
		p.max_distance=25.
		p.stream=sample(d[0],true)
		p.volume_db=-36.
		p.pitch_scale=rng.randf_range(.84,1.07)
		p.play()
		beds.append(p)

func fx(id,p=null,level=.0,pitch=1.):
	if g.opts.sfx<=.001: return
	var a=sample(id)
	if not a: return
	var node
	if p==null: node=AudioStreamPlayer.new()
	else:
		node=AudioStreamPlayer3D.new()
		node.unit_size=6.
		node.max_distance=28.
	add_child(node)
	if p!=null: node.position=p
	node.stream=a
	node.volume_db=linear_to_db(g.opts.sfx)+level+(-13. if id in ["step","pick","wind"] else -6.)
	node.pitch_scale=pitch*rng.randf_range(.97,1.03)
	node.finished.connect(node.queue_free)
	node.play()

func tick(dt):
	var apex=is_instance_valid(g.boss)
	var battle=g.combat>0. and not apex
	var tempo=1.+.061*(g.boss.phase-1) if apex else 1.
	tracks[3].pitch_scale=move_toward(tracks[3].pitch_scale,tempo,dt*.14)
	var tense=false
	if g.player and not battle and not apex:
		for m in g.mobs:
			if g.player.position.distance_to(m.position)<12.: tense=true; break
	var levels=[.03 if apex else .22 if battle else .56,.36 if tense else 0.,.62 if battle else 0.,.59 if apex else 0.]
	var master=g.opts.music*(.55 if g.state=="menu" else 1.)
	for i in 4:
		volume[i]=move_toward(volume[i],levels[i],dt*.31)
		tracks[i].volume_db=linear_to_db(maxf(.00001,volume[i]*master))
	for n in beds: n.volume_db=linear_to_db(maxf(.00001,g.opts.sfx*.26))
	cooldown-=dt
	if cooldown<0.:
		cooldown=rng.randf_range(2.8,6.7)
		var v=Vector3(rng.randf_range(-8.,8.),rng.randf_range(-1.,4.),-6.)
		var id=["drip","chirp","stone","fizz"][rng.randi_range(0,3)]
		if idx==2 and rng.randf()>.5: id="pick"
		if idx==4 and rng.randf()>.5: id="clash"
		fx(id,g.cam.global_position+v,-12.)

func silence():
	for n in get_children():
		if n is AudioStreamPlayer or n is AudioStreamPlayer3D:
			n.stop()
			n.stream=null
	cache.clear()
