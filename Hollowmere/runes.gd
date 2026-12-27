extends RefCounted
## A three by three light conduit. Directions run clockwise from east.
const STEPS=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const ANSWER=[0,0,1,0,0,2,3,0,0]
const CORNERS=[2,3,5,6]
var turns=[]
var illuminated=[]
var won=false

func reset(seed_number):
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_number
	turns=[]
	for i in 9: turns.append(rng.randi_range(0,3))
	trace()
	if won: spin(0)

func ends(i):
	var n=turns[i]
	return [n,(n+(1 if i in CORNERS else 2))%4]

func spin(i):
	turns[i]=(turns[i]+1)%4
	trace()

func trace():
	illuminated.clear()
	won=false
	var cell=Vector2i.ZERO
	var entry=2
	for j in 9:
		var i=cell.y*3+cell.x
		if i in illuminated: return
		var pair=ends(i)
		if entry not in pair: return
		illuminated.append(i)
		var exit_dir=pair[1] if entry==pair[0] else pair[0]
		cell+=STEPS[exit_dir]
		entry=(exit_dir+2)%4
		if cell==Vector2i(3,2) and illuminated.size()==9: won=true; return
		if cell.x<0 or cell.y<0 or cell.x>2 or cell.y>2: return
