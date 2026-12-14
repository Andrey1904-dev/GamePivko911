extends Node3D
var room
var pet
var beer
var head
var stream
var cap
var hands=[]
var arms=[]
var sleeves=[]
var sound
var bubbles=[]
var t=0.0
const START=Vector3(1.69,.9,3.54)
var tap=0
var pressed=Vector3.ZERO
var finger_time=0.
var tray=[]
const TAP=Vector3(2.18,.939,3.52)
const PASS=Vector3(1.747,.98,2.994)
const HOLD=Vector3(1.89,1.036,3.73)

func setup(r):
	room=r
	for s in [-1,1]:
		var hand=load("res://assets/glb/"+("Left" if s<0 else "Right")+".glb").instantiate()
		add_child(hand)
		preload("res://scenes/shop/finish.gd").apply(hand)
		hands.append(hand)
		hand.position=Vector3(2+s*.35,.87,4)
		hand.get_node("AnimationPlayer").play("Grip")
		arms.append(room.tube(self,Vector3.ZERO,.069,.41,"c38260",.039))
		sleeves.append(room.tube(self,Vector3.ZERO,.08,.41,"38413b",.072))
		for y in [.158,.18,.201]:
			room.tube(sleeves.back(),Vector3(0,y,0),.076,.022,"2b3533",.074)
		room.tube(arms.back(),Vector3(0,-.196,0),.069,.058,"b97e5d",.067)
	stream=room.tube(self,Vector3(2.18,1.196,3.52),.007,.043,"f9b743")
	stream.hide()
	sound=AudioStreamPlayer3D.new()
	add_child(sound)
	sound.position=stream.position
	var wav=AudioStreamWAV.new()
	var bytes=PackedByteArray()
	var last=0.0
	for i in 22050:
		last=.68*last+randf_range(-18,18)
		bytes.append(int(last+6*sin(i*.27+sin(i*.001)*15))&255)
	wav.data=bytes
	wav.mix_rate=22050
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=22050
	sound.stream=wav

func outlet(i):
	return TAP+Vector3(i*.268,0,0)

func slot(index):
	return Vector3(3.51+.38*index,.893,3.068)

func park():
	pet.position=slot(tray.size())
	cap.show()
	tray.append(pet)
	pet=null

func clear_order():
	if is_instance_valid(pet):pet.queue_free()
	for p in tray:
		if p.get_parent()==self:p.queue_free()
	pet=null
	tray.clear()

func liquid_material(color,is_head):
	var m=ShaderMaterial.new()
	m.shader=preload("res://assets/shaders/draft.gdshader")
	m.set_shader_parameter("tint",Color(color))
	m.set_shader_parameter("foam",is_head)
	m.set_shader_parameter("simple",room.simple)
	return m

func level_mesh(mesh,depth,base,slope):
	mesh.scale.y=maxf(.0001,depth)
	mesh.position.y=base+depth*.5
	mesh.material_override.set_shader_parameter("height_m",mesh.scale.y)
	mesh.material_override.set_shader_parameter("slope_limit",slope)

func bottle(goal,kind):
	tap=kind
	var color=preload("res://scripts/domain/stock.gd").COLORS[tap]
	stream.position.x=outlet(tap).x
	stream.material_override=room.material(color)
	sound.position=stream.position
	pet=room.group(self,START,"PET")
	var radius=sqrt(goal/1000.0)*.042
	var glass="b5e3ef1d"
	room.tube(pet,Vector3(0,.098,0),radius,.196,glass)
	room.tube(pet,Vector3(0,.212,0),radius,.032,glass,.014)
	room.tube(pet,Vector3(0,.24,0),.014,.024,glass)
	var film=room.film()
	for m in pet.get_children():
		m.material_override=film
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.mesh.cap_top=false
		m.mesh.cap_bottom=false
	for y in [.012,.026,.148,.156,.188,.196,.234,.244,.25]:
		var rib=room.tube(pet,Vector3(0,y,0),radius+.001 if y<.21 else .016,.002,glass)
		rib.mesh.cap_bottom=false
		rib.mesh.cap_top=false
		rib.material_override=film
		rib.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.group(pet,Vector3(0,.252,0),"FillOpening")
	room.group(pet,Vector3(0,.112,0),"LeftHandGrip")
	room.group(pet,Vector3(0,.253,0),"CapGrip")
	cap=room.tube(pet,Vector3(0,.254,0),.018,.022,"ab2720")
	cap.hide()
	beer=room.tube(pet,Vector3.ZERO,radius-.002,1,color)
	room.sign3(pet,Vector3(0,.044,radius+.002),str(goal)+" мл",.013,"fff2cc")
	head=room.tube(pet,Vector3.ZERO,radius-.001,1,"fff1c4")
	bubbles.clear()
	beer.material_override=liquid_material(color,false)
	head.material_override=liquid_material(color,true)
	level_mesh(beer,.188,.004,0.)
	level_mesh(head,.003,.192,0.)
	beer.hide()
	head.hide()

func update(dt,o,stage,cam):
	t+=dt
	var left=cam.global_position+cam.global_basis*Vector3(-.27,-.55,-.34)
	var right=cam.global_position+cam.global_basis*Vector3(.27,-.55,-.34)
	for part in arms+sleeves+hands:part.visible=stage in [2,3,4,7] or finger_time>0
	var run=o!=null and o.flowing
	stream.visible=run
	if run!=sound.playing:sound.playing=run
	for i in 3:
		var lever=room.levers[i]
		lever.rotation.x=move_toward(lever.rotation.x,.61 if run and i==tap else 0.,dt*7)
	if is_instance_valid(pet) and pet.get_parent()==self and o!=null:
		var target=START
		if stage==2:target=cam.global_position+Vector3(-.12,-.66,-.32)
		if stage==3:
			target=outlet(tap)
			if not can_grip(cam.get_parent().position,tap):left=cam.global_position+Vector3(-.27,-.55,-.34)
			right=room.levers[tap].get_node("LeverGrip").global_position
			hands[1].rotation.x=room.levers[tap].rotation.x
		if stage>=4:target=outlet(tap)+Vector3(0,.01,.14)
		if stage==7:
			# Slide the sealed PET along the counter lip, clear of the register.
			target=slot(tray.size())
			if absf(pet.position.x-target.x)>.001:
				if pet.position.z<3.667:target.x=pet.position.x
				target.z=3.67
				target.y=.936
		if stage>=2:
			if stage==7 or hands[0].position.distance_to(pet.position+Vector3.UP*.112)<.13:
				pet.position=pet.position.move_toward(target,dt*(3.55 if stage==7 else 1.6))
			if (stage!=3 or can_grip(cam.get_parent().position,tap)) and (stage!=7 or absf(pet.position.x-outlet(tap).x)<.29):left=pet.position+Vector3.UP*.112
		if stage==4:
			right=pet.position+Vector3.UP*.258+Vector3(-.018,0,0)
			hands[1].rotation.y=sin(t*12)*.65
			if hands[1].position.distance_to(right)<.045:cap.show()
		if stage>=5:cap.show()
		var level=.188*o.ml/o.goal
		beer.visible=o.ml>0
		var foam_depth=minf(.194-level,.000102*o.foam)
		var slope=maxf(0.,minf(.014,minf(level*.88,.192-level-foam_depth)))
		level_mesh(beer,level,.004,slope)
		head.visible=o.foam>.5 and o.ml>0
		level_mesh(head,foam_depth,.004+level,slope)
	finger_time=maxf(0,finger_time-dt)
	if finger_time>0:right=pressed
	if stage!=4:hands[1].rotation.y=0
	if stage!=3:hands[1].rotation.x=0
	for i in 2:
		var s=i*2-1
		var h=hands[i]
		var shoulder=cam.global_position+Vector3(s*.18,-.265,.015)
		var offset=Vector3(s*.063,0,.048)
		var target=[left,right][i]
		if stage==3 and not can_grip(cam.get_parent().position,tap):target=shoulder+Vector3(0,-.55,-.21)
		var wrist=shoulder+(h.position.move_toward(target,dt*2.7)+offset-shoulder).limit_length(.819)
		h.position=wrist-offset
		var axis=wrist-shoulder
		var pole=Vector3(s*.62,-1,.4).slide(axis.normalized()).normalized()
		var elbow=(shoulder+wrist)*.5+pole*sqrt(maxf(0,.41*.41-axis.length_squared()*.25))
		segment(sleeves[i],shoulder,elbow)
		segment(arms[i],elbow,wrist)

func segment(mesh,a,b):
	mesh.position=(a+b)*.5
	mesh.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func can_grip(p,i):
	return (p+Vector3(-.18,1.435,.015)).distance_to(outlet(i)+Vector3(-.063,.112,.048))<.819 and (p+Vector3(.18,1.435,.015)).distance_to(room.levers[i].global_position+Vector3(.063,.157,.048))<.819
