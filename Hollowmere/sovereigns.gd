extends "res://sculpt.gd"

const STEEL=Color("1a243a")
const GILT=Color("bda77c")
const RIME=Color("87f8ff")
const ICE=Color("589bc9")
const RUBY=Color("ad311e")
const DUSK=Color("350f1e")
const FIRE=Color("ff9932")
var sword_arm
var sword
var legs=[]
var wings=[]
var throat=[]
var skull
var jaw
var tail
var heart
var blaze
var talons=[]
var torn=0

func at(p):
	var m=preload("res://sculpt.gd").new()
	add_child(m)
	m.position=p
	return m

func critter(shape,_c):
	dice.seed=54
	if shape=="king": king()
	if shape=="dragon": dragon()

func king():
	var frost=ShaderMaterial.new()
	frost.shader=preload("res://icebound.gdshader")
	# Hollow gorget with recessed visor, split faulds and ragged cloak.
	gem(U*1.68,Vector3(.61,.82,.395),STEEL,10)
	rod(U*1.19,U*1.41,.49,.42,GILT,10)
	rod(U*2.02,U*2.31,.43,.36,STEEL,8)
	gem(U*2.55,Vector3(.391,.5,.341),STEEL,10)
	gem(U*2.51+Z*.305,Vector3(.253,.322,.133),Color("010312"),8)
	rod(U*2.85,U*2.96,.43,.467,GILT,10)
	for i in range(-5,6):
		var d=Z.rotated(U,PI+i*.219)
		var q=d*(.94+.19*cos(i*19.))-Z*.4+U*(.13+.43*abs(sin(i*3.7)))
		var a=U*2.19+d*.64
		tri(a-X*.29,a+X*.29,q,Color("162748"))
		tri(a,q-d.cross(U)*.19,q+d.cross(U)*.19,Color("13203a"))
	for s in [-1,1]:
		var side=X*s
		var boot=at(side*.27+U*1.28)
		boot.rod(Vector3.ZERO,-U*.73,.233,.174,STEEL)
		boot.rod(-U*.64,-U*1.19,.202,.135,ICE)
		boot.gem(-U*.7+Z*.125,Vector3(.19,.241,.123),STEEL)
		boot.gem(-U*1.14+Z*.09,Vector3(.21,.14,.337),STEEL)
		boot.finish()
		legs.append(boot)
		var hand=at(side*.72+U*2.045)
		hand.rod(Vector3.ZERO,-U*.57,.18,.156,STEEL)
		hand.rod(-U*.51,-U*.94+Z*.39,.226,.131,ICE,6)
		hand.gem(-U*.955+Z*.396,Vector3(.174,.192,.168),STEEL)
		hand.finish()
		if s==-1: sword_arm=hand
		for k in 3:
			var a=U*(2.2-.183*k)+side*(.59-.045*k)
			rod(a,a-side*.58-U*.27+Z*(.38-.026*k),.084,.022,GILT,5)
		rod(U*2.66+side*.32+Z*.21,U*2.6+side*.028+Z*.44,.088,.047,ICE,5)
		rod(U*2.89+side*.34,U*2.22+side*.235+Z*.32,.127,.017,ICE,5)
	finish()
	for s in [-1,1]:
		var side=X*s
		for i in 3:
			var p=side*(.595+.126*i)+U*(2.15-.1*i)
			gem(p,Vector3(.38,.19,.41),ICE,7)
			rod(p,p+side*(.21+.08*i)+U*(.67-.14*i)-Z*.15,.131,.0,ICE,5)
			rod(side*(.155+.15*i)+U*1.28,side*(.22+.23*i)+U*(.82-.15*i)+Z*.36,.199,.0,ICE,5)
	for i in 9:
		var d=Z.rotated(U,TAU*i/9.)
		rod(d*.36+U*2.91,d*.59+U*(3.48+.35*cos(i*2.8)),.138,.0,ICE,4)
	gem(U*1.86,Vector3(.61,.49,.4),ICE,8)
	finish(0.,false,1.,frost)
	gem(U*1.91+Z*.42,Vector3(.097,.237,.091),RIME,4)
	rod(U*2.755+Z*.42,U*2.38+Z*.457,.038,.001,RIME,4)
	for s in [-1,1]:
		rod(U*2.56+X*.04*s+Z*.439,U*2.595+X*.198*s+Z*.396,.015,.012,RIME,5)
	finish(1.75)
	sword=sword_arm.at(-U*.95+Z*.39)
	sword.rod(-U*.39,U*.27,.055,.065,GILT)
	sword.rod(-X*.37+U*.37,X*.37+U*.37,.073,.073,GILT,5)
	sword.gem(U*.36,Vector3(.13,.18,.128),STEEL)
	sword.finish()
	sword.rod(U*.4,U*1.87,.163,.105,ICE,4)
	sword.rod(U*1.87,U*2.47,.105,.0,ICE,4)
	sword.finish(0.,false,1.,frost)
	sword.rod(U*.43+Z*.16,U*2.33+Z*.026,.028,.008,RIME,5)
	sword.finish(1.72)

func pose(windup,swing,thrust):
	sword_arm.rotation.x=-.24-.87*windup-.66*swing
	sword_arm.rotation.z=-.21-.96*windup+1.44*swing
	sword.rotation.x=.76+.68*windup+.26*swing+1.32*thrust
	sword.rotation.z=.37*windup+.055

func walk(t,pace,_wind):
	for i in legs.size(): legs[i].rotation.x=sin(t*7.+PI*i)*pace*.38

func dragon():
	var horn=Color("ffc582")
	var charcoal=Color("321621")
	var wine=Color("701c27")
	var root=U*2.16-Z*.45
	gem(root,Vector3(1.36,1.31,2.35),wine,11,.13)
	gem(U*2.32+Z*.52,Vector3(1.33,1.39,1.26),charcoal,10)
	for i in 7:
		var a=root-Z*(i*.54-1.)+U*(1.05-.09*i)
		rod(a,a+U*(1.18-i*.091)-Z*.71,.337,0.,RUBY,5)
	for i in 4:
		var p=U*(1.29+i*.289)+Z*(1.39+.068*i)
		rod(p-U*.16,p+U*.187,.62+.041*i,.72+.054*i,wine,7)
	finish()
	heart=at(U*2.07+Z*1.85)
	heart.gem(Vector3.ZERO,Vector3(.53,.743,.42),Color("ff6222"),9)
	heart.gem(Z*.28,Vector3(.271,.568,.194),Color("ffec8b"),6)
	heart.finish(1.62)
	blaze=OmniLight3D.new()
	heart.add_child(blaze)
	blaze.light_color=Color("ff7829")
	blaze.omni_range=6.
	blaze.position=Z*.71
	for s in [-1,1]:
		var side=X*s
		for k in 4:
			var a=side*1.014+U*(1.33+.37*k)+Z*1.21
			var q=side*(.16+.058*k)+U*(1.03+.39*k)+Z*(1.81+.061*k)
			rod(a,q,.256,.063,Color("782530"),6)
			rod(a+U*.1,q+U*.061,.058,.009,FIRE,5)
		for i in 2:
			var leg=at(side*(.97+.18*i)+U*(1.99-.27*i)+Z*(.56-2.22*i))
			var knee=side*.76-U*1.05-Z*.47
			var foot=side*.83-U*(1.74-i*.28)+Z*.64
			leg.gem(Vector3.ZERO,Vector3(.67,.65,.65),RUBY)
			leg.rod(Vector3.ZERO,knee,.49,.32,charcoal)
			leg.rod(knee,foot,.405,.264,wine)
			leg.rod(knee,knee+side*.32-Z*.68,.221,.006,horn,5)
			leg.gem(foot,Vector3(.427,.267,.461),RUBY)
			for j in [-1,0,1]:
				var p=foot+X*j*.235
				leg.rod(p,p+Z*.92-U*.213+X*j*.154,.159,.012,horn,5)
			leg.finish()
			if i==0: talons.append(leg)
		# The elbow is also the physical point at which the hook catches.
		var wing=at(side*1.02+U*2.8-Z*.49)
		wings.append(wing)
		var wrist=side*3.42+U*1.67+Z*.42
		var elbow=side*1.36+U*.63-Z*.587
		var prev=-Z*2.-U*.86
		for i in 6:
			var q=side*[1.62,3.17,4.84,5.96,6.91,7.36][i]+U*[-.95,-1.51,-1.32,-.66,.15,1.17][i]-Z*(4.54-.72*i)
			var fold=prev.lerp(q,.49)+U*.346-Z*.156
			wing.tri(wrist,prev,fold,wine)
			wing.tri(wrist,fold,q,Color("ad3521"))
			wing.rod(wrist,q,.164,.035,charcoal,6)
			wing.rod(wrist+Z*.093,q,.034,.006,FIRE,4)
			prev=q
		wing.rod(Vector3.ZERO,elbow,.394,.287,wine)
		wing.rod(elbow,wrist,.284,.183,RUBY)
		wing.gem(wrist,Vector3(.265,.255,.31),charcoal)
		wing.rod(wrist,wrist+U*.77+Z*.289,.156,.0,horn)
		wing.finish()
	finish()
	tail=at(root-Z*1.55)
	var prev=Vector3.ZERO
	for i in 9:
		var q=Vector3(.4*sin(i*.63),-1.51*sin(.22*(i+1)),-(i+1)*.669)
		var r=.695-.068*i
		tail.rod(prev,q,r,r-.065,wine,7)
		tail.rod(q,q+U*(r+.51)-Z*.46,r*.47,.0,RUBY,5)
		prev=q
	tail.finish()
	for i in 4:
		var vertebra=at(Vector3.ZERO)
		var r=.77-i*.066
		vertebra.gem(Vector3.ZERO,Vector3(r,.71,r),wine,8)
		vertebra.rod(-Z*.2,-Z*1.+U*.54,.238,.001,charcoal,4)
		vertebra.finish()
		vertebra.rod(U*.02,U*.135,r*1.01,r,FIRE,9)
		vertebra.finish(1.09)
		throat.append(vertebra)
	skull=at(Vector3.ZERO)
	skull.gem(Vector3.ZERO,Vector3(.766,.642,.93),RUBY,9)
	skull.rod(Z*.25,Z*1.52-U*.196,.61,.365,wine,7)
	jaw=skull.at(-U*.285+Z*.213)
	jaw.rod(Vector3.ZERO,Z*1.34-U*.204,.314,.225,charcoal)
	for s in [-1,1]:
		var v=X*s
		var brow=v*.521+U*.263
		skull.rod(brow,brow+v*.42+U*.68-Z*.842,.299,.165,charcoal)
		skull.rod(brow+v*.42+U*.68-Z*.842,brow+v*.58+U*1.29-Z*1.42,.173,.0,horn,5)
		skull.rod(brow+Z*.436,brow+v*.82+U*.09-Z*.92,.235,.021,RUBY)
		skull.rod(v*.36+Z*.98+U*.124,brow+v*.381+Z*.26,.139,.165,charcoal,5)
		for i in 6:
			var q=v*(.389-i*.031)+Z*(.64+i*.151)-U*.394
			skull.rod(q,q-U*(.33 if i==4 else .191),.071,0.,horn,5)
			jaw.rod(q+U*.619-Z*.165,q+U*.808-Z*.165,.061,0.,horn,4)
	skull.finish()
	jaw.finish()
	for s in [-1,1]:
		skull.gem(X*s*.529+Z*.71+U*.055,Vector3(.157,.081,.207),Color("fff174"))
		skull.gem(X*s*.157+Z*1.522-U*.163,Vector3(.073,.052,.05),FIRE)
	skull.finish(2.25)
	jaw.rod(U*.13+Z*.13,Z*1.31-U*.017,.223,.161,FIRE)
	jaw.finish(1.39)

func wingtip(i):
	return wings[i].to_global(X*(i*2.-1.)*3.42+U*1.67+Z*.42)

func breathe(t,flying,turn,lower,heat,bite,rake,lash):
	var p=U*2.91+Z*.4
	var q=U*(4.46-1.58*lower)+Z*(1.73+1.38*bite)+X*turn*.95
	for i in 4:
		var f=(i+.4)/4.
		throat[i].position=p.lerp(q,f)+U*(.34*sin(PI*f))+X*sin(t*2.+f)*.16
	skull.position=q+U*(.109*sin(t*3.))
	skull.rotation=Vector3(.21+lower*.25-.39*bite,turn,.11*sin(3.*t))
	jaw.rotation.x=.087+heat*.53+.36*bite
	heart.scale=Vector3.ONE*(.41+.83*heat)
	blaze.light_energy=.34+heat*3.82
	for i in 2:
		wings[i].rotation.z=(i*2-1)*((sin(5.*t)*.413 if flying else -.32+sin(t*2.)*.07)-(.36 if torn==i+1 else 0.))
		wings[i].rotation.y=(i*2-1)*(.07 if flying else .69)
		talons[i].rotation.x=(.59 if flying else 0.)-rake*(1.6 if i==0 else .54)
		talons[i].rotation.z=(i*2-1)*rake*.59
	tail.rotation.y=.31*sin(t*2.4)+lash
