extends "res://models.gd"
## All bodies face local +Z. The handheld equipment and guardians still use models.gd.
const BONE=Color("efd9b6")
const ICE=Color("b4f4ff")
const EMBER=Color("ff7133")
const INK=Color("17152b")
var variant
var species
var shade
var accents
var mantle=[]
var silk
var tail

func pattern(p,t):
	var band=sin(p.z*19.+p.y*5.+p.x*3.)+cos(p.x*23.-p.y*7.)
	return t.lightened(band*.068) if band>0 else t.darkened(-band*.091)

func make(id,c):
	variant=id
	species=DB.creatures[id][5]
	shade=c.lerp(INK,.68)
	accents=at(Vector3.ZERO)
	vertex_tint=pattern
	match id:
		8,18,20: titan(c)
		15,25: swordsman(c)
		21: salamander(c)
		10,16,19,23: spectre(c)
		11,12,13,14: colony(c)
		9:
			gem(U*.56,Vector3(.22,.39,.39),shade,6)
			for s in [-1,1]:
				var wing=at(U*.63)
				for i in 4:
					var q=Vector3(.13*s,0,.22-.14*i)
					var v=Vector3((1.21-i*.19)*s,.24-.097*i,-.054-i*.19)
					wing.rod(q,v,.145,.0,c if i%2 else ICE,4)
				wing.finish()
				sails.append(wing)
			accents.gem(U*.65+Z*.33,Vector3(.124,.21,.138),ICE,5)
		_:
			critter(species,c)
			match id:
				0,22: carapace(c)
				1:
					for i in 7:
						var q=Vector3(cos(i*2.4)*.45,.38+.31*sin(i),sin(i*2.4)*.47)
						gem(q,Vector3.ONE*(.11+.03*sin(i)),c.lightened(.28),6)
					rod(U*.8,U*1.16+X*.28,.04,.015,shade)
					accents.gem(U*1.16+X*.28,Vector3(.1,.14,.09),GOLD)
				2,7,17,24: hound(c)
				3:
					for s in [-1,1]:
						var wing=sails[0 if s==-1 else 1]
						for j in 3:
							var end=Vector3(s*(.42+.23*j),-.39+.1*j,-.24)
							wing.rod(Vector3(s*1.1,.36,-.4),end,.037,.011,BONE,5)
							wing.tri(Vector3(s*1.1,.36,-.4),end,end-X*s*.24,shade)
						wing.finish()
						rod(X*s*.07+U*.53+Z*.326,X*s*.086+U*.39+Z*.37,.047,.0,BONE,4)
				4,5,6: arachnid(c)
	finish()
	accents.finish(1.34)

func carapace(c):
	var metal=variant==22
	for s in [-1,1]:
		gem(X*s*.21+U*.73-Z*.25,Vector3(.33,.33,.69),BRASS if metal else c.lightened(.14),9,.05)
		for i in 4:
			var a=X*s*.12+U*1.02-Z*(i*.18)
			rod(a,a+X*s*.39-U*.32-Z*.17,.054,.023,shade)
		var q=Vector3(.26*s,.54,.51)
		rod(q,q+X*s*.17+Z*.26,.088,.071,BRASS)
		rod(q+X*s*.17+Z*.26,q+Z*.43,.072,.01,BONE)
	if metal:
		rod(U*.56+Z*.51,U*1.39+Z*.92,.213,.01,BRASS,6)
		for j in 3: accents.rod(U*(.73+.09*j)+Z*.65-X*.11,U*(.73+.09*j)+Z*.65+X*.11,.018,.018,EMBER)

func arachnid(c):
	for s in [-1,1]:
		for i in 4:
			var q=Vector3(.17*s,.93-.05*i,-.16-.18*i)
			accents.rod(q,q+X*s*.155-U*.11+Z*.08,.034,.012,ICE if variant==6 else c.lightened(.4),5)
		if variant==5:
			gem(Vector3(.32*s,.59,-.57),Vector3(.32,.35,.48),c,7,.14)
			accents.gem(Vector3(.26*s,.28,.55),Vector3(.087,.128,.083),c)
		if variant==4:
			rod(Vector3(.27*s,.62,.31),Vector3(.54*s,.77,.83),.087,.055,shade)
			rod(Vector3(.54*s,.77,.83),Vector3(.39*s,.41,1.02),.071,.009,BONE)
		if variant==6:
			for i in 3:
				var p=Vector3(.25*s,.72,-.37-.14*i)
				rod(p,p+Vector3(.24*s,.51-.1*i,-.45),.116,.01,BONE,5)
	if variant==6:
		silk=at(Vector3.ZERO)
		silk.rod(U*.41,-U*11.,.015,.01,ICE,4)
		silk.finish()

func hound(c):
	var accent=[BONE,Color("f3a05d"),ICE,Color("fc8ce7")][[2,7,17,24].find(variant)]
	for s in [-1,1]:
		for j in 5:
			var q=Vector3(.25*s,1.15-.056*j,.37-j*.18)
			var end=q+Vector3(.19*s,.51 if variant==17 else -.36,-.42)
			if variant==7: gem(q,Vector3(.16,.24,.19),accent,7,.21)
			else: rod(q,end,.161,.013,accent if variant==17 else c.lightened(.18),5)
			if variant==24: accents.rod(q,q+Vector3(.28*s,.11,-.8),.032,.002,accent)
		for j in 3:
			var tooth=Vector3(.107*s,.74,.84+j*.083)
			rod(tooth,tooth-U*(.086+.043*j),.04,.002,BONE,4)
		rod(X*.19*s+U*1.2+Z*.698,X*.29*s+U*1.08+Z*.765,.066,.024,shade)
		if variant==24: rod(Vector3(.24*s,1.12,.51),Vector3(.68*s,1.82,-.45),.145,.007,shade)
	if variant==2:
		rod(U*.82+Z*.37,U*.95+Z*.41,.42,.37,HIDE,10)
		accents.gem(U*.72+Z*.772,Vector3(.087,.141,.062),GOLD,5)

func titan(c):
	var core=GOLD if variant==8 else ICE if variant==18 else EMBER
	var stone=c.lerp(INK,.57)
	gem(U*1.17,Vector3(.65,.69,.48),stone,8,.19)
	gem(U*1.83+Z*.21,Vector3(.38,.39,.31),shade,7,.12)
	ring(U*1.23+Z*.49,.293,.074,BRASS if variant==8 else stone,8)
	accents.gem(U*1.23+Z*.508,Vector3(.224,.28,.145),core,6)
	accents.rod(U*1.89+Z*.507-X*.18,U*1.89+Z*.507+X*.18,.039,.039,core)
	for s in [-1,1]:
		var ankle=at(Vector3(.35*s,.68,0))
		ankle.gem(-U*.37+Z*.036,Vector3(.28,.41,.342),stone,7,.14)
		ankle.gem(-U*.53+Z*.13,Vector3(.34,.176,.431),shade,7,.08)
		ankle.finish()
		legs.append(ankle)
		var arm=at(X*.68*s+U*1.51)
		var wrist=X*s*.23-U*.69+Z*.31
		arm.gem(Vector3.ZERO,Vector3(.43,.41,.44),stone,8,.14)
		arm.rod(Vector3.ZERO,wrist,.216,.19,shade,7)
		arm.gem(wrist,Vector3(.36,.447,.41),stone,7,.14)
		for i in 3:
			arm.gem(wrist+Vector3((i-1)*.184,-.17,.31),Vector3(.109,.205,.137),shade,6,.08)
			var q=X*s*.1+U*.14-Z*(i-1)*.22
			if variant==20:
				arm.rod(q,q+U*(.49+.14*i),.168,.113,shade,6)
				arm.rod(q+U*(.49+.14*i),q+U*(.68+.14*i),.111,.01,core)
			else: arm.rod(q,q+X*s*.31+U*(.45+i*.17),.18,.007,c,5)
		arm.finish()
		parts.append(arm)
		for i in 4:
			var q=Vector3(s*.22,.91+i*.19,.416)
			rod(q,q+X*s*.36+U*.15-Z*.19,.105,.062,c.darkened(.27))
			accents.rod(q+U*.11,q+X*s*.33+U*.25-Z*.15,.02,.011,core)
		if variant==18: rod(X*.29*s+U*1.97,X*.56*s+U*2.64,.14,.002,ICE,4)

func swordsman(c):
	var warped=variant==25
	var cloth=Color("67214c") if warped else Color("1b496d")
	gem(U*1.27,Vector3(.41,.56,.33),shade,8,.03)
	rod(U*.66,U*1.19,.46,.275,cloth,10)
	for i in 4:
		rod(U*(.95+i*.127),U*(1.078+i*.127),.321+i*.022,.34+i*.026,STEEL.lerp(c,.54) if i%2 else shade,9)
	gem(U*1.82,Vector3(.297,.38,.292),c,9,.03)
	rod(U*1.82,U*1.965,.312,.319,INK,9)
	accents.rod(U*1.872+Z*.29-X*.14,U*1.872+Z*.29+X*.14,.024,.024,Color("ff70ba") if warped else ICE)
	rod(U*1.61+Z*.284,U*2.1+Z*.301,.032,.026,BRASS)
	for s in [-1,1]:
		var leg=at(Vector3(s*.19,.79,0))
		leg.rod(Vector3.ZERO,-U*.7,.142,.117,shade)
		leg.gem(-U*.47,Vector3(.164,.28,.18),c,6)
		leg.gem(-U*.69+Z*.072,Vector3(.16,.12,.26),shade,6)
		leg.finish()
		legs.append(leg)
		rod(X*s*.16+U*2.,X*s*(.52 if warped else .21)+U*2.46-Z*.32,.11,.005,c)
		var arm=at(Vector3(.429*s,1.509,0))
		var palm=Vector3(.186*s,-.55,.36)
		arm.gem(Vector3.ZERO,Vector3(.28,.24,.33),c,7)
		arm.rod(Vector3.ZERO,palm,.146,.11,shade)
		arm.gem(palm,Vector3.ONE*.165,BRASS,6)
		if s==1:
			var v=Vector3(.14,.76,.64)
			arm.rod(palm-v*.26,palm+v*.32,.045,.05,HIDE)
			arm.rod(palm+v*.26-X*.24,palm+v*.26+X*.24,.049,.042,BRASS)
			arm.rod(palm+v*.28,palm+v*1.72,.135,.002,c,4)
		else:
			var shield=palm+Z*.178
			arm.rod(shield,shield+Z*.1,.493,.45,cloth,7)
			arm.ring(shield+Z*.107,.438,.042,BRASS,7)
			arm.ring(shield+Z*.13,.26,.021,c,4)
			arm.gem(shield+Z*.13,Vector3(.097,.26,.076),c,5)
		arm.finish()
		parts.append(arm)
		var cloak=at(X*s*.145+U*1.584-Z*.22)
		cloak.tri(X*s*.25,-X*s*.17,-U*1.2-Z*.42+X*s*.44,cloth)
		cloak.finish()
		mantle.append(cloak)
	if warped:
		accents.ring(U*1.96-Z*.32,.59,.023,c,8)
		accents.ring(U*1.96-Z*.32,.69,.014,Color("ec85cc"),4)

func salamander(c):
	gem(U*.38,Vector3(.41,.316,.87),shade,9,.12)
	gem(U*.45+Z*.76,Vector3(.48,.235,.49),c,9,.08)
	tail=at(-Z*.62+U*.35)
	var prev=Vector3.ZERO
	for i in 6:
		var next=Vector3(sin(i*.76)*.39,-.14,-.21*(i+1))
		tail.rod(prev,next,.22-.031*i,.188-.031*i,c if i%2 else shade)
		prev=next
	tail.finish()
	for i in 8:
		var q=U*(.66+.032*sin(i))-Z*(.156*i-.52)
		accents.rod(q,q+U*(.22+.19*sin(.46*i))-Z*.18,.11,.008,GOLD,5)
	for s in [-1,1]:
		accents.gem(Vector3(.294*s,.547,1.067),Vector3(.09,.081,.056),GOLD,6)
		for j in [-1,1]:
			var leg=at(Vector3(.26*s,.33,.45*j))
			var knee=Vector3(s*.34,.1,-.06*j)
			var foot=Vector3(s*.42,-.28,.17*j)
			leg.rod(Vector3.ZERO,knee,.117,.093,c)
			leg.rod(knee,foot,.092,.061,shade)
			for k in 3: leg.rod(foot,foot+Z*.19+X*(k-1)*.126,.036,.006,EMBER,4)
			leg.finish()
			legs.append(leg)
		for j in 5: accents.gem(X*s*.375+U*.43+Z*(j*.19-.39),Vector3(.045,.061,.069),EMBER,5)

func spectre(c):
	var fire=variant==19
	var phantom=variant==23
	var core=GOLD if fire else Color("ff82f7") if phantom else ICE
	if phantom:
		gem(U*.79,Vector3(.419,.544,.383),INK,8,.174)
		gem(U*.83+Z*.286,Vector3(.317,.38,.21),Color("07071d"),7)
		for s in [-1,1]:
			accents.rod(X*s*.06+U*.81+Z*.48,X*s*.23+U*.9+Z*.43,.036,.012,core)
	else:
		accents.gem(U*.63,Vector3(.239,.349,.25),core,7)
		if variant==10: ring(U*.63,.49,.048,c,7)
	for i in 8:
		var d=X.rotated(U,i*PI*.25)
		var strand=at(d*.294+U*.63)
		var end=d*.29+U*((1.14 if fire else -.96)+sin(i*2.7)*.22)
		if variant==16:
			strand.rod(Vector3.ZERO,end,.138,.006,c,4)
			strand.rod(Vector3.ZERO,d*.29+U*.6,.142,.009,ICE,5)
		elif variant==10: strand.gem(d*.28+U*.1*sin(i),Vector3(.084,.189,.09),c,5)
		else: strand.rod(Vector3.ZERO,end,.168,.002,c if fire or i%2 else INK,6)
		strand.finish(.94 if fire else 0.)
		mantle.append(strand)

func colony(c):
	var floating=variant==14
	var root=variant==12
	var small=variant==13
	var h=.77 if floating or small else 1.53
	if not floating:
		rod(U*.31,U*h,.17 if small else .27,.158,BONE)
		for i in (6 if root else 4):
			var d=X.rotated(U,i*TAU/(6 if root else 4)+.56)
			var leg=at(U*.42)
			leg.rod(Vector3.ZERO,d*.31,.14,.063,shade)
			leg.rod(d*.31,d*.48-U*.39,.083,.021,BONE)
			leg.finish()
			legs.append(leg)
	var top=U*h
	if not root:
		var r=.56 if small else .77
		gem(top,Vector3(r,.37,r),c,12,.076)
		for i in 12:
			var d=X.rotated(U,i*TAU/12.)
			accents.gem(top+d*r*.61+U*(.256+.06*sin(i)),Vector3(.076,.043,.063),GOLD,5)
			rod(top-U*.29,top+d*r*.87-U*.171,.039,.026,BONE,4)
	else: accents.gem(top,Vector3(.26,.24,.26),GOLD)
	for i in 8:
		var d=X.rotated(U,i*TAU/8.)
		var vine=at(top+d*.22-U*.19)
		var tip=d*(.6 if root else .39)+U*(.56 if root else -.83 if floating else -.33)
		vine.rod(Vector3.ZERO,tip,.091,.019,c.lerp(shade,.35),5)
		if not floating: vine.gem(tip,Vector3(.115,.154,.117),c,6,.12)
		vine.finish()
		mantle.append(vine)
	for s in [-1,1]: accents.gem(top+Z*.47-U*.26+X*s*.18,Vector3(.067,.08,.042),ICE if floating else GOLD,5)

func pose(t,wind,block,hanging,lit):
	if tail: tail.rotation.y=.49*sin(t*6.8)
	if silk:
		silk.visible=hanging
		if hanging:
			rotation.x=PI
			position.y=1.11
	if variant==1: scale.y*=1.+.13*sin(t*6.2)-wind*.19
	if variant==23 and lit: position.y+=.18*sin(t*15.)
	for i in mantle.size():
		var joint=mantle[i]
		joint.rotation.x=sin(t*3.6+i*1.72)*.19+wind*.46
		joint.rotation.z=cos(t*4.1+i*1.67)*.17
		if variant in [10,16]: joint.position=X.rotated(U,i*PI*.25+t*1.3)*.294+U*.63
	if species=="giant":
		for i in parts.size():
			parts[i].rotation.z=lerp_angle(parts[i].rotation.z,(-.98 if i==1 else .98) if block else 0.,.26)
			parts[i].rotation.x=-.59 if block else -wind*2.37
	if species=="knight":
		parts[0].rotation.z=.63 if block else .0
		parts[1].rotation.x=-2.31*wind
