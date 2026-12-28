extends RefCounted
const DB = preload("res://content.tres")
var stacks=[]
var equipped=[13,-1,7,-1,-1,-1]
var belt=[0,1,2,3,4]
var notes=[]
var seen=[]
var abilities=[]
var boss_marks=[]
var clues={}
var opened=[]
var visited=[]
var history=[]
var seed_value=0
var weapon=0
var camp=[0,"home"]
var slot=1
var kills=0
var elapsed=0.
var deaths=0
var slot_prefix="run093"
var previous_prefix="run07"
const FIELDS=["stacks","equipped","belt","notes","seen","abilities","boss_marks","clues","opened","visited","history","seed_value","weapon","camp","slot","kills","elapsed","deaths"]

func start(k,id,seed_number):
	seed_value=seed_number
	weapon=0
	slot=id
	stacks=[[0,4],[1,2],[2,2],[3,1],[4,1],[13,1],[7,1]]
	visited=[0]
	opened=["0/home"]

func count(id):
	var sum=0
	for a in stacks:
		if a[0]==id: sum+=a[1]
	return sum

const LIMITS=[6,4,4,3,3,8]

func full(id):
	return id>=0 and id<LIMITS.size() and count(id)>=LIMITS[id]

func give(id,n=1):
	if id<0 or id>=DB.items.size(): return
	if id<LIMITS.size():
		n=mini(n,LIMITS[id]-count(id))
		if n<=0: return
	for a in stacks:
		if a[0]==id:
			a[1]+=n
			return
	stacks.append([id,n])

func take(id,n=1):
	if count(id)<n: return false
	for i in range(stacks.size()-1,-1,-1):
		var a=stacks[i]
		if a[0]!=id: continue
		var k=mini(a[1],n)
		a[1]-=k
		n-=k
		if a[1]<=0: stacks.remove_at(i)
		if n<=0: return true
	return true

func merge_all():
	var old=stacks
	stacks=[]
	for a in old:
		var found=false
		for b in stacks:
			if b[0]==a[0]: b[1]+=a[1]; found=true; break
		if not found: stacks.append(a)
	stacks.sort_custom(func(a,b): return a[0]<b[0])

func split(i):
	if stacks[i][1]<=1: return
	var n=floori(stacks[i][1]/2.)
	stacks[i][1]-=n
	stacks.insert(i+1,[stacks[i][0],n])

func swap(a,b):
	if a==b: return
	var one=stacks[a]
	if one[0]==stacks[b][0]:
		stacks[b][1]+=one[1]
		stacks.remove_at(a)
	else:
		stacks[a]=stacks[b]
		stacks[b]=one

func equip(id,pos=-1):
	if count(id)<=0: return
	var cat=DB.items[id][5]
	if cat=="relic":
		var i=equipped.find(id)
		if i>=3: equipped[i]=-1
		if pos<3 and i>=3: return
		if pos<3: pos=equipped.find(-1,3)
		if pos<3: pos=5
		equipped[pos]=id
	elif cat in ["weapon","armour","lamp"]:
		var k=["weapon","armour","lamp"].find(cat)
		equipped[k]=-1 if k==1 and equipped[1]==id else id

func max_hp():
	return 125 if 11 in equipped else 100

func flask_floor():
	return 3 if 3 in abilities else 4

func power():
	return [1.,1.22,1.4][equipped[0]-13]

func filename(i):
	return "user://%s_%s.hms"%[slot_prefix,i]

func parse(path):
	if not FileAccess.file_exists(path): return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f: return {}
	if f.get_length()<8 or f.get_length()>4194304 or f.get_32()!=f.get_length()-4: return {}
	f.seek(0)
	var data=f.get_var(false)
	f.close()
	if not (data is Dictionary) or data.get("schema")!=1: return {}
	for k in FIELDS:
		if not data.has(k) or typeof(data[k])!=typeof(get(k)): return {}
	if data.camp.size()!=2 or data.camp[0] not in range(7) or data.camp[1] not in ["home","haven","village"]: return {}
	if data.weapon not in range(6) or data.equipped.size()!=6 or data.equipped[0] not in [13,14,15] or data.belt.size()!=5: return {}
	for a in data.stacks:
		if not a is Array or a.size()!=2 or a[0] not in range(DB.items.size()) or a[1]<1: return {}
	data.weapon=0 # Legacy saves keep their weapon tier and inventory.
	return data

func read_slot(i):
	var data=parse(filename(i))
	if data.is_empty(): data=parse(filename(i)+".bak")
	var imports=["run091","run083","run08",previous_prefix,"run"] if slot_prefix=="run093" else [previous_prefix] if previous_prefix!="run07" else []
	for prefix in imports:
		if not data.is_empty(): break
		var legacy="user://%s_%s.hms"%[prefix,i]
		data=parse(legacy)
		if data.is_empty(): data=parse(legacy+".bak")
	return data

func restore(i):
	var data=read_slot(i)
	if data.is_empty(): return false
	for k in FIELDS: set(k,data[k])
	return true

func save():
	var path=filename(slot)
	var data={"schema":1,"time":Time.get_datetime_string_from_system(false,true)}
	for k in FIELDS: data[k]=get(k)
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_var(data,false)
	f.close()
	if parse(path+".tmp").is_empty(): return false
	if not parse(path).is_empty():
		if DirAccess.copy_absolute(path,path+".bak")!=OK: return false
	if DirAccess.rename_absolute(path+".tmp",path)!=OK: return false
	return true
