extends Node3D
var model
var player
var kind=0
var path=[]
var leaving=false
var clip=""
var carried=[]
var solvers=[]
var wait=0.
func setup(k):
	kind=k
	for x in [-.108,.108]:
		preload("res://scenes/shop/trim.gd").contact(self,Vector3(x,.004,.046),.31,.52,.54)
	model=load("res://assets/glb/"+(["Natasha","Sanya","Denis"][k] if k<3 else "Guest%02d"%k)+".glb").instantiate()
	add_child(model)
	preload("res://scenes/shop/finish.gd").apply(model)
	for side in ["R","L"]:
		var ik=preload("res://scenes/customers/reach.gd").new()
		ik.side=side
		ik.influence=0
		model.get_node("Rig/Skeleton3D").add_child(ik)
		solvers.append(ik)
	player=model.get_node("AnimationPlayer")
	position=Vector3(5.2,0,-.8)
	path=[Vector3(5.2,0,2.4)]
	play("Walk")

func rest(i):
	return Vector3(-.253 if i==0 else .253,.776,.046)

func reach(i,point,strength):
	solvers[i].target=to_local(point)
	solvers[i].influence=strength

func grip(i):
	var sk=model.get_node("Rig/Skeleton3D")
	var index=sk.find_bone("Elbow"+solvers[i].side)
	return sk.to_global(sk.get_bone_global_pose(index)*sk.get_bone_global_rest(index).affine_inverse()*rest(i))

func _process(_dt):
	for i in carried.size():
		if leaving:
			carried[i].global_position=grip(i)+Vector3(0,-.116,.045)

func play(c):
	if clip==c:return
	clip=c
	player.get_animation(c).loop_mode=Animation.LOOP_LINEAR if c in ["Walk","Wait"] else Animation.LOOP_NONE
	player.play(c,.16,.55 if c=="Wait" else 1.12)

func depart():
	leaving=true
	path=[Vector3(position.x,0,1.35),Vector3(5.2,0,1.35),Vector3(5.2,0,-1.2)]
	play("Walk")

func step(dt,index):
	if path.is_empty() and not leaving:
		var goal=Vector3(3.7-index*.93,0,2.56)
		if position.distance_to(goal)>.001:path.append(goal)
	if not path.is_empty():
		var d=path[0]-position
		rotation.y=lerp_angle(rotation.y,atan2(d.x,d.z),minf(1,dt*10))
		position=position.move_toward(path[0],dt*(1.04+.062*(kind%7)))
		play("Walk")
		if position.is_equal_approx(path[0]):
			path.pop_front()
			if leaving and path.is_empty():queue_free()
		return false
	rotation.y=lerp_angle(rotation.y,0.,minf(1,dt*9))
	if clip=="Walk" or not player.is_playing():play("Wait")
	return index==0
