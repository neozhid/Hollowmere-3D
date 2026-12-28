extends RefCounted
## A single lock owns every doorway crossing its contour, including shortcuts.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const BRASS=Color("bc874c")
const GOLD=Color("ffe497")
const MINT=Color("65fce2")
const PALE=Color("c9beef")
const DARK=Color("182333")
enum {CHIME, SILK, MIRROR, BLOOM, FROST, BALANCE, ECHO}
const PUZZLES=[[CHIME,FROST],[SILK,ECHO],[MIRROR,BALANCE],[BLOOM,SILK],[FROST,MIRROR],[BALANCE,CHIME],[ECHO,BLOOM]]
const ORDERS=[[0,2,1],[1,2,0],[2,1,0],[1,0,2],[2,0,1],[0,1,2]]
const MASKS=[3,7,6]
var doors={}
var stages=[]
var time=0.
var tune_time=0.
var playing=null
var chapter

func build(d):
	var a=d.w.get_ref()
	chapter=a.index
	for stage in 2:
		var roll=posmod(a.rng.seed+stage*97+chapter*11,6)
		var key="%d/threshold/%d"%[chapter,stage]
		var mode=PUZZLES[chapter][stage]
		var target=[3,5,6][roll%3]
		var steps=ORDERS[roll].duplicate()
		if mode==ECHO: steps.reverse()
		if mode==SILK: steps=steps.slice(0,2)
		var initial=0
		if mode==FROST: initial=7^MASKS[steps[0]]^MASKS[steps[1]]
		if mode==MIRROR: initial=1+4*(1+roll%3)+16*(1+(roll+1)%3)
		var lock={"key":key,"mode":mode,"order":steps,"value":initial,"initial":initial,"target":target,"open":false,"panels":[]}
		stages.append(lock)
		for id in d.cells:
			if id.y!=d.CUTS[stage] or d.N not in d.cells[id].doors: continue
			var p=d.point(id)-Z*9.+U*d.edge(id,d.N)
			var panel=make_panel(a,p,d.cells[id].doors[d.N],lock)
			lock.panels.append(panel)
			doors[id]=panel

func make_panel(a,p,half,lock):
	var door=a.at(p)
	var rim=a.at(p)
	var hull=door.solid(U*1.94,Vector3(half*2.+.53,5.21,.43))
	var slate=a.rock.lerp(a.floor_tint,.38)
	var trim=[BRASS,PALE,MINT,Color("de976e"),Color("a8d6ef"),Color("f88942"),Color("b695f5")][lock.mode]
	for j in 9:
		var col=slate.darkened(.12 if j%2 else .21)
		door.box(X*(j-4)*half*.224+U*1.91,Vector3(.23*half,4.62,.39),col)
	for side in [-1,1]:
		var post=X*side*half
		rim.rod(post-U*.36,post+U*3.87,.22,.19,slate,7)
		for level in [.24,2.6,3.44]:
			rim.rod(post+U*level,post+U*(level+.13),.25,.26,trim)
		rim.rod(post+U*3.61,U*4.02,.29,.26,slate)
		rim.rod(post+U*3.61+Z*.29,U*4.02+Z*.29,.036,.025,trim)
		door.rod(post+U*.29+Z*.22,U*.07+Z*.22,.052,.047,trim)
		door.rod(post+U*3.32+Z*.22,U*3.64+Z*.22,.045,.041,trim)
	door.box(U*1.89+Z*.22,Vector3(2.84,1.35,.13),DARK)
	door.box(U*2.94+Z*.22,Vector3(2.69,.66,.12),DARK)
	for h in [1.21,2.59,3.31]: door.rod(-X*1.39+U*h+Z*.31,X*1.39+U*h+Z*.31,.032,.032,trim)
	carving(door,lock.mode,trim,half,a.flora)
	var targets=[]
	for j in 3:
		var q=Vector3((j-1)*.9,1.92,.51)
		door.ring(q-Z*.18,.405,.04,trim,[12,8,4,10,6,9,7][lock.mode])
		var dial=door.at(q)
		var glow=dial.at(Vector3.ZERO)
		match lock.mode:
			CHIME:
				dial.rod(-U*.17,U*.23,.26,.12,BRASS,9)
				dial.rod(-U*.19,-U*.12,.31,.27,GOLD,10)
				dial.rod(U*.19,U*.62,.024,.024,BRASS)
				glow.gem(-U*.24,Vector3.ONE*.081,GOLD)
			SILK:
				var strands=1 if j not in lock.order else 2+lock.order.find(j)
				for strand in strands:
					var dx=(strand-(strands-1)*.5)*.23
					dial.rod(Vector3(dx,.65,0),X*dx*.48+U*.16,.019,.014,PALE,4)
				for k in 3:
					dial.rod(-U*(k+.28)*.12,X*(.05-k*.05)-U*(k+1.28)*.12,.012,.01,PALE,4)
				dial.gem(Vector3.ZERO,Vector3(.21,.29,.18),Color("584569"),7,.14)
				for i in strands:
					glow.rod(-X*.17+U*(i*.088-.092)+Z*.19,X*.17+U*(i*.088-.092)+Z*.19,.019,.019,GOLD)
			MIRROR:
				dial.gem(Vector3.ZERO,Vector3(.26,.31,.13),a.flora.lerp(DARK,.79),5)
				glow.rod(Z*.175-X*.16,Z*.175+X*.16,.031,.032,MINT,5)
				glow.tri(X*.314+Z*.175,X*.097+U*.108+Z*.175,X*.097-U*.108+Z*.175,GOLD)
			BLOOM:
				for k in 7:
					var v=X.rotated(Z,k*TAU/7.)
					dial.rod(v*.04,v*.36,.09,.028,a.flora.lerp(BRASS,.46),5)
				glow.gem(Z*.06,Vector3(.15,.15,.16),GOLD,7)
			FROST:
				dial.gem(Vector3.ZERO,Vector3(.22,.33,.22),Color("648db4"),6)
				for k in 6: glow.rod(Z*.24,Z*.24+X.rotated(Z,k*PI/3.)*.25,.024,.01,PALE,5)
			BALANCE:
				dial.rod(U*.61,Vector3.ZERO,.032,.032,BRASS)
				dial.rod(-U*.23,U*.09,.23+.03*j,.13,BRASS,7)
				glow.ring(U*.14+Z*.13,.122,.025,GOLD,9)
			ECHO:
				dial.gem(Vector3.ZERO,Vector3(.27,.36,.18),Color("422c65"),6)
				glow.ring(Z*.21,.16,.025,PALE,3+j)
		dial.finish()
		glow.finish(1.43)
		var lamp=door.at(q-Z*.135)
		lamp.ring(Vector3.ZERO,.38,.041,GOLD if lock.mode==FROST else MINT,14)
		if lock.mode==MIRROR: lamp.rod(-X*.45+Z*.324,X*.45+Z*.324,.022,.022,MINT,5)
		if lock.mode==FROST: lamp.gem(Z*.361,Vector3(.16,.2,.09),Color("ff9a32"),7)
		lamp.finish(1.56)
		var digit=letter(door,q+Z*.28-U*.49,.0038)
		digit.text=str((1<<j) if lock.mode==BALANCE else j+1)
		digit.visible=lock.mode!=SILK
		targets.append({"p":p+q,"dial":dial,"glow":glow,"on":lamp,"digit":digit,"origin":q})
	rim.finish()
	door.finish()
	var text=letter(door,U*2.94+Z*.32,.00365)
	text.visible=false
	a.add_light(p+U*2.92+Z*1.73,a.sun,6.3,2.41)
	return {"mesh":door,"p":p,"hull":hull,"text":text,"targets":targets,"stage":stages.size()-1}

func carving(m,mode,tint,half,leaf):
	var center=U*.74+Z*.31
	for s in [-1,1]:
		var side=X*s
		var root=center+side*minf(1.38,half*.86)
		match mode:
			CHIME,BLOOM:
				var start=root-U*.34
				for i in 6:
					var tip=root-side*(i+1)*.19+U*sin(i*.94)*.14
					m.rod(start,tip,.058,.042,tint.darkened(.39))
					var axis=U*(.21 if i%2 else -.21)-side*.083
					m.rod(tip,tip+axis*.63,.016,.077,leaf,5)
					m.rod(tip+axis*.63,tip+axis,.077,.004,leaf,5)
					if mode==BLOOM: m.gem(tip+Z*.038,Vector3.ONE*.068,tint,5)
					start=tip
			SILK:
				var corner=root-U*.36
				var last=corner
				for i in 6:
					var arm=corner+U*minf(.75,i*.27)-side*maxf(0.,1.23-i*.24)
					m.rod(corner,arm,.013,.008,tint,4)
					for j in range(1,4):
						var t=j*.25
						if i: m.rod(corner.lerp(arm,t),corner.lerp(last,t),.009,.01,tint,4)
					last=arm
			MIRROR,FROST:
				for i in 5:
					var p=root-side*i*.235
					var h=.31+.39*absf(cos(i*.97))
					if mode==FROST: m.rod(p+U*.44,p+U*(.44-h),.147,.004,tint,5)
					else: m.gem(p,Vector3(.12,h*.45,.112),tint.darkened(.094*i),4)
			BALANCE:
				var arm=center+side*.82+U*.18
				m.rod(center,arm,.046,.037,tint)
				for j in [-1,1]: m.rod(arm,arm-U*.39+X*.26*j,.016,.011,tint)
				m.rod(arm-U*.54,arm-U*.39,.086,.31,BRASS,8)
			ECHO:
				for i in 3:
					var r=center+side*(.4+.26*i)
					for j in [-1,1]: m.rod(r+side*.28,r+U*.32*j,.027,.023,tint)
	if mode in [ECHO,MIRROR,CHIME,BALANCE]:
		m.gem(center,Vector3(.16,.32,.125),tint,5)

func letter(node,at,size1):
	var label=Label3D.new()
	node.add_child(label)
	label.position=at
	label.pixel_size=size1
	label.font_size=57
	label.outline_size=9
	label.modulate=GOLD
	return label

func load_progress(bag,camp):
	for i in 2:
		var lock=stages[i]
		lock.value=int(bag.clues.get(lock.key,lock.initial))
		lock.open=bag.clues.get(lock.key+"/done",false) or camp=="haven" or (camp=="village" and i==0) or chapter in bag.boss_marks
		if lock.open: bag.clues[lock.key+"/done"]=true
		refresh(lock,true)

func refresh(lock,instant=false):
	for panel in lock.panels:
		if lock.open:
			panel.hull.collision_layer=0
			if instant: panel.mesh.visible=false
			continue
		for i in 3:
			var t=panel.targets[i]
			var lit=(lock.value & (1<<i))!=0
			match lock.mode:
				CHIME,ECHO,SILK:
					lit=lock.order.find(i)>=0 and lock.order.find(i)<lock.value
					t.dial.position=t.origin-U*(.26 if lit else 0.)
					t.dial.visible=lock.mode!=SILK or not lit
				MIRROR:
					var turns=(lock.value>>(i*2))&3
					t.dial.rotation.z=turns*PI*.5
					lit=turns==0
				BALANCE: t.dial.position=t.origin-U*(.19 if lit else 0.)
				FROST: t.dial.rotation.z=PI*.5 if lit else 0.
			t.on.visible=lit
			t.digit.modulate=MINT if lit else GOLD

func ready_flower(i):
	return sin(time*2.42-i*TAU/3.)>.38

func inscription(g,lock):
	var order=lock.order.duplicate()
	match lock.mode:
		SILK: return g.l("2 нитки, тоді 3","2 strands, then 3")
		MIRROR: return g.l("Усі вістря вправо","All tips to the right")
		BLOOM: return g.l("Спалах у розквіт","Flash in full bloom")
		FROST: return g.l("Зігрій усі три","Warm all three")
		BALANCE: return "%d  /  %d"%[lock.value,lock.target]
		ECHO: order.reverse()
	return "%d   •   %d   •   %d"%[order[0]+1,order[1]+1,order[2]+1]

func nearby(pl):
	for panel in doors.values():
		if stages[panel.stage].open: continue
		var delta=pl.position-panel.p
		if delta.z>=0. and delta.z<10.4 and absf(delta.x)<4.1: return panel
	return null

func guide(g):
	var panel=nearby(g.player)
	if panel==null: return ""
	var lock=stages[panel.stage]
	if not g.player.lamp.visible and lock.mode!=SILK:
		return g.controls.label("lamp")+g.l(" · Прояви напис ліхтарем"," · Reveal the inscription")
	var action=g.controls.label("attack" if lock.mode in [BLOOM,FROST] else "guard")
	return action+" · "+[g.l("Відтвори передзвін","Play the chimes"),g.l("Зірви дві несучі нитки","Sever the two supports"),g.l("Поверни призми крюком","Turn prisms with the hook"),g.l("Спалахни у відкриті квітки","Flash at open flowers"),g.l("Спалах змінює й сусідні руни","A flash also flips neighbours"),g.l("Набери потрібну вагу","Match the weight"),g.l("Відтвори луну у зворотному порядку","Play the echo backwards")][lock.mode]

func tick(g,dt):
	time+=dt
	var heard=false
	for panel in doors.values():
		var lock=stages[panel.stage]
		if lock.open:
			if panel.mesh.visible:
				panel.mesh.position.y+=dt*6.
				if panel.mesh.position.y>panel.p.y+4.7: panel.mesh.visible=false
			continue
		var close=panel.p.distance_squared_to(g.player.position)<110.
		panel.text.visible=close and (g.player.lamp.visible or lock.mode==SILK)
		if not close: continue
		if panel.text.visible: panel.text.text=inscription(g,lock)
		var note=-1
		if panel.text.visible and lock.mode in [CHIME,ECHO] and lock.value==0:
			heard=true
			if playing!=panel:
				playing=panel
				tune_time=0.
			var beat=int(tune_time/.64)%8
			if beat<3:
				note=lock.order[2-beat if lock.mode==ECHO else beat]
				if fmod(tune_time,.64)<dt and is_instance_valid(g.soundscape):
					g.soundscape.fx("pick",panel.targets[note].p,3.,.72+.31*note)
			tune_time+=dt
		for i in 3:
			var t=panel.targets[i]
			if lock.mode==BLOOM:
				t.dial.scale=Vector3.ONE*(1.06 if ready_flower(i) else .48)
				t.glow.visible=ready_flower(i)
			elif lock.mode in [CHIME,ECHO]:
				var pulse=sin(PI*fmod(tune_time,.64)/.64) if note==i else 0.
				t.dial.rotation.z=sin(time*3.+i)*(.1+.22*pulse)
				t.dial.scale=Vector3.ONE*(1.+.24*pulse)
	if not heard: playing=null

func hit(g,origin,dir,reach,method):
	if method not in ["flash","hook"]: return false
	for panel in doors.values():
		var lock=stages[panel.stage]
		if lock.open or g.player.position.z<panel.p.z: continue
		if origin.distance_squared_to(panel.p)>100.: continue
		var pick=-1
		var best=.39
		for i in 3:
			var q=panel.targets[i].p
			var along=(q-origin).dot(dir)
			if along<0. or along>reach+.29: continue
			var error=(origin+dir*along).distance_to(q)
			if error<best and g.clear(g.player.cam.global_position,q):
				best=error
				pick=i
		if pick<0: continue
		if (method=="flash")!=(lock.mode in [FROST,BLOOM]):
			g.toast(guide(g),1.6)
			return true
		activate(g,lock,pick,panel.targets[pick].p)
		return true
	return false

func activate(g,lock,i,p):
	var ok=true
	match lock.mode:
		CHIME,SILK,ECHO:
			ok=i==lock.order[lock.value]
			lock.value=lock.value+1 if ok else 0
			lock.open=lock.value==lock.order.size()
		MIRROR:
			var shift=i*2
			var turns=((lock.value>>shift)+1)&3
			lock.value=(lock.value & ~(3<<shift))|(turns<<shift)
			lock.open=lock.value==0
		BLOOM:
			ok=ready_flower(i)
			if ok: lock.value|=1<<i
			lock.open=lock.value==7
		FROST:
			lock.value^=MASKS[i]
			lock.open=lock.value==7
		BALANCE:
			lock.value^=1<<i
			lock.open=lock.value==lock.target
	g.spark(p,MINT if ok else Color("ff7353"))
	if ok and is_instance_valid(g.soundscape): g.soundscape.fx("pick",p,2.,.72+.31*i)
	elif not ok:
		g.sound("stone",p)
		g.toast(g.l("Зачекай, доки пелюстки відкриються","Wait for the petals to unfold") if lock.mode==BLOOM else g.l("Порядок збився · почни спочатку","Wrong sequence · try again"),1.6)
	g.bag.clues[lock.key]=lock.value
	refresh(lock)
	if lock.open:
		g.bag.clues[lock.key+"/done"]=true
		g.sound("seal",p)
		g.toast(g.l("Шлях на наступний ярус відкрито","Passage to the next tier opened"))
		g.save()

