extends SkeletonModifier3D
# Solve the shoulder and elbow in skeleton space, after the imported clip.
var side="R"
var target=Vector3.ZERO
func _process_modification():
	var sk=get_skeleton()
	var shoulder=sk.find_bone("Arm"+side)
	var elbow=sk.find_bone("Elbow"+side)
	var a=sk.get_bone_global_rest(shoulder)
	var b=sk.get_bone_global_rest(elbow)
	var u=b.origin-a.origin
	var v=Vector3(-.253 if side=="R" else .253,.776,.046)-b.origin
	var aim=target-a.origin
	var length=clampf(aim.length(),.1,u.length()+v.length()-.0001)
	var along=(length*length+u.length_squared()-v.length_squared())/(2*length)
	var normal=aim.normalized()
	var bend=Vector3(-.6 if side=="R" else .6,-1,0).slide(normal).normalized()
	var first=normal*along+bend*sqrt(maxf(0,u.length_squared()-along*along))
	a.basis=Basis(Quaternion(u.normalized(),first.normalized()))*a.basis
	b.origin=a.origin+first
	b.basis=Basis(Quaternion(v.normalized(),(aim-first).normalized()))*b.basis
	sk.set_bone_global_pose(shoulder,a)
	sk.set_bone_global_pose(elbow,b)
