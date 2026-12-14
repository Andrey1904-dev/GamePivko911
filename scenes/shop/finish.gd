extends RefCounted

# Per-instance finish; leave the imported GLB resources untouched.
static func apply(root):
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		for index in mesh.mesh.get_surface_count():
			var source=mesh.get_active_material(index)
			if not source is StandardMaterial3D:continue
			var mat=source.duplicate()
			mat.metallic_specular=.19
			mat.roughness=.84
			if mat.resource_name in ["d59672","edb69c","bd775a","cd7667","a6514c"]:
				mat.roughness=.79
				mat.metallic_specular=.23
				mat.albedo_color=mat.albedo_color.lerp(Color("c88f73"),.09)
			mesh.set_surface_override_material(index,mat)
