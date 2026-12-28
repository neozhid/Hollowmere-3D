extends "res://art.gd"

var deck=0
var canvas=Rect2(70,194,692,464)

func map_floor():
	return w.depths.zone(pl.position) if w.depths!=null else 0

func xy(p):
	return Vector2(p.x,p.z)
func map_scale():
	return [4.2,5.27,3.58][deck] if w.depths!=null else 4.82
func chart(p):
	var z=[153.,81.,-12.][deck] if w.depths!=null else -25.
	if w.index>0 and w.depths!=null: z=[153.,81.,-16.][deck]
	return canvas.get_center()+(xy(p)-Vector2(0,z))*map_scale()
func mark_id():
	return "pin%d_%d"%[w.index,deck]

func pin(pos,erase=false):
	if erase:
		bag.clues.erase(mark_id())
	else:
		var v=(pos-chart(Vector3.ZERO))/map_scale()
		bag.clues[mark_id()]=Vector3(v.x,0,v.y)
	game.save()
func pointer(p,f,sz=11.):
	var outline=PackedVector2Array([p+f*sz,p+f.rotated(2.38)*sz,p-f*sz*.35,p+f.rotated(-2.38)*sz,p+f*sz])
	draw_colored_polygon(outline,BLOOD)
	draw_polyline(outline,Color("ffe0be"),1.34,true)

func foggy(id):
	return not bag.clues.has("room%d.%d"%[id.x,id.y] if w.index==0 else w.depths.room_key(id))
func explored(p):
	if w.depths!=null and p.z>=-9.: return not foggy(w.depths.locate(p))
	return bag.clues.has("walk%d.%d"%[w.index,roundi(p.z/5.)])

func room_path(id):
	var d=w.depths
	var room=d.cells[id]
	var p=chart(d.point(id))
	for side in room.doors:
		var nb=id+side
		var known=nb in d.cells and not foggy(nb) and d.layer(nb)==deck
		var end=p+Vector2(side)*map_scale()*(18. if known else 9.)
		var width=clampf(room.doors[side]*map_scale()*1.57,9.,18.)
		var edge=Color("577672")
		var floor_tint=Color("254649")
		if room.style=="bridge": floor_tint=Color("987755")
		if nb in d.wild.shortcuts.get(id,[]) and known: floor_tint=Color("51ad90")
		if id in d.wild.rooms and nb in d.wild.rooms[id].ids: floor_tint=Color("ad8044")
		stroke(p,end,edge,width+2.)
		stroke(p,end,floor_tint,width)
		if not known:
			if nb not in d.cells and deck==2: continue
			var stairs=nb in d.cells and d.layer(nb)!=deck
			diamond(end.x,end.y,5.,GOLD if stairs else DIM,stairs)
			if stairs: txt("↓" if d.layer(nb)>deck else "↑",end.x+9,end.y+5,15,GOLD,bold)

func room_shape(id):
	var d=w.depths
	var room=d.cells[id]
	if room.style=="bridge": return
	var p=chart(d.point(id))
	var r=room.r*map_scale()*.95
	var contour=PackedVector2Array()
	for i in 12:
		var v=Vector2.RIGHT.rotated(i*PI/6.)
		contour.append(p+v*r*(.94+.09*sin(id.x*9+id.y*3+i*4)))
	var color=Color("24414b") if room.style in ["dark","wet","pool","ford"] else Color("334e48")
	if room.style in ["mine","rails","wheel","lift"]: color=Color("564843")
	draw_colored_polygon(contour,color)
	contour.append(contour[0])
	draw_polyline(contour,Color("789086"),1.26,true)
	if id in d.wild.rooms: ring(p,4.5,GOLD,1.8)
	if room.style=="ford":
		stroke(p-Vector2(r,0),p+Vector2(r,0),Color("348d9b"),7)
		stroke(p-Vector2(0,9),p+Vector2(0,9),GOLD,3)
	if room.style=="fork":
		var door=p-Vector2(0,8.85*map_scale())
		if game.seal_count()<2: stroke(door-Vector2(11,0),door+Vector2(11,0),BLOOD,4)

func old_area():
	var prev=[]
	for i in range(-69,21 if w.depths==null else -8):
		var row=[]
		for s in [-1,1]:
			var x=w.span(i,s) if i<=-18 or w.depths==null else 2.34
			row.append(chart(Vector3(x,0,i)))
		if explored(Vector3(0,0,i)) and not prev.is_empty():
			draw_colored_polygon(PackedVector2Array([prev[0],row[0],row[1],prev[1]]),Color("294643"))
			for j in 2: stroke(prev[j],row[j],Color("719390"),1.32)
		prev=row
	for q in w.cover:
		if explored(q): draw_circle(chart(q),4,FAINT)
	if w.depths==null and explored(Vector3(0,0,8)):
		for s in [-1,1]:
			stroke(chart(Vector3(2*s,0,8)),chart(Vector3(10*s,0,8)),Color("32788c"),18)
		stroke(chart(Vector3(0,0,4)),chart(Vector3(0,0,12)),GOLD,5)
	if explored(Vector3(0,0,-54)) and w.index not in bag.boss_marks:
		var q=chart(Vector3(0,0,-54))
		sigil(q.x,q.y,15,BLOOD)

func symbol(k,p):
	var rec=w.table[k]
	match rec.kind:
		"camp":
			diamond(p.x,p.y,8,TEAL,game.key_for(k) in bag.opened)
			draw_circle(p,2,INK)
		"switch","align":
			if game.access(k) and (w.index!=6 or rec.kind=="align"): ring(p,5,TEAL,2.)
		"seal":
			if game.access(k): diamond(p.x,p.y,7,GOLD)
			else: diamond(p.x,p.y,5,FAINT,false)
		"portal":
			if game.access(k): ring(p,8,P,2.4)
		"wall":
			if game.access(k) and pl.lamp.visible: txt("?",p.x,p.y+6,19,GOLD,bold,1)
		"chest":
			if game.access(k) and (k!="hoard" or not game.access("crack")): rect(p.x-4.,p.y-4.,8,8,BRASS_MAP,GOLD)

const BRASS_MAP=Color("a76841")
func map_page():
	heading(l("Карта печер","Cavern map"),w.uniforms[lang])
	if w.depths!=null:
		for i in 3:
			var names=[l("Верхні гроти","Upper caverns"),l("Розлом","The rift"),l("Коріння й храм","Roots and temple")]
			if w.index!=0: names=[l("Верхні зали","Upper halls"),l("Розвилка","Crossroads"),l("Підземелля","Lower vaults")]
			button("deck/"+str(i),("•  " if map_floor()==i else "")+names[i],70+i*233,140,225,41,i==deck)
	else: spaced(l("ДОСЛІДЖЕНА ЧАСТИНА","CHARTED PATH"),70,169,13,GOLD)
	rect(70,194,692,464,Color("0e2026"),Color("3c5556"))
	for i in range(-8,9):
		stroke(Vector2(416+i*40,195),Vector2(416+i*40,657),Color("1a3236"),.78)
	for i in range(-5,6):
		stroke(Vector2(71,426+i*40),Vector2(761,426+i*40),Color("1a3236"),.78)
	if w.depths!=null:
		for id in w.depths.cells:
			if w.depths.layer(id)==deck and not foggy(id): room_path(id)
		for id in w.depths.cells:
			if w.depths.layer(id)==deck and not foggy(id): room_shape(id)
	if w.depths==null or deck==2: old_area()
	for k in w.table:
		var pos=w.table[k].pos
		if w.depths!=null and w.depths.zone(pos)!=deck: continue
		if explored(pos): symbol(k,chart(pos))
	if bag.clues.has(mark_id()):
		var q=chart(bag.clues[mark_id()])
		ring(q,10.,Color("ee99d1"),2.)
		diamond(q.x,q.y,4.,Color("ee99d1"))
	if map_floor()==deck:
		pointer(chart(pl.position),Vector2(-sin(pl.rotation.y),-cos(pl.rotation.y)))
	txt(l("Пн","N"),111,227,14,GOLD,bold,1)
	diamond(111,247,6,GOLD,false)
	stroke(Vector2(111,237),Vector2(111,261),GOLD,1.3)
	spaced(l("ПОТОЧНА МЕТА","OBJECTIVE"),806,178,13,GOLD)
	prose(game.objective(),806,220,392,23,P,display,31)
	rule(806,290,403)
	for i in 5:
		var y=327+i*33
		if i==0: pointer(Vector2(815,y-5),Vector2.UP,8.)
		elif i==3: ring(Vector2(815,y-5),7,P,1.75)
		elif i==4: rect(810,y-10,10,10,BRASS_MAP,GOLD)
		else: diamond(815,y-5,6,TEAL if i==1 else GOLD)
		txt([l("Ти","You"),l("Багаття","Campfire"),l("Печатка","Seal"),l("Кільце переходу","Portal"),l("Скриня","Chest")][i],841,y,18,DIM)
	spaced(l("ВЛАСНА ПОЗНАЧКА","WAYPOINT"),806,511,13,GOLD)
	prose(l("ЛКМ ставить позначку, ПКМ прибирає. Компас показує напрямок і відстань.","Left-click to mark, right-click to clear. Follow the compass for direction and distance."),806,546,399,17,DIM,ui_font,24)
	txt(l("Зерно світу   ","Seed   ")+str(bag.seed_value),806,646,15,DIM)
	if w.depths!=null:
		txt(l("Глибина   ","Depth   ")+str(maxi(0,roundi(w.spawn_point.y-pl.position.y)))+l(" м"," m"),1208,646,15,TEAL,ui_font,2)
	
func bearing():
	if is_instance_valid(game.boss): return
	var forward=Vector2(-sin(pl.rotation.y),-cos(pl.rotation.y))
	var pin_key="pin%d_%d"%[w.index,map_floor()]
	var p=Vector2(640,36)
	var active_pin=bag.clues.has(pin_key)
	var show_map=w.depths!=null and pl.position.z>=-9.
	if not active_pin and not show_map: return
	rect(530,20,220,36,Color(INK,.54))
	var angle=forward.angle()
	for i in 4:
		var d=Vector2.UP.rotated(i*PI*.5)
		var delta=wrapf(d.angle()-angle,-PI,PI)
		if absf(delta)<1.48:
			txt([l("Пн","N"),l("Сх","E"),l("Пд","S"),l("Зх","W")][i],640+delta*70,44,14,P,bold,1)
	for j in [-1,1]:
		stroke(p+Vector2(0,-11),p+Vector2(j*4,-15),GOLD,1.5)
	if active_pin:
		var dir=xy(bag.clues[pin_key]-pl.position)
		var x=640+clampf(wrapf(dir.angle()-angle,-PI,PI)*70.,-103.,103.)
		diamond(x,51,5,Color("ffaeda"))
		txt(str(roundi(dir.length()))+l(" м"," m"),x,71,15,P,bold,1)
	if not show_map: return
	# Local north-up chart, coterminous with the larger survey.
	var id=w.depths.locate(pl.position)
	if id not in w.depths.cells: return
	var ctr=Vector2(1181,167)
	draw_circle(ctr,61,Color(INK,.68))
	ring(ctr,61,Color(GOLD,.58),1.25)
	var origin1=ctr+(xy(w.depths.point(id)-pl.position))*1.85
	for delta in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		var room=id+delta
		if room not in w.depths.cells or foggy(room): continue
		var q=origin1+Vector2(delta)*33.3
		if q.distance_to(ctr)>50: continue
		for d in w.depths.cells[room].doors:
			var e=q+Vector2(d)*16.65
			if e.distance_to(ctr)<57:
				var nb=room+d
				var tint=Color("56857f") if not foggy(nb) else Color("374c52")
				if nb in w.depths.wild.shortcuts.get(room,[]) and not foggy(nb): tint=TEAL
				if room in w.depths.wild.rooms and nb in w.depths.wild.rooms[room].ids: tint=GOLD
				stroke(q,e,tint,4.2)
				if nb in w.depths.cells and w.depths.layer(room)!=w.depths.layer(nb):
					txt("↓" if w.depths.layer(nb)>w.depths.layer(room) else "↑",e.x,e.y+4,13,GOLD,bold,1)
				elif foggy(nb): diamond(e.x,e.y,2.66,GOLD,false)
		draw_circle(q,8.9,Color("45655f"))
	for k in w.table:
		var rec=w.table[k]
		if rec.kind not in ["camp","seal","portal","chest","wall"]: continue
		var v=xy(rec.pos-pl.position)*1.85
		if v.length()<52 and explored(rec.pos): symbol(k,ctr+v)
	pointer(ctr,forward,7.4)
	txt(l("Пн","N"),1181,122,11,GOLD,bold,1)

