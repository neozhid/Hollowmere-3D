extends "res://models.gd"
# Local +Z points at the player. The room boss has no body at the origin.
const Surface=preload("res://mantle.gdshader")
const IVORY=Color("ffe1ab")
const AMBER=Color("ffab59")
const SAP=Color("9fff92")
const ICE=Color("87ffff")
const INK=Color("26162e")
var mask
var jaws=[]
var orbit=[]
var plates=[]
var hide_mat
var form

func critter(shape,c:Color):
	form=shape
	hide_mat=ShaderMaterial.new()
	hide_mat.shader=Surface
	match shape:
		"druid": druid()
		"queen":
			hide_mat.set_shader_parameter("hide_kind",1)
			queen()
		"keeper":
			hide_mat.set_shader_parameter("hide_kind",2)
			keeper()
		"colony": pass
		_: super.critter(shape,c)

func druid():
	var bark=Color("a46241")
	var moss=Color("638e37")
	var wood=Color("553126")
	gem(U*1.09,Vector3(.42,.62,.31),wood,9,.14)
	for i in 24:
		var d=Z.rotated(U,TAU*i/24.)
		var side=d.cross(U)
		var a=d*.42+U*1.42
		for j in 6:
			var b=d*(.35+.008*j*j)+side*.086*sin(3.6*i+j)+U*(1.22-.22*j+.089*cos(i))
			if d.z<.22: b-=Z*j*.088
			rod(a,b,.094-j*.01,.084-j*.01,bark if i%3 else wood,5)
			a=b
		if i%3==0:
			var q=d*.49+U*1.33
			gem(q,Vector3(.23,.23,.26),moss,7,.26)
			for j in 3: rod(q+d*.16,q+d*.25+X*.07*j-U*(.33+.1*cos(i+j)),.046,.005,moss,4)
	for s in [-1,1]:
		var foot=Vector3(.27*s,.07,.16)
		rod(foot,U*.82+X*s*.19,.141,.18,wood)
		for j in 3: rod(foot,foot+Z*.28+X*(j-1)*.15,.09,.015,bark)
		var arm=at(Vector3(.46*s,1.39,0))
		var elbow=Vector3(.29*s,-.43,.08)
		var fist=elbow+Vector3(-.09*s,-.33,.36)
		arm.rod(Vector3.ZERO,elbow,.203,.119,bark)
		arm.rod(elbow,fist,.154,.112,wood)
		for i in 5:
			var dx=Vector3((i-2)*.064,-.11,.06)
			arm.rod(fist+dx*.43,fist+dx*1.68,.045,.026,bark,5)
			arm.rod(fist+dx*1.68,fist+dx*1.82+Z*.105,.03,.005,IVORY,4)
		for j in 4:
			arm.gem(X*s*.07*j+U*(.06-j*.066),Vector3(.175,.16,.226),moss.lightened(.08*j),6,.14)
		arm.finish(0,false,1.,hide_mat)
		parts.append(arm)
		var stem=Vector3(.19*s,1.7,-.08)
		for j in 4:
			var tip1=stem+Vector3((.21-.048*j)*s,.1+.073*j,-.043)
			rod(stem,tip1,.087-.016*j,.065-.016*j,bark)
			rod(tip1,tip1+Vector3(.215*s,.195,.043),.041,.002,IVORY,5)
			rod(stem,stem+Vector3(-.026*s,.36,.048),.048,.003,wood,5)
			gem(tip1+U*.03,Vector3(.128,.087,.142),moss,5,.27)
			stem=tip1
	finish(0,false,1.,hide_mat)
	mask=at(U*1.75+Z*.14)
	mask.gem(Vector3.ZERO,Vector3(.354,.386,.31),wood,9)
	for s in [-1,1]:
		var rim=Vector3(.31*s,.18,.16)
		var chin=Vector3(.036*s,-.43,.37)
		var cheek=Vector3(.205*s,-.215,.29)
		mask.tri(rim,U*.24+Z*.318,chin,IVORY)
		mask.tri(cheek,rim,chin,Color("c19665"))
		mask.rod(rim,chin,.042,.008,BRASS,5)
		mask.rod(rim,Vector3(.47*s,.42,.09),.077,.006,IVORY,5)
		mask.rod(Vector3(.06*s,.016,.369),Vector3(.24*s,.092,.289),.07,.045,INK)
	mask.finish()
	for s in [-1,1]:
		mask.rod(Vector3(.059*s,.023,.408),Vector3(.229*s,.098,.329),.031,.013,SAP)
		mask.rod(Vector3(.14*s,-.14,.371),Vector3(.09*s,-.31,.376),.013,.006,AMBER)
	mask.gem(U*.18+Z*.346,Vector3(.056,.084,.036),AMBER,5)
	mask.finish(1.8)
	gem(U*1.11+Z*.43,Vector3(.078,.13,.068),SAP,5)
	ring(U*1.11+Z*.43,.17,.016,AMBER,4)
	finish(1.38)

func queen():
	var wine=Color("8b3057")
	var armor=Color("4f305c")
	gem(U*.61-Z*.48,Vector3(.64,.584,.84),wine,12,.036)
	gem(U*.52+Z*.31,Vector3(.426,.333,.48),INK,10)
	for j in 6:
		var f=sin((j+.5)*PI/6.)
		var base=U*.68-Z*(.125+j*.184)
		gem(base,Vector3(.361+.304*f,.36+.21*f,.21),armor.lightened(.049*(j%3)),9,.033)
		for s in [-1,1]:
			var q=base+X*s*.41*f+U*.386*f
			rod(q,q+Vector3(.122*s,.17,-.188),.06,.004,Color("e88a80"),5)
	for s in [-1,1]:
		for j in 4:
			var m=at(Vector3(.28*s,.52,.41-.205*j))
			var knee=Vector3((.57+.11*sin(j))*s,.61+.18*cos(j),(1.53-j)*.51)
			var ankle=Vector3(1.04*s,.06,(1.67-j)*.72)
			var toe=Vector3(.96*s,-.511,(1.52-j)*.82)
			m.rod(Vector3.ZERO,knee,.125,.081,armor)
			m.gem(knee,Vector3.ONE*.113,wine,6)
			m.rod(knee,ankle,.087,.055,armor)
			m.rod(ankle,toe,.067,.001,IVORY,5)
			for k in 10:
				var a=knee.lerp(ankle,k*.092)
				m.rod(a,a+X*s*(.114+.054*sin(k*3.1))+U*.07,.019,.001,Color("ecb49d"),4)
			m.finish(0,false,1.,hide_mat)
			legs.append(m)
		var jaw=at(Vector3(.18*s,.45,.649))
		jaw.rod(Vector3.ZERO,X*.107*s+Z*.18,.089,.11,wine)
		jaw.rod(X*.107*s+Z*.18,Z*.32-U*.16,.11,.054,IVORY)
		jaw.rod(Z*.32-U*.16,Z*.23-U*.26-X*.074*s,.055,.003,IVORY)
		jaw.finish()
		jaws.append(jaw)
	finish(0,false,1.,hide_mat)
	for s in [-1,1]:
		for j in 4:
			var off=Vector3(s*(.093+.073*j),.58+.04*j,.784-.063*j)
			gem(off,Vector3.ONE*(.072-.01*j),Color("ff6441"),6)
		for j in 5:
			var p=Vector3(.46*s,.93,-.16-j*.151)
			rod(p,p-X*.33*s+U*.23-Z*.21,.035,.009,Color("ff869a"),5)
	gem(U*.18-Z*.47,Vector3(.32,.16,.51),AMBER,9)
	finish(1.62)

func keeper():
	var center=U*1.09
	var sea=Color("158cad")
	var night=Color("153657")
	gem(center,Vector3(.28,.531,.27),ICE,6)
	ring(center,.416,.023,Color("ff94db"),4)
	finish(1.66)
	for j in 3:
		var hoop=at(center)
		hoop.ring(Vector3.ZERO,.63+.089*j,.022 if j else .041,BRASS if j!=1 else sea,6+j*2)
		for k in 4:
			var d=U.rotated(Z,k*PI*.5)
			hoop.gem(d*(.62+.09*j),Vector3(.042,.089,.04),IVORY,4)
		hoop.finish()
		orbit.append(hoop)
	for i in 13:
		var ang=TAU*i/13.
		var d=U.rotated(Z,ang)
		var m=at(center+d*(.84+.14*cos(i*3.7)))
		var h=.38+.12*sin(i*3.13+1.)+(.39 if i in [0,2,10] else 0.)
		var wide=.205+.09*(i%2)
		var tip1=U*h+X*.123-Z*.09
		var foot=-U*h*.79
		for j in 5:
			var a=X.rotated(U,TAU*j/5.)*wide
			var b=X.rotated(U,TAU*(j+1)/5.)*wide
			m.tri(a,b,tip1,sea.lightened(j*.076))
			m.tri(foot,b,a,night.lightened(j*.064))
		m.finish(0,false,1.,hide_mat)
		m.gem(U*.066,Vector3(wide*1.15,h*1.13,wide*1.1),ICE,5)
		m.finish(.94,false,.21)
		m.rod(Z*wide,tip1,.016,.001,ICE,4)
		m.finish(1.46)
		plates.append([m,d,ang])

func walk(t,speed,charge):
	super.walk(t,speed,charge)
	if mask: mask.rotation.x=.09*cos(t*2.)+.24*charge
	for j in jaws.size(): jaws[j].rotation.y=(j*2-1)*(.45*sin(t*6.)-.44*charge)
	for i in orbit.size(): orbit[i].rotation=Vector3(t*.218+i,t*.43+i*.437,t*.68+i)
	for i in plates.size():
		var part=plates[i]
		var normal=part[1].rotated(Z,.24*sin(t*.6))
		part[0].position=U*1.09+normal*(.903+.123*sin(i*1.8+t*2.3))+Z*(.32*sin(i+t))
		part[0].rotation=Vector3(.25*sin(i+t),t*.8,part[2]+.24*sin(t*.6))
