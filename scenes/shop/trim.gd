extends RefCounted

# A central flat quad and three arc samples per edge. Each face has
# matching boundary normals. Dimensions are in metres, including the bevel.
static func rounded(size,radius):
	var r=minf(radius,minf(size.x,minf(size.y,size.z))*.47)
	var half=size*.5
	var core=half-Vector3.ONE*r
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u=(axis+1)%3
		var v=(axis+2)%3
		for side in [-1,1]:
			var span=[]
			for k in [u,v]:
				var c=core[k]
				span.append([-half[k],-c-.57735*r,-c,c,c+.57735*r,half[k]])
			for y in 5:
				for x in 5:
					for idx in ([0,2,1,1,2,3] if side==1 else [0,1,2,1,3,2]):
						var point=Vector3.ZERO
						point[axis]=half[axis]*side
						point[u]=span[0][x+idx%2]
						point[v]=span[1][y+idx/2]
						var centre=point.clamp(-core,core)
						var normal=(point-centre).normalized()
						st.set_normal(normal)
						st.set_uv(Vector2(point[u],point[v]))
						st.add_vertex(centre+normal*r)
	st.index()
	st.generate_tangents()
	return st.commit()

static func contact(parent,pos,width,depth,alpha=.45):
	var mark=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(width,depth)
	mark.mesh=plane
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.render_priority=-4
	var texture=GradientTexture2D.new()
	texture.width=64
	texture.height=64
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1.,.5)
	texture.gradient=Gradient.new()
	texture.gradient.colors=PackedColorArray([Color(.031,.017,.01,alpha),Color(.031,.017,.01,0.)])
	mat.albedo_texture=texture
	mark.material_override=mat
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	mark.position=pos
	return mark
