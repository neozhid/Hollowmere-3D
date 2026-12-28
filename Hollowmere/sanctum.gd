extends "res://sculpt.gd"

const Piece=preload("res://sculpt.gd")
const C=Vector3(0,0,-54)
const BRASS=Color("a47847")
const HONEY=Color("ffdb78")
const MINT=Color("8dfff4")
var w
var g
var b
var meter=0.
var accent=HONEY
var mode=""
var age=0.
var duration=1.

func at(p):
	var s=Piece.new()
	add_child(s)
	s.position=p
	return s

func enter(action,seconds):
	mode=action
	duration=seconds
	age=0.

func flat(v):
	return Vector3(v.x,0,v.z)

func beam(parent,p,c,r,energy):
	var lamp=OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position=p
	lamp.light_color=c
	lamp.omni_range=r
	lamp.light_energy=energy
	return lamp

# Build oriented top faces and collision together. The luminous lip has no
# collision so a rising hook never hits an invisible railing.
func island(center,r,n,rock,rim):
	var s=at(center)
	for i in n:
		var a=Z.rotated(U,TAU*i/n)
		var d=Z.rotated(U,TAU*(i+1)/n)
		var col=rock.lightened(.02+.026*sin(i*2.))
		s.floor_tri(Vector3.ZERO,a*r,d*r,col)
		s.quad(a*r,d*r,d*r*.87-U*.56,a*r*.87-U*.56,rock.darkened(.18))
	s.finish(0.,true)
	for i in n:
		var a=Z.rotated(U,TAU*i/n)
		var d=Z.rotated(U,TAU*(i+1)/n)
		var q=(a+d).normalized()
		s.tri(a*r*.87-U*.56,d*r*.87-U*.56,-U*r*1.4,rock.darkened(.32))
		s.rod(q*r*.73-U*.36,q*r*.54-U*(1.5+(.2+.18*sin(i*4.))*r),r*.18,.018,rock.darkened(.3),5)
	s.finish()
	for i in n:
		var a=Z.rotated(U,TAU*i/n)*r
		var d=Z.rotated(U,TAU*(i+1)/n)*r
		s.rod(a+U*.026,d+U*.026,.034,.034,rim,4)
		s.rod(a*.91+U*.025,a*.97+U*.026,.034,.014,rim,4)
	s.finish(1.42)
	return s

func causeway(r,base,tint):
	for side in [-1,1]:
		var end=13.4 if side==1 else 10.38
		var length1=end-r+1.
		var mid=C+Z*side*(end-length1*.5)
		var n=ceili(length1)
		for i in n:
			var p=mid+Z*((i+.5)/n-.5)*length1
			box(p-U*.29,Vector3(3.68,.6,length1/n+.008),base.lightened(.026*(i%3)))
		solid(mid-U*.29,Vector3(3.68,.6,length1))
		finish()
		for j in [-1,1]:
			var p=mid+U*.026+X*1.79*j
			rod(p-Z*.5*length1,p+Z*.5*length1,.028,.028,tint)
		finish(1.3)

func eye(parent,offset):
	var m=parent.at(offset)
	m.ring(Vector3.ZERO,.41,.078,BRASS,16)
	m.ring(Vector3.ZERO,.41,.076,BRASS,16,false,Z)
	m.finish()
	m.ring(Vector3.ZERO,.353,.023,HONEY,16)
	m.ring(Vector3.ZERO,.353,.023,HONEY,16,false,Z)
	m.gem(Vector3.ZERO,Vector3(.114,.24,.114),HONEY,5)
	m.finish(1.72)
	w.hooks.append(m.global_position)
	return m

func cue(text_ua,text_en,seconds=3.):
	g.toast(g.l(text_ua,text_en),seconds)

func key(action):
	return g.controls.label(action)

func illuminate():
	pass
