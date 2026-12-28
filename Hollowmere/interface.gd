extends "res://atlas.gd"
var puzzle=preload("res://runes.gd").new()
const Lore=preload("res://lore.gd")

func refresh(dt):
	t+=dt
	if current=="runes": puzzle.tick(dt)
	fade=minf(1.,fade+dt*5.)
	if game.player:
		pl=game.player
	bag=game.bag
	w=game.world
	lang=opts.lang
	position=(get_viewport().get_visible_rect().size-size)*.5
	queue_redraw()

func page(name1):
	last_menu=current
	current=name1
	bag=game.bag
	pl=game.player
	w=game.world
	lang=opts.lang
	drag=-1
	listening=""
	slider=""
	hits.clear()
	fade=0.
	active=0
	model_box.visible=false
	if current=="title" or current=="slots":
		data=[]
		for i in range(1,4): data.append(bag.read_slot(i))
	if current=="map": deck=map_floor()
	if current=="runes": puzzle.reset(bag.seed_value,w.index)
	if current=="inventory":
		inv_page=0
		category=0
	if current=="journal":
		journal_tab=0
		note_idx=0
	mouse_filter=Control.MOUSE_FILTER_IGNORE if current=="" else Control.MOUSE_FILTER_STOP
	queue_redraw()

func back():
	if listening!="": listening=""; return
	match current:
		"title": return
		"slots","practice": page("title")
		"confirm": page("slots")
		"choose": page("slots")
		"options","map","inventory","journal":
			if origin in ["camp","pause","title"] and (pl or origin=="title"): page(origin)
			elif pl: game.open_page("")
			else: page("title")
		"bindings": page("options")
		"travel": page("camp")
		"ending","complete": game.main_menu()
		_: game.open_page("")

func _draw():
	hits.clear()
	hovered=false
	hover_key=""
	in_preview=false
	if not game: return
	match current:
		"": hud()
		"title": title()
		"slots","confirm": slots()
		"choose": choose()
		"practice": practice_menu()
		"pause","camp": pause()
		"inventory": inventory()
		"map": map_page()
		"runes": rune_page()
		"journal": journal()
		"options": options()
		"bindings": keys()
		"travel": travel()
		"victory","ending","complete": victory()
	model_box.visible=in_preview
	if current!="" and fade<1.: rect(0,0,1280,720,Color(INK,.42*(1.-fade)))
	if current!="" and drag>=0 and drag<bag.stacks.size() and drag_pos.distance_to(mouse)>6.:
		diamond(mouse.x,mouse.y,32,HALF)
		icon(bag.stacks[drag][0],mouse.x,mouse.y)
	if opts.fps: txt(str(Engine.get_frames_per_second())+" FPS",1260,19,13,TEAL,bold,2)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hovered else Control.CURSOR_ARROW

func key_at(p):
	for j in range(hits.size()-1,-1,-1):
		if hits[j][0].has_point(p): return hits[j][1]
	return ""

func listen(e):
	var code=0
	if e is InputEventKey and e.pressed:
		if e.keycode==KEY_ESCAPE: listening=""; return
		code=e.physical_keycode
	if e is InputEventMouseButton and e.pressed and e.button_index in [1,2,3,8,9]: code=-e.button_index
	if code:
		game.controls.rebind(listening,code)
		listening=""
		if not game.in_test: game.controls.persist()
		get_viewport().set_input_as_handled()

func adjust(p):
	for rec in areas:
		if rec[0]!=slider: continue
		var q=clampf((p.x-rec[1])/rec[2],0.,1.)
		opts[slider]=snappedf(lerpf(rec[3],rec[4],q),rec[5])
		if slider in ["scale","distance"]: opts.preset=4
		game.settings()

func _gui_input(e):
	if current=="" or listening!="": return
	if e is InputEventMouseMotion:
		mouse=e.position
		if slider!="": adjust(mouse)
	if not e is InputEventMouseButton: return
	mouse=e.position
	var k=key_at(mouse)
	if current=="map" and canvas.has_point(mouse) and e.pressed and e.button_index in [1,2]:
		pin(mouse,e.button_index==2)
		return
	if e.button_index==2 and e.pressed:
		if current=="inventory" and k.begins_with("stack"):
			active=int(k.get_slice("/",1))
			activate("use")
		else: back()
		return
	if e.button_index!=1: return
	if e.pressed:
		if k.begins_with("slide"):
			slider=k.get_slice("/",1)
			adjust(mouse)
		elif k.begins_with("stack"):
			drag=int(k.get_slice("/",1))
			active=drag
			drag_pos=mouse
		elif k!="":
			game.sound("pick",null,-7)
			activate(k)
	else:
		if slider!="" and not game.in_test: game.controls.persist()
		slider=""
		if current=="inventory" and drag>=0 and drag<bag.stacks.size():
			var id=bag.stacks[drag][0]
			var j=int(k.get_slice("/",1))
			if k.begins_with("stack") and j!=drag:
				bag.swap(drag,j)
				active=mini(j,bag.stacks.size()-1)
			elif k.begins_with("quick") and id<=4: bag.belt[j]=id
			elif k.begins_with("gear"): equip_item(id,j)
		drag=-1

func equip_item(id,j=-1):
	if j!=-1 and DB.items[id][5]!=["weapon","armour","lamp","relic","relic","relic"][j]: return
	bag.equip(id,j)
	pl.hp=minf(pl.hp,bag.max_hp())
	if id in [13,14,15]: pl.outfit()

func activate(k):
	var op=k.get_slice("/",0)
	var v=k.get_slice("/",1)
	var i=int(v)
	match op:
		"back": back()
		"deck": deck=clampi(i,0,2)
		"retry": puzzle.reset(puzzle.seed_id,w.index)
		"tile":
			puzzle.spin(i)
			if puzzle.won:
				game.open_page("")
				game.use_object("crack",true)
				game.sound("seal")
		"practice": page("practice")
		"realm","arena": game.practice_run(i,op=="arena")
		"new","load":
			new_slot=op=="new"
			page("slots")
		"slot":
			slot=i
			if new_slot:
				if data[i-1].is_empty(): begin_choose()
				else: page("confirm")
			elif not data[i-1].is_empty(): game.load_run(i)
		"replace": begin_choose()
		"seed": seed_value=randi_range(10000,999999)
		"start": game.new_game(chosen,slot,seed_value)
		"continue": game.load_run(i)
		"return": game.open_page("")
		"settings": origin=current; page("options")
		"inventory","journal","map": origin=current; page(op)
		"bindings": binding_page=0; page("bindings")
		"main": game.main_menu()
		"quit": game.shutdown()
		"sort": bag.merge_all(); active=0; inv_page=0
		"split":
			if active>=0 and active<bag.stacks.size() and bag.stacks.size()<48: bag.split(active)
		"use":
			if active<0 or active>=bag.stacks.size(): return
			var id=bag.stacks[active][0]
			if id<=4:
				if pl.drink(id): active=mini(active,bag.stacks.size()-1)
			elif id==16: origin=""; page("journal")
			else: equip_item(id)
		"gear":
			if i>=3 or i==1:
				bag.equipped[i]=-1
				pl.hp=minf(pl.hp,bag.max_hp())
		"quick":
			if active>=0 and active<bag.stacks.size() and bag.stacks[active][0]<=4: bag.belt[i]=bag.stacks[active][0]
		"category": category=i; inv_page=0; active=-1
		"pg": inv_page=i; active=-1
		"notes": journal_tab=i; note_idx=0
		"leaf": note_idx=i
		"travel": page("travel")
		"go": game.travel(i,k.get_slice("/",2))
		"save":
			if game.save(): game.toast(l("Збережено","Saved"))
		"craft":
			if bag.count(0)<6 and bag.take(5,2):
				bag.give(0)
				game.save()
				game.sound("drink")
		"lang":
			opts.lang=1-opts.lang
			lang=opts.lang
			if not game.in_test: game.controls.persist()
		"check","quality":
			if op=="check":
				opts[v]=not opts[v]
				if v in ["shadow","fog","dust","light","aa"]: opts.preset=4
			else: game.controls.preset(i)
			game.settings(op=="check" and v=="full")
			if not game.in_test: game.controls.persist()
		"key": listening=v
		"keypage": binding_page=i
		"defaults":
			game.controls.binds=game.controls.defaults.duplicate()
			game.controls.apply_keys()
			if not game.in_test: game.controls.persist()

func begin_choose():
	chosen=0
	seed_value=randi_range(10000,999999)
	page("choose")

func shade():
	for j in 72:
		var a=1.-smoothstep(.23,.98,float(j)/72)
		rect(j*14,0,14.1,720,Color(.013,.044,.056,.89*a))
	for j in 40: rect(0,720-4*(j+1),1280,4,Color(.01,.04,.05,.66*(1.-j/40.)))

func title():
	shade()
	var x=283
	sigil(x,109,31.)
	for s in [-1,1]:
		stroke(Vector2(x+51*s,109),Vector2(x+135*s,109),Color(GOLD,.54))
		diamond(x+135*s,109,3.6)
	txt("Hollowmere",x,223,80,P,display,1,485)
	spaced(l("ПІДЗЕМНІ КОРОЛІВСТВА","THE SUNKEN REALMS"),x,264,14,GOLD,4.,true)
	var choices=[["new",l("Нова мандрівка","New journey")],["practice",l("Тестування","Practice")],["settings",l("Налаштування","Settings")],["quit",l("Вийти","Quit")]]
	var last=""
	var resume=0
	for i in data.size():
		if not data[i].is_empty() and data[i].camp[0]<=game.World.EXPANDED and data[i].time>last:
			resume=i+1
			last=data[i].time
	if resume:
		choices.push_front(["continue/"+str(resume),l("Продовжити","Continue")])
		choices.insert(2,["load",l("Завантажити","Load game")])
	for i in choices.size():
		var a=choices[i]
		var y=335+i*54
		var over=hit(101,y-23,362,47,a[0])
		var lit=over or i==0
		if lit:
			rect(105,y-23,356,46,Color(GOLD,.19 if over else .067))
			for s in [-1,1]:
				rule(105,y+23*s,356,Color(GOLD,.67 if over else .28))
				diamond(x+s*155,y,5.2,GOLD,over)
		txt(a[1],x,y+8,24 if lit else 22,GOLD if lit else P,display,1)
	spaced("BETA   /   "+ProjectSettings.get_setting("application/config/version"),64,677,12,DIM,2.)
	button("lang","UA   /   EN",1094,639,128,40)
	if hit(894,640,174,39,"settings"): txt(l("Звук і графіка","Audio and video"),1061,665,16,P,bold,2)
	else: txt(l("Звук і графіка","Audio and video"),1061,665,16,DIM,ui_font,2)

func practice_menu():
	heading(l("Тестування","Practice"),l("Збереження кампанії не змінюються","Campaign saves stay untouched"))
	for i in range(1,game.World.EXPANDED+1):
		var y=154+(i-1)*87
		var info=DB.biomes[i]
		rule(72,y+72,1134,FAINT)
		diamond(96,y+32,14,Color(info[8]),false)
		txt(str(i),96,y+38,14,GOLD,bold,1)
		txt(info[lang],139,y+28,25,P,display)
		txt(info[2+lang],140,y+55,16,DIM)
		button("realm/"+str(i),l("Від входу","Entrance"),733,y+7,213,47)
		button("arena/"+str(i),l("Перед босом","Boss camp"),962,y+7,235,47,true)

func slots():
	heading(l("Збереження","Save slots"),l("Нова мандрівка","New journey") if new_slot else l("Продовжити","Resume"))
	for i in 3:
		var rec=data[i]
		var y=176+i*139
		var ok=new_slot or (not rec.is_empty() and rec.camp[0]<=game.World.EXPANDED)
		var over=ok and hit(135,y,1010,110,"slot/"+str(i+1))
		rect(135,y,1010,110,Color("1c3037") if over else DUSK,GOLD if over else FAINT)
		txt("0"+str(i+1),178,y+69,33,GOLD,display)
		if rec.is_empty(): txt(l("Вільне місце","Empty slot"),267,y+65,24,DIM,display)
		else:
			txt(DB.biomes[rec.camp[0]][lang],267,y+48,27,P,display)
			txt(DB.weapons[0][lang]+"   ·   "+str(int(rec.elapsed/60))+l(" хв"," min")+"   ·   "+str(rec.boss_marks.size())+" / 7",267,y+83,17,DIM)
			txt(rec.time.replace("T"," "),1055,y+65,18,DIM,ui_font,2)
		if ok: diamond(1103,y+54,10,GOLD,over)
	if current=="confirm":
		hits.clear()
		rect(0,0,1280,720,Color("050c11e6"))
		txt(l("Почати заново в цьому слоті?","Start over in this slot?"),640,300,34,P,display,1)
		txt(l("Попередній прогрес у слоті буде замінено під час старту.","Starting will replace this slot’s progress."),640,348,18,DIM,ui_font,1)
		button("back",l("Скасувати","Cancel"),397,397,230)
		button("replace",l("Нова подорож","New journey"),650,397,230,45,true)

func choose():
	heading(l("Спорядження шукача","The seeker's kit"),l("Дві руки • три інструменти","Two hands • three tools"))
	var steps=[
		["guard",l("Крюк","Hook"),l("Стрілки всередину — підтягни ворога. Назовні — лети до велетня чи кільця.","Inward arrows pull prey. Outward arrows pull you to a heavy foe or ring.")],
		["attack",l("Кинджал","Dagger"),l("Після крюка вдар двічі, доки не згасне золота дуга.","After a pull, land two cuts before the gold arc fades.")],
		["lamp",l("Зміна руки","Swap tools"),l("Заміни кинджал ліхтарем. Атакуй світлом, щоб оглушити ворога й випалити павутину.","Swap the blade for a lantern. Attack with light to stun foes and burn webs.")],
		["jump",l("Політ","Flight"),l("У польоті відпусти крюк стрибком. Приземлися перед наступним зачепом.","Jump to release mid-flight. Land before grappling again.")]]
	for i in steps.size():
		var row=steps[i]
		var y=184+i*107
		diamond(104,y,32,HALF)
		diamond(104,y,32,GOLD,false)
		txt(game.controls.label(row[0]),104,y+6,16,GOLD,bold,1,46)
		txt(row[1],167,y-3,24,P,display)
		prose(row[2],167,y+25,456,16,DIM)
	ring(Vector2(920,320),155,Color(GOLD,.23))
	ring(Vector2(920,320),163,Color(GOLD,.12))
	show_model(0,0,920,320)
	txt(DB.weapons[0][lang],920,535,30,P,display,1)
	button("seed",l("Змінити зерно","Reroll seed")+"   ·   "+str(seed_value),70,616,263,48)
	button("start",l("Спуститися в печери","Enter the caves"),840,616,366,49,true)

func pause():
	shade()
	var camp=current=="camp"
	spaced(l("БІЛЯ ВОГНЮ","BY THE FIRE") if camp else "HOLLOWMERE",88,91,14,GOLD,3.5)
	txt(l("Табір","Camp") if camp else l("Пауза","Paused"),83,165,58,P,display)
	var list1=[["return",l("Повернутися","Resume")],["inventory",l("Спорядження","Inventory")],["map",l("Карта","Map")],["journal",l("Журнал","Journal")],["settings",l("Налаштування","Settings")],["main",l("У головне меню","Main menu")]]
	if camp:
		list1.remove_at(2)
		list1.remove_at(2)
		list1.insert(1,["travel",l("Між таборами","Fast travel")])
		if not game.practice: list1.insert(2,["save",l("Зберегти гру","Save game")])
		if bag.count(5)>=2 and bag.count(0)<6: list1.insert(3,["craft",l("Зварити зілля","Brew a flask")+"   ·   2 "+game.item_name(5).to_lower()])
	for j in list1.size(): button(list1[j][0],list1[j][1],88,204+55*j,329,43,j==0)
	if camp:
		txt(l("Здоров’я та запаси відновлено","Health and flasks restored"),89,627,17,TEAL)
		txt(l("Тест без збереження","Practice · not saved") if game.practice else l("Збережено у слоті ","Saved to slot ")+str(bag.slot) if not game.hint_time>0 else game.hint,89,661,16,DIM,ui_font,0,433)
	else: txt(w.uniforms[lang]+"  ·  "+str(int(bag.elapsed/60))+l(" хв"," min"),89,612,17,TEAL)

func victory():
	rect(0,0,1280,720,Color("08101ad9"))
	sigil(640,153,47)
	if current=="complete":
		txt(l("Забіг завершено","Run complete"),640,321,51,P,display,1)
		txt(l("Тестовий забіг не змінює кампанію.","Practice leaves the campaign untouched.") if game.practice else l("Прогрес збережено.","Progress saved."),640,383,23,TEAL,bold,1)
		txt("%d  %s    ·    %d  %s    ·    %d  %s"%[bag.kills,l("перемог","kills"),bag.deaths,l("смертей","deaths"),int(bag.elapsed/60),l("хв","min")],640,438,20,P,ui_font,1)
		button("main",l("Головне меню","Main menu"),474,540,332,53,true)
	elif current=="ending":
		spaced(l("СІМ ПЕЧАТОК ЗНЯТО","SEVEN SEALS BROKEN"),640,258,17,GOLD,4,true)
		txt(l("Світанок над печерами","Dawn above the caverns"),640,345,57,P,display,1)
		txt(l("Ти повернув світло у підземні королівства.","You brought light back to the sunken realms."),640,398,24,P,slant,1)
		txt("%d / 7    ·    %d %s    ·    %d %s"%[bag.boss_marks.size(),bag.kills,l("перемог","kills"),int(bag.elapsed/60),l("хв","min")],640,459,18,TEAL,ui_font,1)
		button("main",l("Головне меню","Main menu"),474,540,332,53,true)
	else:
		spaced(l("ЗДОБУТО ЗДІБНІСТЬ","ABILITY ACQUIRED"),640,255,15,GOLD,4,true)
		var a=DB.abilities[w.index]
		txt(a[lang],640,341,55,P,display,1)
		txt(a[2+lang],640,393,23,TEAL,bold,1)
		txt(l("За ареною відкрилося кільце переходу.","The passage ring beyond the arena is open."),640,460,22,P,slant,1)
		button("return",l("Продовжити","Continue"),474,540,332,53,true)

func inventory():
	heading(l("Спорядження","Inventory"),l("Перетягуй предмети на спорядження або клавіші 1–5","Drag items to gear or shortcuts 1–5"))
	var labels=[l("Усе","All"),l("Зброя","Arms"),l("Броня","Gear"),l("Артефакти","Relics"),l("Зілля","Potions"),l("Матеріали","Materials"),l("Ключі","Keys"),l("Записки","Notes")]
	for i in labels.size():
		button("category/"+str(i),labels[i],68+i*95,145,90,36,i==category)
	var indices=[]
	for i in bag.stacks.size():
		var item_id=bag.stacks[i][0]
		var cat=DB.items[item_id][5]
		if category==0 or cat==["","weapon","armour","relic","potion","material","key","note"][category] or (category==2 and cat=="lamp"): indices.append(i)
	if not indices.is_empty() and active not in indices: active=indices[0]
	if indices.is_empty(): active=-1
	if inv_page*16>=indices.size(): inv_page=0
	for j in 16:
		var x=69+92*(j%8)
		var y=205+int(j/8)*89
		var i=inv_page*16+j
		var on=i<indices.size()
		var n=indices[i] if on else -1
		var over=on and hit(x,y,82,80,"stack/"+str(n))
		rect(x,y,82,80,DUSK if not over else FAINT,GOLD if on and n==active else Color("35464c"))
		if on:
			var a=bag.stacks[n]
			icon(a[0],x+41,y+38,22.)
			if a[0] in bag.equipped: diamond(x+11,y+11,4,TEAL)
			if a[1]>1: txt("×"+str(a[1]),x+75,y+71,14,P,bold,2)
	button("sort",l("Сортувати й скласти","Sort and stack"),69,386,214,36)
	if indices.size()>16:
		for i in ceili(indices.size()/16.): button("pg/"+str(i),str(i+1),298+i*49,386,44,36,i==inv_page)
	spaced(l("НА ПЕРСОНАЖІ","EQUIPPED"),68,469,13,GOLD)
	var eq=[l("Зброя","Arms"),l("Броня","Armour"),l("Ліхтар","Lamp"),"I","II","III"]
	for i in 6:
		var x=69+i*93
		var over=hit(x,487,81,74,"gear/"+str(i))
		rect(x,487,81,74,DUSK,TEAL if over else FAINT)
		icon(bag.equipped[i],x+40,524,20.)
		txt(eq[i],x+40,582,14,DIM,ui_font,1)
	spaced(l("ШВИДКИЙ ДОСТУП","SHORTCUTS"),68,642,12,GOLD,2)
	for i in 5:
		var x=291+i*65
		var over=hit(x,609,60,58,"quick/"+str(i))
		rect(x,609,60,58,DUSK,TEAL if over else FAINT)
		icon(bag.belt[i],x+32,640,15.)
		txt(str(i+1),x+6,625,13,GOLD)
	rule(845,487,370)
	if active<0: return
	var a=bag.stacks[active]
	var id=a[0]
	var record=DB.items[id]
	if id>=13 and id<=15 or id in range(8,13):
		ring(Vector2(1030,276),119,Color(GOLD,.24))
		show_model(bag.weapon,id-13 if id>=13 else 0,1030,276,id if id<13 else -1)
	else: icon(id,1030,268,87.)
	txt(game.item_name(id),1030,443,31,P,display,1,360)
	var line1=l("У сумці","Carried")+"  ×"+str(bag.count(id))
	if id in [13,14,15]:
		var d=DB.weapons[bag.weapon][2]
		line1=l("Сила","Power")+"   %d  →  %d"%[roundi(d*bag.power()),roundi(d*[1.,1.22,1.4][id-13])]
	txt(line1,1030,472,17,TEAL,bold,1)
	prose(record[2+lang],852,521,357,18,DIM)
	if record[5] in ["relic","armour","weapon","potion","note"]:
		var action=l("Використати","Use") if id<=4 else l("Читати","Read") if id==16 else l("Зняти","Unequip") if (id in bag.equipped and id<13) else l("Спорядити","Equip")
		button("use",action,852,615,182,45,true)
	if a[1]>1 and bag.stacks.size()<48: button("split",l("Розділити","Split"),1047,615,157)

func travel():
	heading(l("Між таборами","Fast travel"),l("Вибери відкрите вогнище","Choose a lit fire"))
	for i in 7:
		var y=151+i*72
		txt(DB.biomes[i][lang] if i in bag.visited else "·  ·  ·",143,y+33,24,P if i in bag.visited else DIM,display)
		for j in 3:
			var id=["home","village","haven"][j]
			if str(i)+"/"+id in bag.opened:
				button("go/%d/%s"%[i,id],[l("На вході","Entrance"),l("Поселення","Village") if i==0 else l("Привал","Rest stop"),l("Біля арени","Arena")][j],608+j*199,y,187,49,bag.camp==[i,id])

func journal():
	heading(l("Журнал","Journal"))
	for i in 3: button("notes/"+str(i),[l("Записки","Notes"),l("Бестіарій","Bestiary"),l("Здібності","Abilities")][i],68+i*241,152,231,45,i==journal_tab)
	var list1=[bag.notes,bag.seen,bag.abilities][journal_tab]
	if list1.is_empty():
		txt(l("Нові записи з’являться під час подорожі.","New entries will appear as you travel."),70,271,24,DIM,slant)
		return
	var id=list1[note_idx]
	for j in range(int(note_idx/8)*8,mini(int(note_idx/8)*8+8,list1.size())):
		var n=list1[j]
		var name1=""
		if journal_tab==0: name1=DB.biomes[n][lang]
		elif journal_tab==1: name1=DB.creatures[n][lang] if n<26 else DB.biomes[n-26][2+lang]
		else: name1=DB.abilities[n][lang]
		button("leaf/"+str(j),name1,68,228+46*(j%8),325,39,note_idx==j)
	if note_idx>=8: button("leaf/"+str(int(note_idx/8)*8-1),"‹",68,616,81)
	if int(note_idx/8)*8+8<list1.size(): button("leaf/"+str(int(note_idx/8)*8+8),"›",310,616,81)
	if journal_tab==0:
		spaced(l("ЩОДЕННИК КАРТОГРАФА","MAPMAKER’S LOG"),468,266,14,GOLD)
		prose(Lore.PAGES[id][lang],466,321,665,26,P,slant,39)
	elif journal_tab==1:
		var a=DB.creatures[id] if id<26 else DB.biomes[id-26]
		txt(a[lang if id<26 else 2+lang],465,284,35,P,display)
		if id<26:
			txt(l("Здоров’я   ","Health   ")+str(a[2])+l("      Удар   ","      Damage   ")+str(a[4]),465,341,20,TEAL)
			var style=[l("Зближується для удару. Слідкуй за червоним колом.","Closes in for a strike. Watch the red ring."),l("Атакує здалеку. Зблизься або знайди укриття.","Attacks at range. Close in or find cover."),l("Вистежує жертву згори. Пильнуй склепіння.","Hunts from above. Watch the ceiling.")][a[7]]
			prose(style,465,398,625,22,DIM,ui_font,34)
		else: prose(a[11+lang],465,363,625,22,TEAL,ui_font,34)
	else:
		txt(DB.abilities[id][lang],465,284,35,P,display)
		txt(DB.abilities[id][2+lang],465,344,21,TEAL)
		txt(DB.biomes[id][2+lang],465,396,22,DIM,slant)

func slider_row(k,text,x,y,lo,hi,step,digits=0):
	txt(text,x,y,17,P)
	var v=opts[k]
	var s=str(roundi(v*10000.)) if digits==3 else str(snappedf(v,.01)) if digits==2 else str(roundi(v*100))+"%" if digits==1 else str(roundi(v))
	txt(s,x+483,y,17,TEAL,bold,2)
	areas.append([k,x,483,lo,hi,step])
	var over=hit(x,y+3,483,25,"slide/"+k)
	var f=inverse_lerp(lo,hi,v)
	rect(x,y+14,483,3,FAINT)
	rect(x,y+14,483*f,3,GOLD)
	diamond(x+483*f,y+15.5,8 if over else 6,GOLD)

func opt(k,s,x,y):
	var over=hit(x,y-24,228,35,"check/"+k)
	diamond(x+9,y-6,8,GOLD if over or opts[k] else DIM,opts[k])
	txt(s,x+29,y,17,P if opts[k] else DIM,ui_font,0,198)

func options():
	heading(l("Налаштування","Settings"))
	areas.clear()
	spaced(l("ЗОБРАЖЕННЯ","GRAPHICS"),71,172,13,GOLD)
	spaced(l("КАМЕРА І ЗВУК","CAMERA AND SOUND"),707,172,13,GOLD)
	for i in 5:
		if i==4 and opts.preset!=4: continue
		button("quality/"+str(i),["Low","Medium","High","Ultra","Custom"][i],70+99*i,196,92,37,opts.preset==i)
	slider_row("scale",l("Масштаб рендерингу","Render scale"),71,274,.55,1.2,.05,1)
	slider_row("distance",l("Дальність огляду","View distance"),71,333,36.,128.,1.)
	var names=[l("Тіні ліхтаря","Lamp shadows"),l("Освітлення","Lighting"),l("Туман","Fog"),l("Частинки","Particles"),l("Згладжування","Antialiasing"),l("Повний екран","Fullscreen"),"FPS"]
	for j in 7: opt(["shadow","light","fog","dust","aa","full","fps"][j],names[j],71+j%2*260,407+int(j/2)*46)
	slider_row("fov",l("Кут огляду","Field of view"),708,217,60.,104.,1.)
	slider_row("sense",l("Чутливість миші","Sensitivity"),708,276,.0006,.0055,.0001,3)
	slider_row("music",l("Музика","Music"),708,335,0.,1.,.01,1)
	slider_row("sfx",l("Звуки","Effects"),708,394,0.,1.,.01,1)
	opt("bob",l("Хитання камери","Head bob"),708,462)
	opt("shake",l("Тряска екрана","Shake"),964,462)
	button("bindings",l("Керування","Key bindings"),708,510,481,46)
	button("lang",l("Мова    ·    Українська","Language    ·    English"),708,568,481,46)
	txt(l("Зміни зберігаються автоматично","Changes are saved automatically"),70,655,17,DIM)
	button("back",l("Готово","Done"),966,632,223,43,true)

func keys():
	heading(l("Керування","Controls"))
	for j in 2: button("keypage/"+str(j),[l("Персонаж","Character"),l("Бій та предмети","Combat and items")][j],70+j*241,149,232,42,j==binding_page)
	var binds=game.controls.binds.keys()
	for i in range(binding_page*14,mini(binds.size(),binding_page*14+14)):
		var k=binds[i]
		var x=72+582*(int((i%14)/7))
		var y=220+55*(i%7)
		txt(Lore.KEYS[i][lang],x,y+28,18,P)
		button("key/"+k,game.controls.label(k),x+365,y,159,39)
	button("defaults",l("Типові клавіші","Reset bindings"),70,626,235,43)
	if listening!="":
		rect(0,0,1280,720,Color("071117eb"))
		txt(l("Натисни нову клавішу або кнопку миші","Press a key or mouse button"),640,343,33,GOLD,display,1)
		txt(l("Esc скасовує зміну","Esc cancels"),640,408,19,DIM,ui_font,1)

func gauge(x,y,wide,h,value,c):
	rect(x-1,y-1,wide+2,h+2,Color("071319d9"),Color("8e957f"))
	rect(x+2,y+2,maxf(0,(wide-4)*clampf(value,0,1)),h-4,c)
	if value>.03: rule(x+2,y+2,(wide-4)*clampf(value,0,1),Color(WHITE,.41))

func hud():
	if not pl or not is_instance_valid(pl): return
	var danger=game.combat>0 or pl.hp<bag.max_hp()
	for i in 16:
		var k=.55*pow(1.-i/16.,2.)
		rect(0,i*7,1280,7.2,Color(INK,k))
		rect(0,713-i*7,1280,7.2,Color(INK,k*.86))
		if pl.slow>0.:
			rect(i*8,0,8,720,Color(TEAL,k*.37))
			rect(1272-i*8,0,8,720,Color(TEAL,k*.37))
		if pl.flash>0 or pl.heal>0:
			var col=Color(BLOOD if pl.flash>0 else TEAL,k*maxf(pl.flash,pl.heal)*2.8)
			rect(i*11,0,11,720,col)
			rect(1269-i*11,0,11,720,col)
			rect(0,i*6,1280,6,col)
			rect(0,714-i*6,1280,6,col)
	diamond(58,57,29,HALF)
	diamond(58,57,27,GOLD,false)
	emblem(pl.kind,58,57,17,GOLD)
	gauge(96,39,205,14,pl.hp/bag.max_hp(),BLOOD)
	txt("%s / %s"%[ceili(pl.hp),bag.max_hp()],311,51,15,P,bold)
	gauge(96,61,166,9,pl.stamina/100.,Color("80d092"))
	if pl.kind in [1,2] or pl.mp<99.9: gauge(96,77,166,9,pl.mp/100.,Color("67bfff"))
	var y=110
	if w.index in [4,5] and w.depths!=null and w.depths.pressure>.01:
		txt(l("Мороз","Frost") if w.index==4 else l("Жар","Heat"),39,y,16,P,bold)
		gauge(110,y-11,127,9,w.depths.pressure,TEAL if w.index==4 else BLOOD)
		y+=24
	var effects1=[["venom","Отрута","Poison"],["web","Павутина","Webbed"],["cold","Холод","Frost"],["fury","Бурштин","Amber"],["burn","Горіння","Burn"],["absorb","Поглинання","Absorption"],["slow","Зсув часу","Time slip"]]
	for a in effects1:
		if pl.get(a[0])>0.:
			txt(a[lang+1]+"  "+str(ceili(pl.get(a[0]))),39,y,16,GOLD,bold)
			y+=21
	var fight=is_instance_valid(game.boss)
	if fight:
		var b=game.boss
		txt(b.title(),640,42,22,P,display,1)
		if b.region!=3: gauge(406,54,468,13,b.hp/b.top,Color("bd5372"))
		var panel_w=clampf(bold.get_string_size(game.objective(),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+52.,238.,634.)
		rect(640-panel_w*.5,71,panel_w,28,Color(.026,.038,.065,.78))
		txt(("◇ " if b.immune else "")+game.objective(),640,91,16,GOLD if b.immune else TEAL,bold,1,610)
		encounter_hud(b)
	else:
		txt(w.uniforms[lang],1238,47,22,P,display,2)
		txt(game.objective(),1238,75,16,GOLD,bold,2,479)
	bearing()
	var mid=Vector2(640,360)
	if pl.damage_dir!=Vector3.ZERO and pl.flash>0:
		var v=pl.basis.inverse()*pl.damage_dir
		var ang=Vector2(v.x,v.z).angle()
		draw_arc(mid,91.,ang-.38,ang+.38,24,Color(BLOOD,minf(1.,pl.flash*3.)),5.,true)
	if pl.kind==0 and (pl.recovery>0 or pl.cable.active):
		draw_arc(mid,17,0,TAU*clampf(pl.recovery/.69,.05,1.),30,TEAL,1.5,true)
	draw_circle(mid,2.2,WHITE)
	for i in 4:
		var d=Vector2.RIGHT.rotated(PI*.5*i)
		stroke(mid+d*6,mid+d*11,Color(P,.94),1.6)
		if pl.hitmark>0.:
			var a=d.rotated(.785)
			stroke(mid+a*10,mid+a*19,GOLD,2.9)
	if game.target_time>0. and is_instance_valid(game.target) and not game.target.is_boss:
		var m=game.target
		txt(m.title(),640,421,16,P,bold,1)
		gauge(563,432,154,8,m.hp/m.top,BLOOD)
	var prompt=game.action_hint()
	if prompt!="":
		var w1=ui_font.get_string_size(prompt,0,-1,18).x+93.
		rect(640-w1*.5,499,w1,44,HALF)
		diamond(667-w1*.5,521,15,GOLD,false)
		var action="use"
		if game.focus==null and game.nearby.begins_with("switch_"):
			if w.index in [3,4]: action="attack" if pl.lamp.visible else "lamp"
			if w.index in [1,5]: action="guard"
		txt(game.controls.label(action),667-w1*.5,527,15,GOLD,bold,1,26)
		txt(prompt,696-w1*.5,527,18,P)
	if game.hint_time>0 and not (fight and game.hint==game.objective()):
		var h=game.hint
		var w1=minf(792,ui_font.get_string_size(h,0,-1,18).x+72)
		rect(640-w1*.5,124,w1,46,HALF)
		diamond(656-w1*.5,147,3.5)
		diamond(624+w1*.5,147,3.5)
		txt(h,640,153,18,P,ui_font,1,w1-52)
	if danger or fight or bag.elapsed<18. or game.hint_time>0:
		for i in 5:
			var x=512+i*64
			rect(x-27,633,54,54,HALF,Color(GOLD,.53))
			var id=bag.belt[i]
			icon(id,x,661,15)
			if pl.sip>0.:
				rect(x-25,684-48*clampf(pl.sip/2.15,0.,1.),50,48*clampf(pl.sip/2.15,0.,1.),Color(.056,.1,.14,.65))
			txt(game.controls.label("slot"+str(i+1)),x-22,649,12,DIM,bold)
			txt(bag.count(id),x+23,682,13,P,bold,2)
	if pl.hook_hint!=0 and not pl.cable.active:
		var sign1=signi(pl.hook_hint)
		var ready=pl.travel_cd<=0 and not pl.air_hook and pl.stamina>=18. if pl.hook_hint==2 else pl.hook_cd<=0 and pl.stamina>=9.
		var tint=(GOLD if sign1>0 else TEAL) if ready else DIM
		for s in [-1,1]:
			var tip=mid+Vector2(s*(20+sign1*3),0)
			for dy in [-5,5]: stroke(tip,tip+Vector2(-s*sign1*6,dy),tint,2.)
	if pl.lamp.visible: icon(7,55,654,18.)
	else: emblem(4,55,654,16,GOLD)
	if pl.mark_time>0 and pl.marked!=null and is_instance_valid(pl.marked.get_ref()):
		var f=pl.mark_time/(1.32 if pl.link_stage==1 else .62)
		draw_arc(mid,27,-PI*.5,-PI*.5+TAU*f,36,GOLD,3.,true)
		txt("×1.67" if pl.link_stage==1 else "×2.15",640,324,15,GOLD,bold,1)
	txt(game.controls.label("lamp"),83,660,15,GOLD,bold)
	var sx=121
	for it in [["dodge",pl.dodge_cd,true],["guard",pl.travel_cd if pl.hook_hint==2 else pl.hook_cd,true],["slow",pl.spell,3 in bag.abilities],["absorb",pl.absorb_cd,5 in bag.abilities]]:
		if not it[2]: continue
		var name1=game.controls.label(it[0])
		txt(name1,sx,661,15,TEAL if it[1]<=0 else DIM,bold,0,41)
		sx+=maxi(23,name1.length()*12)
		if it[1]>0:
			txt("%.1f"%it[1],sx,661,13,GOLD,bold)
			sx+=39
		sx+=9
	if pl.sip>0.: gauge(490,694,310,3,1.-pl.sip/1.12,GOLD)
	if bag.elapsed<13. and not fight:
		var tips=l("%s  Взаємодія    ·    %s  Сумка    ·    %s  Карта    ·    %s  Ривок","%s  Interact    ·    %s  Inventory    ·    %s  Map    ·    %s  Dodge")%[game.controls.label("use"),game.controls.label("pack"),game.controls.label("map"),game.controls.label("dodge")]
		txt(tips,640,606,16,P,bold,1)
	if game.state=="travel" or game.fades>0.:
		var shade=smoothstep(0.,.4,.42-game.travel_time) if game.state=="travel" else smoothstep(0.,.72,game.fades)
		rect(0,0,1280,720,Color(INK,shade))
		if game.pending_scene>=0:
			var ink=smoothstep(.36,.94,shade)
			diamond(640,308,16,Color(GOLD,ink),false)
			diamond(640,308,6,Color(TEAL,ink))
			txt(DB.biomes[game.pending_scene][lang],640,383,44,Color(P,ink),display,1)
	if game.state=="dead":
		rect(0,0,1280,720,Color("190b13da"))
		txt(l("Вогонь кличе назад","The fire calls you back"),640,340,48,P,display,1)
		txt(l("Зброю та здібності збережено","Your weapons and abilities remain"),640,402,20,GOLD,ui_font,1)

func vault_point(i):
	var center=Vector2(385,393)
	if puzzle.kind==6:
		if i==8: return center
		return center+Vector2.UP.rotated(i*PI*.25)*207.
	var unit=420./puzzle.side
	return center+(Vector2(puzzle.coord(i))-Vector2.ONE*(puzzle.side-1)*.5)*unit

func rune_page():
	var mode=puzzle.kind
	var unit=420./puzzle.side
	var r=unit*.46
	var accent=w.aura.lightened(.21)
	heading(puzzle.NAMES[mode][lang],w.uniforms[lang])
	if mode in [0,2]:
		for is_start in [true,false]:
			var d=Vector2(puzzle.STEP[puzzle.incoming if is_start else puzzle.outgoing])
			var p=vault_point(puzzle.start if is_start else puzzle.target)
			var c=GOLD if is_start else TEAL
			stroke(p+d*r,p+d*(r+29),c,4.)
			diamond(p.x+d.x*(r+35),p.y+d.y*(r+35),11,c,is_start)
	elif mode==6:
		ring(vault_point(8),230,Color(accent,.18))
		for j in puzzle.links.size():
			var pair=puzzle.links[j]
			var used=j in puzzle.path
			stroke(vault_point(pair[0]),vault_point(pair[1]),GOLD if used else FAINT,4 if used else 2)
	for i in puzzle.cells.size():
		var p=vault_point(i)
		var v=puzzle.cells[i]
		var size1=29. if mode==6 else r
		var hot=hit(p.x-size1,p.y-size1,size1*2.,size1*2.,"tile/"+str(i))
		var c=GOLD if i in puzzle.path else DIM
		if mode!=6: rect(p.x-r,p.y-r,2*r,2*r,Color(accent,.11) if hot else DUSK,accent if hot else FAINT)
		match mode:
			0:
				for k in puzzle.ends(i):
					var q=p+Vector2(puzzle.STEP[k])*unit*.5
					stroke(p,q,Color(c,.16),13.)
					stroke(p,q,c,3.)
				diamond(p.x,p.y,16,INK)
				diamond(p.x,p.y,15,c,false)
				diamond(p.x,p.y,7,c)
			1:
				if i==4: sigil(p.x,p.y,33,accent)
				elif i in puzzle.marked or i in puzzle.path:
					var color=GOLD if i in puzzle.path else accent
					for k in v+2:
						var a=Vector2.UP.rotated(TAU*k/(v+2))
						stroke(p+a*34,p+a.rotated(TAU/(v+2))*34,color,3.)
					diamond(p.x,p.y,6,color)
				else:
					for j in 5:
						var y=(j-2)*14.
						var dx=26.-absf(y)*.46
						stroke(p+Vector2(-dx,y-6),p+Vector2(dx,y+6),DIM,3)
					diamond(p.x,p.y,42,FAINT,false)
			2:
				if v:
					var d=Vector2(1,1 if v==1 else -1)*29.
					stroke(p-d,p+d,accent,6)
					for k in [-1,1]: diamond(p.x+d.x*k,p.y+d.y*k,6,WHITE)
				elif i in puzzle.goals: diamond(p.x,p.y,20,c,i in puzzle.path)
			3:
				var col=accent if v else FAINT
				if v: draw_circle(p,44.,Color(col,.12))
				draw_arc(p,27.,PI,TAU,22,col,4.,true)
				stroke(p-Vector2(27,0),p+Vector2(27,0),col,3.)
				for s in [-1,1]: stroke(p+Vector2(s*5,0),p+Vector2(s*11,25),col,3.)
				diamond(p.x,p.y-12,5,col)
			4:
				if v:
					diamond(p.x,p.y,24.,FAINT)
					diamond(p.x,p.y,18.,DUSK,false)
				elif i==puzzle.cursor:
					for j in 6:
						var a=Vector2.UP.rotated(j*PI/3.)
						stroke(p,p+a*24.,WHITE,3)
						stroke(p+a*12.,p+a*12.+a.rotated(.75)*11.,WHITE,2.)
				elif i==puzzle.target: sigil(p.x,p.y,21,GOLD)
				elif (i%5==puzzle.cursor%5 or int(i/5)==int(puzzle.cursor/5)): draw_circle(p,3.,TEAL)
			5:
				if i in puzzle.path:
					diamond(p.x,p.y,47.,Color(w.sun,.29))
					diamond(p.x,p.y,46.,GOLD,false)
				txt(v,p.x,p.y+13,38,c,display,1)
			6:
				draw_circle(p,19.,INK)
				var col=GOLD if i==puzzle.cursor else TEAL if hot else DIM
				ring(p,19.,col)
				if i==puzzle.cursor: ring(p,24.+sin(t*4.)*2.,GOLD)
				diamond(p.x,p.y,10.,col,i==puzzle.cursor)
	if mode==2:
		for piece in puzzle.traced:
			var p=vault_point(piece[0])
			for k in [piece[1],piece[2]]:
				var q=p+Vector2(puzzle.STEP[k])*unit*.5
				stroke(p,q,Color(GOLD,.18),10.)
				stroke(p,q,GOLD,3.)
	if mode==5:
		for i in 6:
			var p=vault_point(i*3+2 if i<3 else i+3)+(Vector2.RIGHT if i<3 else Vector2.DOWN)*117.
			var val=puzzle.heat(i)
			var goal=puzzle.goals[i]
			txt("%d / %d"%[val,goal],p.x,p.y+6,19,TEAL if val==goal else BLOOD if val>goal else GOLD,bold,1)
	sigil(975,221,39,accent)
	spaced(l("ЗАМОК СХОВКУ","VAULT SEAL"),780,319,15,GOLD,3)
	prose(puzzle.HINTS[mode][lang],780,366,399,21,P,ui_font,31)
	txt(l("Ходи  ","Moves  ")+str(puzzle.moves),780,539,19,TEAL,bold)
	button("retry",l("Почати заново","Restart puzzle"),780,568,286,47)

func encounter_hud(b):
	if b.region==3:
		for h in b.arena.hearts:
			var x=408+h.id*159
			var col=b.arena.TINT[h.id] if h.alive else DIM
			gauge(x,55,146,11,3.*h.health/b.top,col)
			rect(x-2,101,150,23,HALF)
			txt(b.arena.TITLES[h.id][lang],x+73,118,14,col,bold,1)
		var inh=b.arena.inhaling()
		var c=GOLD if inh else TEAL
		var f=b.arena.rhythm/b.arena.LUNG
		rect(553,560,174,47,HALF)
		txt(l("Вдих","Inhale") if inh else l("Видих","Exhale") if b.arena.exhaling() else "· · ·",640,581,16,c,bold,1)
		rule(568,594,144,DIM)
		rule(588,594,69,GOLD)
		diamond(568+f*144,594,5,c)
	elif b.region==2 and b.immune:
		gauge(545,108,190,6,b.arena.charge,TEAL if b.arena.aligned else GOLD)
	if b.region>=4 and b.arena.meter>0.:
		gauge(545,108,190,6,clampf(b.arena.meter,0.,1.),b.arena.accent)
	for a in b.devices:
		if a.get("hidden",false): continue
		if pl.cam.is_position_behind(a.p): continue
		var p=pl.cam.unproject_position(a.p)
		if p.y<154 or p.y>601 or p.x<26 or p.x>1254: continue
		var col=GOLD
		if b.region==1 and b.arena.active!=a.id: continue
		if b.region==2:
			col=TEAL if not a.turns else GOLD
			txt("I" if a.id==0 else "II",p.x,p.y-59,18,col,bold,1)
		if b.region==3:
			col=b.arena.TINT[a.id]
			if not a.broken and (a.growth<1. or not b.arena.inhaling()): col=DIM
		diamond(p.x,p.y-41,6,col,false)
