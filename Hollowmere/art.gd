extends Control
# All icons, diegetic marks and panels are drawn at the 1280 × 720 reference size.
const DB=preload("res://content.tres")
const Model=preload("res://models.gd")
const P=Color("f6efd9")
const GOLD=Color("ebbf77")
const TEAL=Color("87dfcf")
const DIM=Color("a2b5b8")
const FAINT=Color("485459")
const INK=Color("0a1319")
const DUSK=Color("101e25")
const BLOOD=Color("e96759")
const HALF=Color("091219ce")
const WHITE=Color.WHITE
var game
var ui_font
var display
var bold
var slant
var mouse=Vector2(-1,-1)
var hits=[]
var hovered=false
var bag
var pl
var w
var opts
var current=""
var t=0.
var fade=0.
var lang=0
var listening=""
var drag=-1
var drag_pos=Vector2.ZERO
var slot=0
var chosen=3
var active=-1
var model_box
var preview
var sample
var model_key=""
var in_preview=false
var origin=""
var last_menu=""
var data=[]
var qa_mode=false
var slider=""
var binding_page=0
var tabs=0
var note_idx=0
var category=0
var focused_slot=-1
var focus_age=0.
var seed_value=0
var caution=""
var new_slot=false
var sub=0
var toast_time=.0
var last_redraw=.0
var state_buf=""
var journal_tab=0
var areas=[]
var inv_page=0
var move_target=0
var hover_key=""

func font(family,weight=400,italic=false):
	var font1=SystemFont.new()
	font1.font_names=family
	font1.font_weight=weight
	font1.font_italic=italic
	font1.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	return font1

func setup(g):
	game=g
	opts=g.opts
	ui_font=font(["Segoe UI","Arial","DejaVu Sans"])
	bold=font(["Segoe UI","Arial","DejaVu Sans"],600)
	display=font(["Georgia","Cambria","Times New Roman","DejaVu Serif"])
	slant=font(["Georgia","Cambria","DejaVu Serif"],400,true)
	size=Vector2(1280,720)
	z_index=4
	mouse_filter=Control.MOUSE_FILTER_STOP
	model_box=SubViewportContainer.new()
	add_child(model_box)
	model_box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	preview=SubViewport.new()
	preview.transparent_bg=true
	preview.own_world_3d=true
	preview.size=Vector2i(330,270)
	model_box.add_child(preview)
	var eye=Camera3D.new()
	preview.add_child(eye)
	eye.position.z=2.25
	eye.fov=47
	eye.environment=Environment.new()
	eye.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	eye.environment.ambient_light_color=Color("b6d8ff")
	eye.environment.ambient_light_energy=.68
	eye.environment.background_mode=Environment.BG_COLOR
	eye.environment.background_color=Color(0,0,0,0)
	var lt=DirectionalLight3D.new()
	preview.add_child(lt)
	lt.rotation_degrees=Vector3(-41,-29,0)
	lt.light_color=Color("ffebbc")
	lt.light_energy=1.35
	model_box.visible=false

func l(a,b): return a if lang==0 else b
func txt(s,x,y,sz=18,col=P,f=null,align=0,max_w=-1):
	if f==null: f=ui_font
	s=str(s)
	var w1=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if max_w>0 and w1>max_w:
		sz=maxi(10,int(float(sz)*max_w/w1))
		w1=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	draw_string(f,Vector2(round(x-w1*align*.5),round(y)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func spaced(s,x,y,n=14,col=GOLD,gap=3.,centered=false):
	var wide=bold.get_string_size(s,0,-1,n).x+(s.length()-1)*gap
	if centered: x-=wide*.5
	for c in s:
		txt(c,x,y,n,col,bold)
		x+=bold.get_string_size(c,0,-1,n).x+gap

func prose(s,x,y,mx,sz=18,c=DIM,f=null,line_height=26):
	if f==null: f=ui_font
	var str1=""
	for word in s.split(" "):
		var full=str1+" "+word if str1!="" else word
		if f.get_string_size(full,0,-1,sz).x>mx:
			txt(str1,x,y,sz,c,f)
			y+=line_height
			str1=word
		else: str1=full
	txt(str1,x,y,sz,c,f)
	return y+line_height

func stroke(a,b,c=GOLD,j=1.):
	draw_line(a,b,c,j,true)
func rule(x,y,width,c=FAINT):
	stroke(Vector2(x,y),Vector2(x+width,y),c)
func rect(x,y,width,h,c,outline=null):
	var r=Rect2(x,y,width,h)
	draw_rect(r,c)
	if outline!=null: draw_rect(r,outline,false,1.)
func diamond(x,y,a,c=GOLD,filled=true):
	var pts=PackedVector2Array([Vector2(x,y-a),Vector2(x+a,y),Vector2(x,y+a),Vector2(x-a,y)])
	if filled: draw_colored_polygon(pts,c)
	else:
		pts.append(pts[0])
		draw_polyline(pts,c,1.35,true)
func ring(p,r,c=GOLD,width=1.):
	draw_arc(p,r,0,TAU,52,c,width,true)

func sigil(x,y,r=27.,c=GOLD):
	var p=Vector2(x,y)
	diamond(x,y,r*.57,c,false)
	diamond(x,y,r*.16,c)
	for s in [-1,1]:
		stroke(p+Vector2(0,-r*1.34),p+Vector2(s*r*.73,r*.44),c,1.5)
		stroke(p+Vector2(s*r*.73,r*.44),p+Vector2(0,r*1.18),c,1.5)
		stroke(p+Vector2(s*r*.42,r*.75),p+Vector2(s*r*1.06,-r*.35),c)
		diamond(x+s*r*1.04,y-r*.39,r*.071,c)
	draw_arc(p,r*.82,PI*1.18,PI*1.82,38,c,1.4,true)
	stroke(p+Vector2(0,.54*r),p+Vector2(0,1.46*r),c)

func emblem(k,x,y,r,c=GOLD):
	var p=Vector2(x,y)
	var d=Vector2(.57,-.82)
	var h=Vector2(.82,.57)
	match k:
		0:
			draw_arc(p+d*r*.29,r*.52,-1.56,3.06,30,c,2.2,true)
			stroke(p-d*r,p-d*r*.21,c,2.)
			diamond(x+d.x*r*.77,y+d.y*r*.77,r*.18,c)
		1:
			stroke(p-d*r,p+d*r*.31,c,2.)
			diamond(x+d.x*r*.58,y+d.y*r*.58,r*.37,c,false)
			diamond(x+d.x*r*.58,y+d.y*r*.58,r*.117,c)
		2:
			draw_arc(p+Vector2(-.5*r,0),r,-1.27,1.27,29,c,2.,true)
			stroke(p+Vector2(-.21*r,-r),p+Vector2(-.21*r,r),c)
			stroke(p+Vector2(-.79*r,0),p+Vector2(.86*r,0),c,1.6)
			diamond(x+.8*r,y,r*.16,c)
		3,4:
			for i in (1 if k==3 else 2):
				if i==1:
					d.x=-d.x
					h.x=-h.x
				stroke(p-d*r,p+d*r*.83,c,2.)
				stroke(p-d*r*.4+h*r*.34,p-d*r*.4-h*r*.34,c,2.)
				var m=p+d*r*.94
				draw_colored_polygon(PackedVector2Array([m,p+h*r*.14-d*r*.15,p-h*r*.14-d*r*.15]),c)
		5:
			stroke(p-d*r,p+d*r*.67,c,2.6)
			var q=p+d*r*.45
			draw_colored_polygon(PackedVector2Array([q+.33*r*d-.55*r*h,q-.37*r*d-.73*r*h,q-.16*r*d+.26*r*h,q+.28*r*d+.35*r*h]),c)

func icon(id,x,y,r=18.):
	if id<0: return
	var c=Color(DB.items[id][4])
	var p=Vector2(x,y)
	if id<=4:
		draw_circle(p+Vector2(0,r*.2),r*.63,Color(c,.26))
		ring(p+Vector2(0,r*.2),r*.63,c,1.6)
		rect(x-.24*r,y-.68*r,r*.48,.37*r,c)
		rule(x-r*.35,y-r*.81,.7*r,GOLD)
		if id==0:
			stroke(p+Vector2(0,-r*.1),p+Vector2(0,r*.52),P,2)
			stroke(p+Vector2(-r*.3,r*.21),p+Vector2(r*.3,r*.21),P,2)
		elif id==1: diamond(x,y+.21*r,.36*r,c)
		elif id==2: stroke(p+Vector2(-.23*r,.45*r),p+Vector2(.27*r,-.07*r),c,3)
		elif id==3: ring(p+Vector2(0,.2*r),r*.31,c,2.)
		else: sigil(x,y+r*.18,r*.31,c)
	elif id in [13,14,15]: emblem(bag.weapon,x,y,r,c)
	elif id==16:
		rect(x-r*.57,y-r*.74,1.14*r,r*1.48,Color(c,.36),c)
		for j in 3: rule(x-.32*r,y+(.31*j-.37)*r,r*.64,c)
	elif id==6:
		draw_colored_polygon(PackedVector2Array([p+Vector2(-r*.69,-r*.65),p+Vector2(0,-r*.42),p+Vector2(r*.69,-r*.65),p+Vector2(.55*r,.42*r),p+Vector2(0,r*.86),p+Vector2(-r*.55,r*.42)]),c)
		diamond(x,y,r*.37,INK)
	elif id==7:
		ring(p-Vector2(0,r*.6),r*.28,c)
		rect(x-.51*r,y-r*.33,r*1.02,r,INK,c)
		diamond(x,y+r*.16,r*.37,c)
	else:
		diamond(x,y,.83*r,c,false)
		diamond(x,y,.38*r,c)
		if id in [8,11,17]: ring(p,r*.62,c)
		if id in [9,12]: stroke(p-Vector2(r,0),p+Vector2(r,0),c)
		if id in [10,11]: stroke(p-Vector2(0,r),p+Vector2(0,r),c)

func hit(x,y,b,h,key):
	var zone=Rect2(x,y,b,h)
	hits.append([zone,key])
	if zone.has_point(mouse):
		hovered=true
		hover_key=key
		return true
	return false

func button(key,s,x,y,b,h=45,lit=false):
	var over=hit(x,y,b,h,key)
	var fg=INK if lit or over else P
	rect(x,y,b,h,GOLD if lit or over else Color("16272ff2"),GOLD if over or lit else Color("455253"))
	txt(s,x+b*.5,y+h*.5+6,17,fg,bold,1,b-17)

func heading(title,subtitle=""):
	rect(0,0,1280,720,Color("061016ed"))
	spaced("HOLLOWMERE",68,46,13,GOLD,3.8)
	txt(title,67,101,46,P,display,0,734)
	if subtitle!="": txt(subtitle,1210,97,17,DIM,ui_font,2,440)
	rule(69,123,1142)
	diamond(65,123,4)
	diamond(1215,123,4)
	button("back",l("Назад","Back")+"    Esc",1065,27,148,37)

func show_model(k,tier,x,y,relic=-1):
	in_preview=true
	model_box.position=Vector2(x-165,y-135)
	model_box.visible=true
	var key="%s/%s/%s"%[k,tier,relic]
	if key!=model_key:
		model_key=key
		if is_instance_valid(sample): sample.queue_free()
		sample=Model.new()
		preview.add_child(sample)
		if relic<0:
			sample.weapon(k,tier,false)
			sample.scale=Vector3.ONE*[1.64,1.05,1.03,1.25,1.66,1.39][k]
			sample.position.y=[-.06,0.,0.,-.31,-.23,-.18][k]
		else:
			var c=Color(DB.items[relic][4])
			sample.ring(Vector3.ZERO,.53,.032,GOLD,6)
			sample.ring(Vector3.ZERO,.38,.013,GOLD,4,true)
			sample.gem(Vector3.ZERO,Vector3(.23,.44,.23),c,4+relic%4)
			sample.finish()
			sample.gem(Vector3.ZERO,Vector3(.31,.18,.31),c.lightened(.29),5)
			sample.finish(1.31)
	sample.rotation=Vector3(.19,.41*sin(t*.79)+t*.23,.43 if relic<0 else .08)
