extends SceneTree
const C=preload("res://scripts/domain/catalog.gd")
func _initialize():
	var seen={}
	assert(C.ROWS.split("\n").size()==50)
	for i in 50:
		var p=C.get_profile(i)
		for field in ["name","first","again","order","wait","swap","thanks"]:
			assert(not seen.has(p[field]))
			seen[p[field]]=true
		var m=load("res://assets/glb/"+(["Natasha","Sanya","Denis"][i] if i<3 else "Guest%02d"%i)+".glb").instantiate()
		assert(m.get_node("Rig/Skeleton3D").find_bone("ElbowL")>=0 and m.get_node("AnimationPlayer").has_animation("Walk"))
		m.free()
	print("50 profiles, 300 unique lines, 50 rigs")
	quit()
