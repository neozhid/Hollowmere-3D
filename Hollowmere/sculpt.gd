extends Node3D
## Small flat-shaded mesh builder. Static pieces are combined per group.
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var points := PackedVector3Array()
var colors := PackedColorArray()
var normals := PackedVector3Array()
var dice := RandomNumberGenerator.new()
var vertex_tint := Callable()
var bodies := []
var lite := false

func at(p):
	var s = get_script().new()
	add_child(s)
	s.position = p
	return s

func tri(a:Vector3,b:Vector3,c:Vector3,t:Color):
	var n = (b-a).cross(c-a).normalized()
	if n.length_squared()<0.2: return
	# Godot uses clockwise front faces.
	points.append(a)
	points.append(c)
	points.append(b)
	for i in 3: normals.append(n)
	if vertex_tint.is_valid():
		for v in [a,c,b]: colors.append(vertex_tint.call(v,t))
	else:
		for i in 3: colors.append(t)

# Every walkable triangle faces up, even on mirrored tunnel halves.
# Back-facing triangles receive the opposite normal offset in shadow maps.
func floor_tri(a,b,c,t):
	if (b-a).cross(c-a).y<0.: tri(a,c,b,t)
	else: tri(a,b,c,t)

func floor_quad(a,b,c,d,t):
	floor_tri(a,b,c,t)
	floor_tri(a,c,d,t)

func quad(a,b,c,d,t):
	tri(a,b,c,t)
	tri(a,c,d,t)

func solid(p:Vector3, size:Vector3, rot=0.0):
	var body=StaticBody3D.new()
	add_child(body)
	body.position=p
	body.rotation.y=rot
	var cs=CollisionShape3D.new()
	var box=BoxShape3D.new()
	box.size=size
	cs.shape=box
	body.add_child(cs)
	bodies.append(body)
	return body

func box(p:Vector3, size:Vector3, col:Color, rot=0.0, collision=false):
	var b=Basis(U,rot)
	bricks(p,b.x*size.x*.5,U*size.y*.5,b.z*size.z*.5,col)
	if collision: solid(p,size,rot)

func bricks(p,x,y,z,col):
	quad(p-x-y+z,p+x-y+z,p+x+y+z,p-x+y+z,col)
	quad(p+x-y-z,p-x-y-z,p-x+y-z,p+x+y-z,col)
	quad(p+x-y+z,p+x-y-z,p+x+y-z,p+x+y+z,col)
	quad(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,col)
	quad(p-x+y+z,p+x+y+z,p+x+y-z,p-x+y-z,col)
	quad(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,col)

func rod(a:Vector3,b:Vector3,r:float,w:float,t:Color,n=7):
	var axis=(b-a).normalized()
	var x=axis.cross(Z if abs(axis.z)<.94 else X).normalized()
	var y=axis.cross(x)
	var last=x
	for i in range(1,n+1):
		var d=TAU*i/n
		var q=x*cos(d)+y*sin(d)
		quad(a+last*r,a+q*r,b+q*w,b+last*w,t)
		if r>0: tri(a,a+q*r,a+last*r,t)
		if w>0: tri(b,b+last*w,b+q*w,t)
		last=q

func gem(p:Vector3,size:Vector3,col:Color,n=7,noise=.0):
	var rings=[]
	var phase=dice.randf()*noise*6
	for k in 4:
		var row=[]
		for i in n:
			var a=phase+TAU*i/n + .23*(k%2)
			var d=[.01,.86,1.0,.48][k]*dice.randf_range(1.-noise,1.+noise)
			var h=[-1.,-.55,.32,.85][k]+dice.randf_range(-noise,noise)*.56
			row.append(p+Vector3(cos(a)*d,h,sin(a)*d)*size)
		rings.append(row)
	for i in n:
		var j=(i+1)%n
		for k in 3:
			var tint=col.darkened(dice.randf()*noise*.7)
			quad(rings[k][i],rings[k+1][i],rings[k+1][j],rings[k][j],tint)
		tri(rings[3][i],p+size.y*U,rings[3][j],col)

func ring(p:Vector3,r:float,w:float,col:Color,n=16,flat=false,right=X):
	var old=p+r*right
	for i in range(1,n+1):
		var a=i*TAU/n
		var q=p+r*(right*cos(a)+(Z if flat else U)*sin(a))
		rod(old,q,w,w,col,5)
		old=q

func finish(glow=0.0, mesh_collision=false, opacity=1.0, custom=null):
	if points.is_empty(): return
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	var obj=MeshInstance3D.new()
	var surface=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	obj.mesh=surface
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.87
	if glow>0:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(glow,glow,glow)
	if opacity<1.0:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a=opacity
	if glow>0 or opacity<1 or lite: obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.material_override=custom if custom else mat
	add_child(obj)
	if mesh_collision:
		var shape=ConcavePolygonShape3D.new()
		shape.set_faces(points)
		shape.backface_collision=true
		var body=StaticBody3D.new()
		var cs=CollisionShape3D.new()
		cs.shape=shape
		body.add_child(cs)
		add_child(body)
		bodies.append(body)
	points=PackedVector3Array()
	normals=PackedVector3Array()
	colors=PackedColorArray()
	return obj
