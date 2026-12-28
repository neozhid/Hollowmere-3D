extends RefCounted
const STEP=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const NAMES=[
	["Коріння джерела","Rootspring"],["Шовкові двійники","Silk twins"],
	["Зала дзеркал","Mirror hall"],["Спорова хвиля","Spore tide"],
	["Крижана течія","Ice drift"],["Вага жару","Ember scales"],["Остання зоря","The last star"]]
const HINTS=[
	["Обертай корені. Проведи воду від золотої краплі до паростка через усі дев’ять вузлів.","Turn the roots. Carry water from the gold drop to the sprout through all nine knots."],
	["Розкривай кокони попарно. Однакові знаки лишаються на світлі, решта знову сховаються.","Open two cocoons at a time. Identical marks stay lit. The others close again."],
	["Нахиляй дзеркала. Проведи промінь через обидва кристали до блакитної брами праворуч.","Tilt the mirrors. Light both crystals and send the beam through the blue gate on the right."],
	["Збуди всі гриби. Дотик змінює стан гриба та його сусідів по вертикалі й горизонталі.","Wake every mushroom. Touching one toggles it and its horizontal and vertical neighbours."],
	["Вибери напрямок у рядку чи стовпці. Крижинка ковзає до перешкоди. Зупини її на золотій зірці.","Choose a direction in the same row or column. Slide until blocked. Stop on the golden star."],
	["Розпали вуглини так, щоб суми в кожному рядку й стовпці збіглися з числами на краях.","Light the coals to match the target sums for each row and column along the edges."],
	["Почни із золотої зорі. Пройди кожним променем рівно раз. Повертатися на зорі можна.","Start on the gold star. Travel along each ray exactly once. You may revisit stars."]]
var kind=0
var side=3
var cells=[]
var links=[]
var path=[]
var goals=[]
var traced=[]
var start=0
var target=8
var cursor=0
var incoming=2
var outgoing=0
var marked=[]
var error_time=0.
var won=false
var seed_id=0
var moves=0

func reset(key,region):
	seed_id=key
	kind=region
	var rng=RandomNumberGenerator.new()
	rng.seed=key+region*683
	side=5 if kind==4 else 4 if kind==2 else 3
	cells=[]
	cells.resize(side*side)
	cells.fill(0)
	links.clear()
	path.clear()
	goals.clear()
	traced.clear()
	marked.clear()
	won=false
	error_time=0.
	moves=0
	match kind:
		0:
			var route=[[0,1,2,5,4,3,6,7,8],[0,3,6,7,8,5,4,1,2],[0,1,2,5,8,7,4,3,6]][rng.randi_range(0,2)].duplicate()
			var rot=rng.randi_range(0,3)
			for j in rot:
				for k in 9: route[k]=(route[k]%3)*3+2-int(route[k]/3)
			start=route.front()
			target=route.back()
			incoming=(2+rot)%4
			outgoing=0 if target%3==2 else 2
			var previous=incoming
			links.resize(9)
			for k in 9:
				var i=route[k]
				var next=outgoing if k==8 else STEP.find(coord(route[k+1])-coord(i))
				links[i]=2 if (previous+2)%4==next else 1
				cells[i]=rng.randi_range(0,3)
				previous=(next+2)%4
			trace()
			if won:
				cells[start]=(cells[start]+1)%4
				trace()
		1:
			var pairs=[1,2,3,4,1,2,3,4]
			for i in 9:
				if i!=4: cells[i]=pairs.pop_at(rng.randi_range(0,pairs.size()-1))
		2:
			# Two vertical legs connected by an illuminated gallery.
			var rows=[0,1,2,3]
			var r=rows.pop_at(rng.randi_range(0,3))
			var mid=rows.pop_at(rng.randi_range(0,2))
			var last=rows.pop_at(rng.randi_range(0,1))
			start=r*4
			target=last*4+3
			incoming=2
			outgoing=0
			for i in [start,mid*4,mid*4+3,target]: cells[i]=rng.randi_range(1,2)
			goals=[mid*4+1,mid*4+2]
			for i in [r*4+2,last*4+1,rows[0]*4+rng.randi_range(1,2)]: cells[i]=rng.randi_range(1,2)
			trace()
			if won:
				cells[start]=3-cells[start]
				trace()
		3:
			cells.fill(1)
			var remaining=range(9)
			for j in rng.randi_range(4,7): pulse(remaining.pop_at(rng.randi_range(0,remaining.size()-1)))
			if cells.count(1)==9: pulse(4)
		4:
			# Pick a reachable stopping point several turns from the start.
			for attempt in 24:
				cells.fill(0)
				var free=range(25)
				for i in 6: cells[free.pop_at(rng.randi_range(0,free.size()-1))]=1
				start=free[rng.randi_range(0,free.size()-1)]
				var queue=[start]
				var distance={start:0}
				target=start
				while not queue.is_empty():
					var v=queue.pop_front()
					for d in STEP:
						var stop=slide(v,d)
						if distance.has(stop): continue
						distance[stop]=distance[v]+1
						queue.append(stop)
						target=stop
				if distance[target]>=4: break
			if target==start:
				cells.fill(0)
				start=0
				target=24
			cursor=start
		5:
			goals=[0,0,0,0,0,0]
			var skip=[0,1,2]
			for y in 3:
				var omit=skip.pop_at(rng.randi_range(0,skip.size()-1))
				for x in 3:
					var n=rng.randi_range(1,6)
					cells[3*y+x]=n
					if x!=omit:
						goals[y]+=n
						goals[x+3]+=n
		6:
			start=rng.randi_range(0,7)
			cursor=start
			for i in 8: links.append([i,(i+1)%8])
			links.append([start,8])
			links.append([8,(start+4)%8])
			var a=(start+(1 if rng.randi()%2 else 3))%8
			var triangle=[a,(a+2)%8,(a+5)%8]
			for j in 3: links.append([triangle[j],triangle[(j+1)%3]])

func coord(i): return Vector2i(i%side,int(i/side))
func inside(p): return p.x>=0 and p.y>=0 and p.x<side and p.y<side
func ends(i): return [cells[i],(cells[i]+links[i])%4]

func trace():
	path.clear()
	traced.clear()
	won=false
	var p=coord(start)
	var entry=incoming
	while inside(p):
		var i=p.y*side+p.x
		if i in path: return
		var leave=(entry+2)%4
		if kind==0:
			var pair=ends(i)
			if entry not in pair: return
			leave=pair[1] if pair[0]==entry else pair[0]
		elif cells[i]:
			leave=(3-entry if cells[i]==1 else 5-entry)%4
		path.append(i)
		traced.append([i,entry,leave])
		p+=STEP[leave]
		if i==target and leave==outgoing:
			won=path.size()==9 if kind==0 else (goals[0] in path and goals[1] in path)
			return
		entry=(leave+2)%4

func pulse(i):
	for j in 9:
		if coord(j).distance_squared_to(coord(i))<=1: cells[j]=1-cells[j]

func slide(i,d):
	var v=coord(i)
	while inside(v+d) and cells[(v.y+d.y)*side+v.x+d.x]==0: v+=d
	return v.y*side+v.x

func heat(k):
	var total=0
	for i in path:
		if (int(i/3) if k<3 else i%3+3)==k: total+=cells[i]
	return total

func edge(a,b):
	for k in links.size():
		if a!=b and a in links[k] and b in links[k]: return k
	return -1

func tick(dt):
	if error_time<=0.: return
	error_time-=dt
	if error_time<=0.: marked.clear()

func spin(i):
	if won or error_time>0 or i<0 or i>=cells.size(): return
	match kind:
		0,2:
			if kind==2 and not cells[i]: return
			cells[i]=(cells[i]+1)%4 if kind==0 else 3-cells[i]
			trace()
		1:
			if i==4 or i in path or i in marked: return
			marked.append(i)
			if marked.size()==2:
				if cells[marked[0]]==cells[i]:
					path.append_array(marked)
					marked.clear()
				else: error_time=.85
			won=path.size()==8
		3:
			pulse(i)
			won=cells.count(1)==9
		4:
			var d=coord(i)-coord(cursor)
			if (d.x==0)==(d.y==0): return
			cursor=slide(cursor,d.sign())
			won=cursor==target
		5:
			if i in path: path.erase(i)
			else: path.append(i)
			won=true
			for j in 6:
				if heat(j)!=goals[j]: won=false
		6:
			var k=edge(cursor,i)
			if k<0 or k in path: return
			path.append(k)
			cursor=i
			won=path.size()==links.size()
	moves+=1
