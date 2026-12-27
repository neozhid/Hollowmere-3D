extends "res://sculpt.gd"
const DB=preload("res://content.tres")
const BRASS=Color("d9974a")
const GOLD=Color("ffde88")
const STEEL=Color("accddd")
const DARK=Color("263142")
const HIDE=Color("6f4031")
var legs=[]
var parts=[]
var sails=[]
var tip
var pull
var left
var rest=Vector3.ZERO
var moving=true

func blade(m,len1,c):
	var s=len1
	var v=U*.164
	m.rod(-U*.21,v,.037,.037,HIDE)
	m.rod(-U*.25,-U*.185,.066,.042,BRASS)
	for i in 6: m.rod(U*(i*.051-.17),U*(i*.051-.16),.039,.039,BRASS)
	for side in [-1,1]:
		m.rod(v,v+X*side*.16+U*.055,.041,.015,BRASS)
		var a=v+X*.062*side
		var b=v+X*.047*side+U*s*.79
		var q=v+U*s
		for face in [-1,1]:
			var w=v+Z*.027*face
			m.quad(a,b,w+U*s*.73,w,STEEL if side>0 else Color("6694af"))
			m.tri(b,q,w+U*s*.73,Color("e3fafb"))
	m.gem(v,Vector3(.073,.11,.047),BRASS,6)
	m.finish()
	m.gem(v+Z*.04,Vector3(.035,.05,.02),c,4)
	m.rod(v+Z*.03+U*.09,v+Z*.028+U*s*.71,.007,.003,c,4)
	m.finish(1.38)

func hand(m,d=1):
	var elbow=Vector3(.15*d,-.33,.35)
	var wrist=Vector3(.028*d,-.067,.095)
	m.rod(elbow,wrist,.102,.064,DARK,8)
	m.rod(elbow.lerp(wrist,.2),wrist,.095,.063,HIDE,8)
	for k in [.26,.41,.87,1.]:
		var p=elbow.lerp(wrist,k)
		var r=.103-k*.031
		m.rod(p,p+(wrist-elbow)*.051,r,r,BRASS if k!=.41 else DARK,8)
	m.gem(wrist.lerp(elbow,.38)+Vector3(-.029*d,.058,.027),Vector3(.038,.021,.05),BRASS,5)
	m.gem(Vector3(.026*d,0,.023),Vector3(.084,.095,.069),Color("493737"))
	for i in 4:
		var p=Vector3(0,.05-.033*i,-.022)
		m.rod(p+X*.068*d,p-X*.04*d,.023,.02,Color("a06648"),6)
		m.rod(p-X*.04*d,p-X*.047*d+Z*.052,.022,.016,Color("754939"),6)
	m.rod(Vector3(.061*d,.047,.044),Vector3(-.019*d,.061,.039),.031,.023,Color("a06648"),6)
	m.finish()

func weapon(k,tier=0,held=true):
	var c=Color(DB.weapons[k][8]) if tier==0 else [GOLD,Color("47eeff"),Color("ffb637")][tier]
	var grip=at(Vector3.ZERO)
	match k:
		0:
			rod(-U*.17,U*.31,.038,.05,HIDE)
			rod(U*.18,U*.38,.068,.083,BRASS)
			for s in [-1,1]:
				var q=U*.34
				for i in 6:
					var a=i*.61
					var p=U*(.47+.16*sin(a))+X*(.105-.127*cos(a))*s
					rod(q,p,.043-i*.004,.039-i*.006,STEEL,6)
					q=p
				rod(q,q-X*.081*s-U*.046,.025,0.,STEEL)
			for i in 7: ring(-U*(.17+.061*i),.043,.009,BRASS,7,i%2==1)
			finish()
			gem(U*.381,Vector3(.067,.119,.068),c)
			finish(1.5)
		1:
			rod(-U*.73,U*.53,.031,.046,Color("603b31"))
			for i in 6: rod(U*(.11+i*.063),U*(.135+i*.063),.049,.046,BRASS)
			for i in 3:
				var h=Vector3(cos(i*TAU/3),0,sin(i*TAU/3))
				rod(U*.44,U*.58+h*.146,.043,.031,BRASS)
				rod(U*.58+h*.146,U*.777+h*.107,.031,.005,GOLD)
			finish()
			gem(U*.668,Vector3(.088,.166,.088),c,5)
			ring(U*.672,.167,.008,c,12,true)
			finish(1.42)
		2:
			for s in [-1,1]:
				var p=Vector3.ZERO
				for j in 8:
					var a=(j+1.)/8.
					var q=U*a*.68*s+Z*(.202*a*a+.045*sin(a*6.))
					rod(p,q,.036-a*.017,.034-a*.016,BRASS if j in [1,6,7] else HIDE,7)
					p=q
			rod(-U*.121,U*.121,.042,.042,DARK)
			finish()
			pull=at(Vector3.ZERO)
			for s in [-1,1]: pull.rod(U*s*.68+Z*.19,Z*.32,.004,.004,GOLD,4)
			pull.finish()
			tip=at(Vector3.ZERO)
			tip.rod(Z*.32,-Z*.51,.01,.009,BRASS)
			tip.rod(-Z*.47,-Z*.622,.043,.0,c,4)
			tip.finish()
		3,4:
			blade(self,.71 if k==3 else .411,c)
			if k==4 and held:
				left=at(Vector3(-.83,.035,-.015))
				left.rotation.z=.48
				blade(left,.411,c)
				hand(left,-1)
		5:
			rod(-U*.36,U*.58,.034,.055,HIDE)
			rod(U*.33,U*.59,.065,.075,BRASS)
			var a=U*.47
			for s in [-1,1]:
				var l=X*s*(1. if s<0 else .55)
				var v=a+l*.23
				for f in [-1,1]:
					var q=a+Z*f*.059
					quad(q-U*.077,q+U*.085,v+U*.153,v-U*.154,DARK)
					quad(v+U*.153,v-U*.154,v+l*.085-U*.19,v+l*.085+U*.19,STEEL)
				rod(v+l*.085-U*.19,v+l*.085+U*.19,.012,.012,c,4)
			finish()
			gem(a+Z*.057,Vector3(.044,.071,.025),c,5)
			finish(1.3)
	if held:
		scale=Vector3.ONE*(.87 if k==2 else .79)
		hand(grip,-1 if k==2 else 1)
		rest=Vector3(-.238,-.226,-.55) if k==2 else Vector3(.327,-.315,-.56)
		position=rest
		rotation_degrees=Vector3(-16 if k!=2 else 0, -16 if k!=2 else 0,-18 if k==2 else -12)
	if tier>0:
		ring(U*.107,.062,.012,c,8,true)
		finish(1.45)

func swing(k,t,charge,guard,bob,strike,side):
	var hit=sin(strike*PI)
	position=rest+Vector3(.016*sin(t*1.7)+bob*.56,bob+.009*sin(t*2.),0)
	rotation_degrees=Vector3(-14, -18,-11)
	if k==2:
		rotation_degrees=Vector3(0,0,-14+12.*charge)
		position.x+=charge*.12
		position.z-=.048*charge
		pull.scale.z=1.+charge*1.2
		pull.position.z=-.19*charge*1.2
		tip.position.z=.156*charge
		tip.visible=strike<=0.
	elif k<2:
		rotation.x+=-hit*1.4+charge*.21
		position+=Vector3(-.16*hit,.09*hit,-.09*hit)
	else:
		var a=hit if k!=4 or side else 0.
		rotation.x-=1.64*a-.33*charge
		rotation.z+=.83*a+.82*guard-.49*charge
		position+=Vector3(-.48*a-.26*guard,.094*a+.13*guard,-.211*a+.047*charge)
		if left:
			left.rotation.x=-hit*1.32 if not side else 0.
			left.position.z=-.29*hit if not side else 0.

func critter(kind,c:Color):
	var skin=c.darkened(.42)
	var eye=Color("ff603a")
	var eyes=[]
	match kind:
		"spider","bug":
			var spider=kind=="spider"
			gem(Vector3(0,.53,-.34),Vector3(.51,.45,.67),skin if spider else c,8,.05)
			gem(Vector3(0,.51,.29),Vector3(.35,.31,.39),DARK,8)
			for s in [-1,1]:
				for j in (4 if spider else 3):
					var m=at(Vector3(.25*s,.5,.19-.136*j))
					var joint=Vector3(.43*s,.38,(1.5-j)*.41)
					var toe=Vector3((.72+.12*sin(j))*s,-.495,(1.5-j)*.56)
					if not spider:
						joint*=.7
						toe.x*=.68
					m.rod(Vector3.ZERO,joint,.077,.059,c)
					m.rod(joint,toe,.073,.01,skin)
					m.gem(joint,Vector3.ONE*.082,BRASS,5)
					m.finish()
					legs.append(m)
				rod(Vector3(.15*s,.48,.51),Vector3(.22*s,.19,.74),.082,.008,GOLD)
				eyes.append(Vector3(.14*s,.6,.614))
				eyes.append(Vector3(.25*s,.563,.538))
				rod(Vector3(.23*s,.81,-.15),Vector3(.07*s,.98,-.56),.053,.02,c.lightened(.34))
		"slime":
			gem(U*.42,Vector3(.73,.56,.64),c,9,.095)
			gem(Vector3(-.32,.9,0),Vector3(.12,.22,.125),skin,6)
			eye=DARK
			eyes=[Vector3(.206,.55,.56),Vector3(-.206,.55,.56)]
		"wolf":
			gem(U*.62,Vector3(.38,.47,.8),skin,7,.08)
			gem(U*.99+Z*.49,Vector3(.37,.37,.4),c,6,.09)
			rod(U*.58-Z*.48,U*1.04-Z*1.3,.19,.04,c)
			rod(U*.91+Z*.67,U*.839+Z*1.09,.21,.117,skin)
			for s in [-1,1]:
				rod(U*1.17+X*s*.22+Z*.42,U*1.58+X*s*.31+Z*.36,.142,.01,skin,5)
				eyes.append(Vector3(.17*s,1.06,.805))
				for j in [-1,1]:
					var l=at(Vector3(.22*s,.56,j*.44))
					l.rod(Vector3.ZERO,-U*.52,.15,.083,c)
					l.gem(-U*.49+Z*.03,Vector3(.121,.109,.175),skin)
					l.finish()
					legs.append(l)
		"bat","shard","ghost","jelly":
			gem(U*.55,Vector3(.34,.46,.33),c,7,.14)
			for s in [-1,1]:
				eyes.append(Vector3(.131*s,.65,.274))
				if kind in ["bat","shard"]:
					var wing=at(U*.6)
					wing.tri(Vector3.ZERO,Vector3(1.12*s,.38,-.4),Vector3(.64*s,-.23,-.11),c)
					wing.tri(Vector3.ZERO,Vector3(.64*s,-.23,-.11),Vector3(.28*s,-.13,.24),skin)
					wing.rod(Vector3.ZERO,Vector3(1.12*s,.38,-.4),.05,.012,skin)
					wing.finish()
					sails.append(wing)
					rod(U*.81+X*s*.15,U*1.2+X*s*.27,.12,.005,c)
				else:
					for j in 4:
						rod(U*.45+X*s*j*.07,Vector3(.125*j*s,-.36+.1*j,sin(j)*.24),.073,.003,skin)
			if kind=="jelly": gem(U*.71,Vector3(.69,.33,.7),c)
		_:
			gem(U*.9,Vector3(.46,.7,.37),skin,6,.13)
			gem(U*1.59,Vector3(.345,.39,.36),c,6,.1)
			for s in [-1,1]:
				eyes.append(Vector3(.12*s,1.65,.32))
				var m=at(Vector3(.41*s,1.26,0))
				m.gem(Vector3.ZERO,Vector3(.257,.29,.29),c)
				m.rod(Vector3.ZERO,Vector3(.23*s,-.72,.28),.162,.105,skin)
				m.gem(Vector3(.23*s,-.72,.28),Vector3.ONE*.19,c)
				if kind in ["knight","forge"] and s==1:
					m.rod(Vector3(.23,-.85,.28),Vector3(.47,.56,.65),.068,.058,BRASS)
					if kind=="forge": m.box(Vector3(.47,.48,.65),Vector3(.51,.39,.72),DARK)
					else: m.rod(Vector3(.33,-.268,.44),Vector3(.53,.97,.78),.151,.015,STEEL,4)
				m.finish()
				parts.append(m)
				rod(Vector3(.26*s,.68,0),Vector3(.32*s,.03,.08),.177,.144,skin)
				if kind in ["tree","giant","knight","forge"]:
					for j in 3:
						rod(Vector3(.16*s,1.78,.09*j),Vector3((.63-.13*j)*s,2.12+.14*j,-.09*j),.101,.008,c)
			if kind=="tree":
				for j in 8: gem(Vector3(cos(j)*.53,2.1+.19*sin(j*4),sin(j)*.46),Vector3(.46,.34,.44),Color("769942"),6,.2)
			if kind=="mush" or kind=="plant": gem(U*1.94,Vector3(.82,.37,.81),c,9,.17)
			if kind in ["forge","knight"]: box(U*1.66+Z*.269,Vector3(.6,.14,.15),DARK)
			if kind=="void":
				ring(U*1.41,1.01,.051,c,8)
				for j in 6: gem(U*(1.3+sin(j)*1.18)+X*cos(j)*1.18,Vector3(.117,.26,.115),c)
	finish()
	for p in eyes: gem(p+Z*.04,Vector3.ONE*.068,eye,5)
	if kind not in ["wolf","slime","bug","spider","bat"]:
		gem(U*1.1+Z*.38,Vector3(.113,.2,.086),GOLD,5)
	finish(1.64)

func walk(t,walk_speed,wind):
	rotation.x=lerpf(rotation.x,-wind*.31,.28)
	position.y=.036*abs(sin(t*9))*walk_speed
	for i in legs.size():
		legs[i].rotation.x=sin(t*11+i*2.7)*.38*walk_speed
		legs[i].rotation.z=cos(t*11+i*2.7)*.19*walk_speed
	for i in sails.size(): sails[i].rotation.z=sin(t*16)*.75*(1-2*i)
	for i in parts.size(): parts[i].rotation.x=-wind*1.67+sin(t*7.+i*PI)*.17*walk_speed
