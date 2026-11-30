class_name V140ToolGeometry
extends RefCounted

## Closed, flat-shaded meshes. No textures, subdivision or runtime CSG.
static func mesh(vertices: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i:int in range(0,indices.size(),3):
		var a:=vertices[indices[i]];var b:=vertices[indices[i+1]];var c:=vertices[indices[i+2]]
		var normal:Vector3=(b-a).cross(c-a).normalized()
		for v:Vector3 in [a,b,c]:surface.set_normal(normal);surface.add_vertex(v)
	return surface.commit()

static func prism(outline: PackedVector2Array,height:float) -> ArrayMesh:
	var vertices:=PackedVector3Array()
	for y:float in [-height/2,height/2]:
		for p:Vector2 in outline:vertices.append(Vector3(p.x,y,p.y))
	var indices:=PackedInt32Array();var n:=outline.size()
	for i:int in range(1,n-1):indices.append_array([0,i,i+1,n,n+i+1,n+i])
	for i:int in n:
		var j: int=(i+1)%n
		indices.append_array([i,n+i,j,j,n+i,n+j])
	return mesh(vertices,indices)

static func round_box(size:Vector3,bevel:float) -> ArrayMesh:
	var x:=size.x/2;var z:=size.z/2;var b:=minf(bevel,minf(x,z)*0.45)
	return prism(PackedVector2Array([Vector2(-x+b,-z),Vector2(x-b,-z),Vector2(x,-z+b),Vector2(x,z-b),Vector2(x-b,z),Vector2(-x+b,z),Vector2(-x,z-b),Vector2(-x,-z+b)]),size.y)

static func lathe(profile:PackedVector2Array,sides:int) -> ArrayMesh:
	var vertices:=PackedVector3Array();var indices:=PackedInt32Array()
	for p:Vector2 in profile:
		for i:int in sides:
			var a:=TAU*i/sides
			vertices.append(Vector3(cos(a)*p.x,p.y,sin(a)*p.x))
	for row:int in profile.size()-1:
		for i:int in sides:
			var a:=row*sides+i;var b:=row*sides+(i+1)%sides;var c:=a+sides;var d:=b+sides
			indices.append_array([a,c,b,b,c,d])
	return mesh(vertices,indices)

static func ring(radius:float,tube:float,sides:int,sections:int) -> ArrayMesh:
	var vertices:=PackedVector3Array();var indices:=PackedInt32Array()
	for i:int in sides:
		var a:=TAU*i/sides
		for j:int in sections:
			var b:=TAU*j/sections
			vertices.append(Vector3(cos(a)*(radius+cos(b)*tube),sin(b)*tube,sin(a)*(radius+cos(b)*tube)))
	for i:int in sides:
		for j:int in sections:
			var a:=i*sections+j;var b:=((i+1)%sides)*sections+j;var c:=i*sections+(j+1)%sections;var d:=((i+1)%sides)*sections+(j+1)%sections
			indices.append_array([a,c,b,b,c,d])
	return mesh(vertices,indices)

static func octahedron(radius:float) -> ArrayMesh:
	return mesh(PackedVector3Array([Vector3(0,radius,0),Vector3(radius,0,0),Vector3(0,0,radius),Vector3(-radius,0,0),Vector3(0,0,-radius),Vector3(0,-radius,0)]),PackedInt32Array([0,2,1,0,3,2,0,4,3,0,1,4,5,1,2,5,2,3,5,3,4,5,4,1]))

## Ring-built, closed shell for molded plastic; bevel is geometry, not a round blob.
static func loft(outline:PackedVector2Array,profile:PackedVector2Array) -> ArrayMesh:
	var vertices:=PackedVector3Array();var indices:=PackedInt32Array();var n:=outline.size()
	for level:Vector2 in profile:
		for p:Vector2 in outline:vertices.append(Vector3(p.x*level.x,level.y,p.y*level.x))
	for row:int in profile.size()-1:
		for i:int in n:
			var a:=row*n+i;var b:=row*n+(i+1)%n
			indices.append_array([a,a+n,b,b,a+n,b+n])
	var last: int=(profile.size()-1)*n
	for i:int in range(1,n-1):indices.append_array([0,i,i+1,last,last+i+1,last+i])
	return mesh(vertices,indices)

static func wedge(radius:float,from:int,count:int,sides:int) -> ArrayMesh:
	var vertices:=PackedVector3Array([Vector3.ZERO]);var indices:=PackedInt32Array()
	for i:int in count+1:
		var angle:=TAU*(from+i)/sides+PI/8
		vertices.append(Vector3(cos(angle)*radius,sin(angle)*radius,0))
	for i:int in count:indices.append_array([0,i+1,i+2])
	return mesh(vertices,indices)
