class_name V140ToolGeometry
extends RefCounted

## Closed, flat-shaded meshes. No textures, subdivision or runtime CSG.
static func mesh(vertices: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i:int in range(0,indices.size(),3):
		var a:=vertices[indices[i]];var b:=vertices[indices[i+1]];var c:=vertices[indices[i+2]]
		var normal:Vector3=(b-a).cross(c-a).normalized()
		## Godot front faces are clockwise; retain the outward normal while reversing vertex winding.
		for v:Vector3 in [a,c,b]:surface.set_normal(normal);surface.add_vertex(v)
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

## Smooth revolved shell with a continuous print UV; no decal geometry sits above it.
static func lathe_uv(profile:PackedVector2Array,sides:int) -> ArrayMesh:
	var vertices:=PackedVector3Array();var normals:=PackedVector3Array();var uv:=PackedVector2Array();var indices:=PackedInt32Array()
	var low:float=profile[0].y;var high:float=profile[0].y
	for p:Vector2 in profile:low=minf(low,p.y);high=maxf(high,p.y)
	var height:float=maxf(0.001,high-low)
	for row:int in profile.size():
		var p:Vector2=profile[row]
		var tangent:Vector2=profile[mini(row+1,profile.size()-1)]-profile[maxi(row-1,0)]
		for i:int in sides+1:
			var a:=TAU*i/sides
			vertices.append(Vector3(cos(a)*p.x,p.y,sin(a)*p.x))
			normals.append(Vector3(cos(a)*tangent.y,-tangent.x,sin(a)*tangent.y).normalized())
			uv.append(Vector2(0.5-float(i)/sides,1.0-(p.y-low)/height))
	for row:int in profile.size()-1:
		for i:int in sides:
			var a:=row*(sides+1)+i;var b:=a+1;var c:=a+sides+1;var d:=c+1
			indices.append_array([a,b,c,b,d,c])
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

## Closed metal plate/tube with a real offset opening instead of a black disc over solid metal.
static func annulus(outer:float,center:Vector2,radii:Vector2,height:float,sides:int) -> ArrayMesh:
	var v:=PackedVector3Array();var ix:=PackedInt32Array()
	for y:float in [-height/2,height/2]:
		for inner:bool in [false,true]:
			for i:int in sides:
				var a:=TAU*i/sides
				var p:=center+Vector2(cos(a)*radii.x,sin(a)*radii.y) if inner else Vector2(cos(a),sin(a))*outer
				v.append(Vector3(p.x,y,p.y))
	for i:int in sides:
		var j: int=(i+1)%sides;var n:=sides
		ix.append_array([2*n+i,3*n+i,2*n+j,2*n+j,3*n+i,3*n+j])
		ix.append_array([i,j,n+i,j,n+j,n+i])
		ix.append_array([i,2*n+i,j,j,2*n+i,2*n+j])
		ix.append_array([n+i,n+j,3*n+i,n+j,3*n+j,3*n+i])
	return mesh(v,ix)

## Welded molded shell. Smooth outward normals keep low-poly geometry from reading as stacked plates.
static func molded_shell(outline:PackedVector2Array,profile:PackedVector2Array,head:bool=false) -> ArrayMesh:
	var vertices:=PackedVector3Array();var indices:=PackedInt32Array();var n:=outline.size()
	for level:Vector2 in profile:
		for p:Vector2 in outline:
			var point:=Vector3(p.x*level.x,level.y,p.y*level.x)
			if head:
				var crown:=0.60*exp(-pow((point.z+0.65)/0.62,2.0))*exp(-pow(point.x/1.0,4.0))
				var brow:=0.13*exp(-pow((absf(point.x)-0.61)/0.28,2.0)-pow((point.z+0.40)/0.34,2.0))
				point.y+=(crown+brow)*smoothstep(0.13,0.50,level.y)
			vertices.append(point)
	for row:int in profile.size()-1:
		for i:int in n:
			var a:=row*n+i;var b:=row*n+(i+1)%n
			indices.append_array([a,a+n,b,b,a+n,b+n])
	var last:int=(profile.size()-1)*n
	var bottom_center:=vertices.size();vertices.append(Vector3(0,profile[0].y,0))
	var top_center:=vertices.size()
	var top_y:float=profile[-1].y+(0.60*exp(-pow(0.65/0.62,2.0)) if head else 0.0)
	vertices.append(Vector3(0,top_y,0))
	for i:int in n:
		var j:int=(i+1)%n
		indices.append_array([bottom_center,i,j,top_center,last+j,last+i])
	var normals:=PackedVector3Array();normals.resize(vertices.size())
	var clockwise:=PackedInt32Array()
	for k:int in range(0,indices.size(),3):
		var a:=indices[k];var b:=indices[k+1];var c:=indices[k+2]
		var normal:Vector3=(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
		normals[a]+=normal;normals[b]+=normal;normals[c]+=normal
		clockwise.append_array([a,c,b])
	for i:int in normals.size():normals[i]=normals[i].normalized()
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_INDEX]=clockwise
	var result:=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

static func mouth_cavity() -> ArrayMesh:
	var vertices:=PackedVector3Array();var indices:=PackedInt32Array()
	for row:int in 5:
		var y:=lerpf(0.54,0.90,float(row)/4)
		for col:int in 9:
			var x:=lerpf(-0.85,0.85,float(col)/8)
			var depression:=0.22*(1.0-pow(x/0.85,2.0))*(1.0-pow((y-0.72)/0.18,2.0))
			vertices.append(Vector3(x,y,-0.88-depression))
	for row:int in 4:
		for col:int in 8:
			var a:=row*9+col
			indices.append_array([a,a+1,a+9,a+1,a+10,a+9])
	return mesh(vertices,indices)

static func rounded_outline(size:Vector2,radius:float,steps:int=4) -> PackedVector2Array:
	var points:=PackedVector2Array();var half:=size/2
	var centers:Array[Vector2]=[Vector2(half.x-radius,half.y-radius),Vector2(-half.x+radius,half.y-radius),Vector2(-half.x+radius,-half.y+radius),Vector2(half.x-radius,-half.y+radius)]
	for corner:int in 4:
		for step:int in steps+1:
			var angle:=corner*PI/2.0+float(step)*PI/(2.0*steps)
			points.append(centers[corner]+Vector2(cos(angle),sin(angle))*radius)
	return points

## A closed, beveled monitor bezel with a real recessed display opening.
static func monitor_bezel() -> ArrayMesh:
	var outlines:Array[PackedVector2Array]=[
		rounded_outline(Vector2(2.78,1.50),0.07),
		rounded_outline(Vector2(3.10,1.85),0.14),
		rounded_outline(Vector2(3.14,1.89),0.16),
		rounded_outline(Vector2(3.04,1.79),0.14),
		rounded_outline(Vector2(2.78,1.50),0.07)]
	var depths:Array[float]=[0.08,0.08,0.015,-0.10,-0.10]
	var vertices:=PackedVector3Array();var indices:=PackedInt32Array();var n:int=outlines[0].size()
	for row:int in outlines.size():
		for p:Vector2 in outlines[row]:vertices.append(Vector3(p.x,p.y,depths[row]))
	for row:int in outlines.size():
		var next_row:int=(row+1)%outlines.size()
		for i:int in n:
			var j:int=(i+1)%n;var a:=row*n+i;var b:=next_row*n+i;var c:=row*n+j;var d:=next_row*n+j
			indices.append_array([a,b,c,c,b,d])
	return mesh(vertices,indices)

## One continuous U-rim, with the rear entry left open for the rolling ball.
static func raffle_tray_rim() -> ArrayMesh:
	var polygon:=PackedVector2Array([Vector2(-0.72,-0.50),Vector2(-0.72,0.42)])
	for i:int in range(1,5):
		var a:=PI-float(i)*PI/8
		polygon.append(Vector2(-0.62,0.42)+Vector2(cos(a),sin(a))*0.10)
	polygon.append(Vector2(0.62,0.52))
	for i:int in range(1,5):
		var a:=PI/2-float(i)*PI/8
		polygon.append(Vector2(0.62,0.42)+Vector2(cos(a),sin(a))*0.10)
	polygon.append_array([Vector2(0.72,-0.50),Vector2(0.64,-0.50),Vector2(0.64,0.39)])
	for i:int in range(1,5):
		var a:=float(i)*PI/8
		polygon.append(Vector2(0.59,0.39)+Vector2(cos(a),sin(a))*0.05)
	polygon.append(Vector2(-0.59,0.44))
	for i:int in range(1,5):
		var a:=PI/2+float(i)*PI/8
		polygon.append(Vector2(-0.59,0.39)+Vector2(cos(a),sin(a))*0.05)
	polygon.append(Vector2(-0.64,-0.50))
	if Geometry2D.is_polygon_clockwise(polygon):polygon.reverse()
	var caps:=Geometry2D.triangulate_polygon(polygon)
	var v:=PackedVector3Array();var ix:=PackedInt32Array();var n:=polygon.size()
	for y:float in [0.0,0.20]:
		for p:Vector2 in polygon:v.append(Vector3(p.x,y,p.y))
	for k:int in range(0,caps.size(),3):
		ix.append_array([caps[k],caps[k+1],caps[k+2],n+caps[k],n+caps[k+2],n+caps[k+1]])
	for i:int in n:
		var j:int=(i+1)%n
		ix.append_array([i,n+i,j,j,n+i,n+j])
	return mesh(v,ix)
