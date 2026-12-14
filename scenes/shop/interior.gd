extends Node3D
const Trim=preload("res://scenes/shop/trim.gd")
const IRON = "343339"
const STEEL = "bbc0c6"
const GOLD = "d39945"
var mats={}
var levers=[]
var price_signs=[]
var register_sign
var door
var lamp
func group(p,pos,title="Part"):
	var a=Node3D.new()
	p.add_child(a)
	a.position=pos
	a.name=title
	return a

var simple=OS.get_cmdline_user_args().has("--simple-glass")
func film(pane=false):
	var m=ShaderMaterial.new()
	m.shader=preload("res://assets/shaders/pet.gdshader")
	m.set_shader_parameter("simple",simple)
	m.set_shader_parameter("pane",pane)
	m.render_priority=2 if pane else 1
	return m

func material(c):
	if mats.has(c): return mats[c]
	var m=StandardMaterial3D.new()
	m.roughness=.78
	m.metallic_specular=.28
	if c in ["oak",STEEL,"wash","cement"]:
		var id={STEEL:"zinc","oak":"ash","wash":"wash","cement":"cement"}[c]
		var prefix="res://assets/materials/"+id
		m.albedo_texture=load(prefix+".jpg")
		m.roughness_texture=load(prefix+"_r.jpg")
		m.roughness=1.
		m.normal_enabled=true
		m.normal_texture=load(prefix+"_n.jpg")
		m.normal_scale=.41 if c=="oak" else .62
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*(.31 if c=="oak" else (2.8 if c==STEEL else .51))
		if c==STEEL:
			m.metallic=.69
			m.roughness=.72
			m.metallic_specular=.52
	elif c in ["tile","wall"]:
		m.albedo_texture=load("res://assets/materials/"+c+".jpg")
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3.ONE*(.53 if c=="tile" else .85)
		m.normal_enabled=true
		m.normal_texture=load("res://assets/materials/"+c+"_fine.png")
		m.normal_scale=.34 if c=="wall" else .48
	else:
		m.albedo_color=Color(c)
		if len(c)==8:
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness=.27
		m.cull_mode=BaseMaterial3D.CULL_DISABLED if len(c)==8 else BaseMaterial3D.CULL_BACK
		if c in [STEEL,GOLD,IRON]:
			m.metallic=.63
			m.roughness=.4
		if c in ["fff2cc","cbecff"]:
			m.emission_enabled=true
			m.emission=Color(c)
			m.emission_energy_multiplier=1.6
	mats[c]=m
	return m

func part(p,pos,mesh,c):
	var a=MeshInstance3D.new()
	p.add_child(a)
	a.mesh=mesh
	a.position=pos
	a.material_override=material(c)
	a.layers=zone(a.global_position)
	return a

func bevel(p,pos,size,c,r=.006):
	return part(p,pos,Trim.rounded(size,r),c)

func box(p,pos,size,c):
	var m=BoxMesh.new()
	m.size=size
	return part(p,pos,m,c)

func tube(p,pos,r,h,c,r2=-1.0):
	var m=CylinderMesh.new()
	m.radial_segments=24
	m.rings=1
	m.bottom_radius=r
	m.top_radius=r if r2<0 else r2
	m.height=h
	return part(p,pos,m,c)

func sign3(p,pos,title,size,c,back=false):
	var a=Label3D.new()
	p.add_child(a)
	a.text=title
	a.font_size=64
	a.pixel_size=size/64.0
	a.outline_size=0
	a.modulate=Color(c)
	a.position=pos
	if back:a.rotation.y=PI
	return a

func light(pos,c,power,r,shadow=false):
	var a=OmniLight3D.new()
	add_child(a)
	a.position=pos
	a.light_color=Color(c)
	a.light_energy=power
	a.omni_range=r
	a.light_cull_mask=zone(pos)
	a.shadow_enabled=shadow
	a.light_size=.084
	a.light_specular=.37
	return a

func _ready():
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("acc4d7")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffeedd")
	env.ambient_light_energy=.42
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled=true
	env.ssao_radius=.38
	env.ssao_intensity=1.6
	env.ssao_power=1.4
	env.ssao_detail=.32
	env.tonemap_exposure=.81
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	box(self,Vector3(3.2,-.05,2.8),Vector3(6.4,.1,5.6),"tile")
	roof=box(self,Vector3(3.2,2.75,2.8),Vector3(6.4,.1,5.6),"wall")
	for x in [-.05,6.45]:
		box(self,Vector3(x,1.35,2.8),Vector3(.1,2.7,5.6),"wall")
		box(self,Vector3(x,.46,2.8),Vector3(.16,.92,5.6),"oak")
	back_rooms()
		# Facade and courtyard
	box(self,Vector3(2.35,.31,0),Vector3(4.7,.62,.13),"4a3832")
	for x in [.12,4.57,5.86,6.22]:
		box(self,Vector3(x,1.3,0),Vector3(.36,2.6,.15),"wall")
	for x in [.31,1.34,2.36,3.38,4.38,4.7,5.7]:
		box(self,Vector3(x,1.37,0),Vector3(.06,2.52,.1),"45352d")
	for y in [.65,2.08]:
		box(self,Vector3(2.35,y,0),Vector3(4.16,.065,.11),"493730")
	box(self,Vector3(2.35,1.52,0),Vector3(4.14,1.78,.01),"acdff818")
	door=group(self,Vector3(5.7,0,0))
	box(door,Vector3(-.5,1.05,0),Vector3(.99,2.1,.035),"a8cbce36")
	for y in [.19,2.06]:box(door,Vector3(-.5,y,0),Vector3(1,.17,.08),"e0d9ce")
	for x in [-.96,-.04]:box(door,Vector3(x,1.05,0),Vector3(.06,2.1,.08),"e0d9ce")
	box(self,Vector3(3.2,2.46,0),Vector3(6.4,.52,.24),"1e3934")
	sign3(self,Vector3(3.2,2.46,-.277),"РОЗЛИВУХА   •   ЖИГУЛЁК",.27,"fff2cc",true)
	box(self,Vector3(2,-.08,-7),Vector3(36,.15,14),"cement")
	box(self,Vector3(2,4,-10),Vector3(38,11,.5),"wall")
	for x in range(-14,18,2):
		for y in [1.65,4.45,7.25]:
			box(self,Vector3(x,y,-9.71),Vector3(1.38,1.64,.1),"efe6d5")
			for s in [-1,1]:box(self,Vector3(x+s*.316,y,-9.64),Vector3(.56,1.48,.06),"475969")
	for x in [-2,-.4,6.6,8]:
		tube(self,Vector3(x,2,-5),.14,5,"746450",.074)
		for j in range(14):
			var m=SphereMesh.new()
			m.radius=.93
			m.height=1.86
			part(self,Vector3(x+sin(j*3.4),3+cos(j*4.6),-5+cos(j)),m,["687544","88964a","55693c"][j%3])
	outside=light(Vector3(2,4,-4),"bedaff",4,12)
	window_light=light(Vector3(3,2.15,.42),"b5d7ff",1,4)
	for x in [1.3,4.8]:
		for z in [1.4,4]:
			tube(self,Vector3(x,2.56,z),.012,.29,IRON)
			tube(self,Vector3(x,2.4,z),.23,.14,IRON,.065)
			tube(self,Vector3(x,2.323,z),.209,.015,"fff2cc")
			warm.append(light(Vector3(x,2.24,z),"ffcf92",.9,3.2,false))
	# Workbench
	box(self,Vector3(1.975,.41,3.32),Vector3(3.49,.82,.59),"19352f")
	bevel(self,Vector3(1.975,.855,3.32),Vector3(3.55,.07,.65),"oak")
	for y in [.12,.78,.9]:box(self,Vector3(1.975,y,3.63),Vector3(3.54,.018,.023),GOLD)
	bevel(self,Vector3(3,.899,3.682),Vector3(2.2,.058,.18),"oak")
	pack_box=group(self,Vector3(1.52,.9,3.54))
	box(pack_box,Vector3(0,.04,0),Vector3(.145,.08,.15),"ba9351")
	for i in 2:tube(pack_box,Vector3(.065*i-.032,.103,0),.031,.15,"c9e6dfaa",.019)
	holder=group(self,Vector3(1.69,.9,3.54))
	for dx in [-.09,.09]:tube(holder,Vector3(dx,.055,0),.012,.11,STEEL)
	box(holder,Vector3(0,.01,0),Vector3(.22,.015,.17),IRON)
	box(self,Vector3(3.9,.45,3.32),Vector3(.4,.88,.65),"203931")
	box(self,Vector3(3.7,.886,3.15),Vector3(.69,.012,.26),"284039")
	for y in [.92,1.13,1.34]:
		box(self,Vector3(.841,y,3.28),Vector3(1.16,.024,.48),STEEL)
		if y<1.3:
			for i in range(8):
				var x=.36+.137*i
				snack(x,y,i)
	var window=box(self,Vector3(.84,1.14,3.53),Vector3(1.16,.44,.009),"b1d6f11a")
	window.material_override=film(true)
	window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bevel(self,Vector3(3.1,.941,3.36),Vector3(.49,.1,.36),"262926")
	bevel(self,Vector3(3.1,1.085,3.29),Vector3(.37,.215,.05),IRON)
	register_sign=sign3(self,Vector3(3.1,1.09,3.32),"КАССА №1",.044,"cbecff")
	for i in range(12):box(self,Vector3(2.96+i%4*.09,1,3.39+i/4*.056),Vector3(.074,.022,.043),STEEL)
	box(self,Vector3(2.22,.91,3.4),Vector3(.46,.036,.34),IRON)
	for i in range(19):box(self,Vector3(2.03+i*.021,.931,3.4),Vector3(.007,.005,.32),STEEL)
	for i in 3:
		var mount=group(self,Vector3(i*.268,0,0))
		var lever
		tube(mount,Vector3(2.36,1.115,3.26),.064,.45,STEEL)
		for y in [.92,1.29,1.335]:tube(mount,Vector3(2.36,y,3.26),.071,.023,GOLD)
		tube(mount,Vector3(2.27,1.298,3.39),.035,.32,STEEL).rotation=Vector3(PI/2,-.6,0)
		tube(mount,Vector3(2.18,1.258,3.52),.019,.091,STEEL,.03)
		lever=group(mount,Vector3(2.224,1.313,3.46))
		tube(lever,Vector3(0,.085,0),.014,.18,GOLD)
		tube(lever,Vector3(0,.157,0),.024,.112,IRON,.032)
		group(lever,Vector3(0,.157,0),"LeverGrip")
		group(mount,Vector3(2.18,1.212,3.52),"PourOrigin")
		levers.append(lever)
		tube(mount,Vector3(2.24,1.199,3.193),.011,.556,IRON)
		box(mount,Vector3(2.24,1.504,3.193),Vector3(.255,.088,.025),"1c2927")
		var stock=preload("res://scripts/domain/stock.gd")
		price_signs.append(sign3(mount,Vector3(2.24,1.504,3.209),stock.NAMES[i]+"\n%d ₽/л"%stock.PRICE[i],.027,["ffdb7c","ffa680","f5c2ee"][i]))
		box(mount,Vector3(2.18,.92,3.42),Vector3(.245,.023,.32),IRON)
	group(self,Vector3(1.78,1.08,3.012),"HandoverPoint")
	lamp=light(Vector3(2.05,1.85,3.82),"fff1d2",0,1.45)
	details()
	finish_room()
	local_lights()
	Trim.contact(self,Vector3(3.1,.891,3.36),.79,.65,.76)
	Trim.contact(self,Vector3(2.42,.891,3.35),1.46,.65,.62)

func details():
	# Side wings, flats over the shop, steps and a recessed entrance.
	for x in [-4.,10.4]:
		box(self,Vector3(x,1.32,.42),Vector3(8,2.7,.78),"wall")
	box(self,Vector3(3.2,6,.45),Vector3(24,6.65,.9),"wall")
	for x in range(-7,15,3):
		for y in [4.23,7.17]:
			box(self,Vector3(x,y,-.04),Vector3(1.75,1.66,.14),"ded8cd")
			for s in [-1,1]:
				box(self,Vector3(x+s*.398,y,-.122),Vector3(.736,1.54,.03),"647484")
	for x in [.22,4.52,5.86]:
		box(self,Vector3(x,1.22,-.13),Vector3(.18,2.12,.15),"oak")
	box(self,Vector3(3.2,2.72,-.21),Vector3(6.52,.07,.61),IRON)
	box(self,Vector3(5.2,.012,-.64),Vector3(1.58,.026,1.22),"tile")
	for x in [1.06,3.8]:
		tube(self,Vector3(x,.816,.18),.096,.18,"a94e31",.128)
		for j in 17:
			var leaf=SphereMesh.new()
			leaf.radius=.038
			leaf.height=.31
			var a=part(self,Vector3(x+.1*sin(j),.959+.072*sin(3*j),.18+.1*cos(j)),leaf,["556330","32482a","6e803c"][j%3])
			a.rotation=Vector3(cos(j),0,-sin(j))
	box(self,Vector3(2.35,.704,.14),Vector3(4.16,.045,.36),"oak")
	# Shelf hardware, price strips and a hand towel.
	for x in [.27,1.405]:
		for z in [3.05,3.525]:tube(self,Vector3(x,1.12,z),.012,.464,STEEL)
		box(self,Vector3(1.55,.901,3.22),Vector3(.232,.02,.22),"43585d")
	for i in 4:box(self,Vector3(1.47+i*.012,.912,3.22),Vector3(.005,.002,.22),"d9d4c2")
	box(self,Vector3(.026,1.64,1.51),Vector3(.052,.95,1.23),"oak")
	box(self,Vector3(.062,1.64,1.51),Vector3(.023,.87,1.15),"203632")
	sign3(self,Vector3(.081,1.64,1.51),"ЖИГУЛЁК\n— на розлив —\nС собой",.112,"f9e3bc").rotation.y=PI/2
	for x in [1.72,2.79,3.5]:
		for j in 13:
			box(self,Vector3(x+.11*sin(j*3),.8902,3.51+.009*j),Vector3(.068,.0003,.0013),"a77650").rotation.y=sin(j)*.25

var pack_box
var holder
var roof
func snack(x,y,i):
	var packet=group(self,Vector3(x,y+.099,3.29))
	packet.rotation.z=.065*sin(3*i)
	var tone=["952e1e","935421","1b5545"][i%3]
	if i%3==0:
		packet.scale=Vector3(.91,.97,.88)
		packet.rotation.y=.17
	elif i%3==1:
		packet.scale=Vector3(.87,.86,1.06)
	else:
		packet.position.y-=.019
		packet.scale=Vector3(.98,.74,1.)
		tube(packet,Vector3(0,.097,0),.059,.024,"b49050")
		tube(packet,Vector3(0,-.093,0),.06,.013,"b49050")
	if i%3==0:
		bevel(packet,Vector3.ZERO,Vector3(.124,.143,.078),tone,.013)
		for dy in [-.081,.081]:box(packet,Vector3(0,dy,0),Vector3(.135,.018,.024),"eec87b")
	elif i%3==1:tube(packet,Vector3.ZERO,.067,.157,tone,.043).scale.z=.63
	else:tube(packet,Vector3.ZERO,.059,.18,tone).scale.z=.72
	for y1 in [-.068,.064]:
		box(packet,Vector3(0,y1,0),Vector3(.111,.007,.077),"e9b564")
	for side in [-1,1]:
		box(packet,Vector3(0,side*.08,0),Vector3(.115,.015,.013),tone)
		sign3(packet,Vector3(0,.039,side*.043),["СУХАРИ","ЛЕЩ","АРАХИС"][i%3],.022,"fff0bd",side<0)
		for j in (1 if i%3==1 else 5):
			var m=SphereMesh.new()
			m.radius=.012
			m.height=.028
			var nut=part(packet,Vector3(.028*sin(j*2),-.017+.018*cos(j*2),side*.039),m,"e2b765")
			if i%3==1:
				nut.scale=Vector3(2.6,1,.4)
				tube(packet,Vector3(.034,-.017,side*.039),.013,.018,"ffc777",.001).rotation.z=1.57
			elif i%3==0:nut.scale=Vector3(.42,1.25,.4)

func back_rooms():
	box(self,Vector3(3.2,-.05,7.65),Vector3(6.4,.1,4.1),"cement")
	box(roof,Vector3(0,0,4.85),Vector3(6.4,.1,4.1),"wall")
	for x in [0,3.2,6.4]:box(self,Vector3(x,1.35,7.65),Vector3(.1,2.7,4.1),"e1e3df" if x==0 else "wash")
	for x in [1.6,4.8]:
		box(self,Vector3(x,1.35,9.7),Vector3(3.2,2.7,.1),"e1e3df" if x<3 else "wash")
		light(Vector3(x,2.32,7.9),"d3ebff" if x<3 else "ffcb91",1.24 if x<3 else .52,3.12,false)
		if x<3:
			for dx in [-.11,.11]:box(self,Vector3(x+dx,2.56,7.9),Vector3(.084,.052,1.58),"cbecff")
	for span in [[0,1.1],[2.1,4.95],[5.95,6.4]]:
		box(self,Vector3((span[0]+span[1])/2.,1.35,5.65),Vector3(span[1]-span[0],2.7,.1),"wall")
	for x in [1.6,5.45]:
		var leaf=group(self,Vector3(x-.49,0,5.72))
		doors.append(leaf)
		var door_leaf=bevel(leaf,Vector3(.49,1.055,0),Vector3(.97,2.1,.043),"oak")
		door_leaf.material_override=material("oak").duplicate()
		door_leaf.material_override.uv1_world_triplanar=false
		tube(leaf,Vector3(.86,1,-.068),.019,.19,STEEL)
		box(self,Vector3(x,2.42,5.65),Vector3(1,.56,.11),"oak")
		sign3(self,Vector3(x,2.32,5.58),"СКЛАД" if x<3 else "КАМОРКА",.1,"fff2cc",true)
		for s in [-1,1]:box(self,Vector3(x+s*.5,1.07,5.65),Vector3(.045,2.14,.14),"oak")
	box(self,Vector3(4.4,1.35,5.37),Vector3(.09,2.7,.5),"wall")
	box(self,Vector3(1.6,1.06,9.61),Vector3(1,2.12,.06),IRON)
	sign3(self,Vector3(1.6,1.62,9.56),"ПРИЁМКА",.1,"fff2cc",true)
	box(self,Vector3(1.6,.43,9.31),Vector3(.86,.86,.48),STEEL)
	for i in 12:
		var rack=group(self,rack_pos(i))
		racks.append(rack)
		for h in [0.,.61]:box(rack,Vector3(0,h,0),Vector3(.54,.035,.51),STEEL)
		for s in [-1,1]:
			box(rack,Vector3(.22,.3,s*.245),Vector3(.03,.61,.03),STEEL)
			box(rack,Vector3(-.22,.3,s*.245),Vector3(.03,.61,.03),STEEL)
			for j in 7:box(rack,Vector3(.236,.057+.08*j,s*.245),Vector3(.002,.021,.009),"34363c")
		sign3(rack,Vector3(.278,.05,0),str(i+1),.05,"fff2cc").rotation.y=PI/2
	for i in 4:
		var p=Vector3(2.86,1.1,6.6+i*.63)
		box(self,p,Vector3(.39,.42,.55),"977650")
		sign3(self,p+Vector3(-.2,0,0),["½ л","1 л","1½ л","Крышки"][i],.068,"fff2cc").rotation.y=-PI/2
		box(self,p-Vector3.UP*.24,Vector3(.5,.05,.62),STEEL)
		var samples=[]
		stock_samples.append(samples)
		for j in 5:
			var spot=p+Vector3(0,.22,j*.101-.205)
			if i==3:
				var caps=group(self,spot)
				samples.append(caps)
				for k in 6:tube(caps,Vector3(.09*sin(k*2),.013+.018*(k%2),.015*cos(k)),.021,.02,"cfa642" if k%2 else "8e3724")
			else:
				var bottle=preload("res://assets/glb/EmptyPET.glb").instantiate()
				add_child(bottle)
				bottle.position=spot
				bottle.scale=Vector3.ONE*(.78+i*.15)
				for child in bottle.find_children("*","MeshInstance3D",true,false):child.material_override=material("b0dce398")
				samples.append(bottle)
	box(self,Vector3(4.13,.77,9.1),Vector3(1.43,.07,.72),"oak")
	for x in [3.52,4.74]:
		for z in [8.82,9.38]:box(self,Vector3(x,.38,z),Vector3(.07,.76,.07),IRON)
	for p in [Vector3(3.76,0,8.35),Vector3(4.48,0,8.35),Vector3(3.62,0,7.42),Vector3(3.62,0,6.65)]:
		var seat=group(self,p)
		seats.append(seat)
		box(seat,Vector3(0,.46,0),Vector3(.42,.07,.43),"oak")
		box(seat,Vector3(0,.77,-.19),Vector3(.42,.46,.06),"oak")
		for s in [-1,1]:
			for t in [-1,1]:tube(seat,Vector3(.18*s,.22,.18*t),.021,.44,IRON)
	box(self,Vector3(6.04,1,8.92),Vector3(.55,2,.98),"oak")

var doors=[]
var racks=[]
var seats=[]
func rack_pos(i):
	return Vector3(.35,.07+.61*(i/5),6.31+.546*(i%5 if i<10 else i-7))

var env
var outside
var window_light
var warm=[]
var stock_samples=[]
var spill
var time_factor=-1.
const Inventory=preload("res://scripts/domain/stock.gd")

func daylight(d):
	for i in 4:
		var units=Inventory.units(d,i+3)
		for j in 5:stock_samples[i][j].visible=j<units
	var f=smoothstep(61200.,73800.,float(d.clock))
	if absf(f-time_factor)<.002:return
	time_factor=f
	cold.light_energy=lerpf(2.12,.15,f)
	outside.light_energy=lerpf(4.25,.25,f)
	window_light.light_energy=lerpf(1.38,.13,f)
	spill.light_energy=lerpf(.21,1.98,f)
	env.background_color=Color("acc4d7").lerp(Color("16253d"),f)
	env.ambient_light_color=Color("eeeef1").lerp(Color("8da5ce"),f)
	env.ambient_light_energy=lerpf(.205,.092,f)
	for bulb in warm:bulb.light_energy=lerpf(.64,.99,f)

func finish_room():
	# Fascia, sill and a pool of light outside the window.
	spill=light(Vector3(2.62,1.43,-.44),"ffbc7c",.12,3.28)
	for x in [.21,4.55,5.87]:
		box(self,Vector3(x,1.28,-.238),Vector3(.148,2.55,.064),"233934")
	for y in [.62,2.08]:
		box(self,Vector3(2.37,y,-.109),Vector3(4.23,.055,.086),"273b39")
	for i in 33:
		box(self,Vector3(.25+i*.115,.42,3.014),Vector3(.109,.741,.036),["1f4139","22423b","214037"][i%3])
	box(self,Vector3(2.15,.796,2.993),Vector3(3.89,.025,.02),"fff2cc")
	for x in [1.32,2.46,3.6]:
		tube(self,Vector3(x,2.36,3.02),.008,.65,IRON)
		tube(self,Vector3(x,2.06,3.02),.153,.125,"b2793c",.06)
		tube(self,Vector3(x,1.997,3.02),.134,.012,"fff2cc")
		light(Vector3(x,1.93,3.02),"ffce93",.24,1.51)
	for i in 3:
		for j in 11:
			box(self,Vector3(2.075+.021*j+i*.268,.934,3.464),Vector3(.009,.005,.227),STEEL)
		tube(self,Vector3(2.36+i*.268,1.237,3.26),.067,.079,IRON)
		sign3(self,Vector3(2.24+i*.268,1.504,3.176),Inventory.NAMES[i],.031,"ffe7bd",true)
	# Keep D5 closed. The trolley occupies the recess beside the worktop.
	box(self,Vector3(3.14,1.35,7.66),Vector3(.026,2.69,3.96),"d5dbdc")
	for z in [6.24,8.674]:
		for x in [2.615,3.036]:box(self,Vector3(x,.79,z),Vector3(.038,1.58,.038),STEEL)
	box(self,Vector3(2.83,1.64,7.53),Vector3(.5,.041,2.62),STEEL)
	box(self,Vector3(1.6,.869,9.21),Vector3(.266,.009,.222),"553527")
	box(self,Vector3(1.6,.89,9.288),Vector3(.102,.01,.019),STEEL)
	for y in [.15,1.95]:box(self,Vector3(1.6,y,9.566),Vector3(.97,.032,.029),STEEL)
	box(self,Vector3(1.23,.97,9.513),Vector3(.137,.031,.064),STEEL)
	for z in [6.33,8.86]:
		box(self,Vector3(.35,.07,z),Vector3(.5,.132,.025),IRON)
	for x in [4.1,5.56]:
		box(self,Vector3(x,1.78,9.62),Vector3(.087,.236,.062),IRON)
		tube(self,Vector3(x,1.85,9.47),.122,.158,"bd8b52",.067)
		tube(self,Vector3(x,1.762,9.47),.101,.022,"fff2cc")
		light(Vector3(x,1.69,9.37),"ffbe72",.61,1.98)
	for z in [8.68,9.16]:tube(self,Vector3(5.748,1.06,z),.023,.081,GOLD).rotation.z=PI/2
	box(self,Vector3(5.76,1,8.92),Vector3(.012,1.93,.014),IRON)
	box(self,Vector3(4.22,.817,9.13),Vector3(.26,.021,.185),"443729").rotation.y=.22
	tube(self,Vector3(4.59,.879,9),.052,.137,"c6b998")

# Only the matching room's light list reaches each surface.
static func zone(pos):
	if pos.z>5.695:return 2 if pos.x<3.19 else 4
	if pos.z<-.01:return 8
	return 1

var cold
func local_lights():
	# Split the old continuous rear slab so it does not share lighting.
	for node in get_children():
		if not node is MeshInstance3D:continue
		if node.position.is_equal_approx(Vector3(3.2,-.05,7.65)):
			node.position.x=1.6
			node.mesh.size.x=3.2
			node.layers=2
			box(self,Vector3(4.8,-.05,7.65),Vector3(3.2,.1,4.1),"cement")
	for p in stock_samples:
		for sample in p:
			for m in sample.find_children("*","MeshInstance3D",true,false):m.layers=2
	spot(Vector3(3.82,2.43,3.88),Vector3(3.25,1.14,2.5),"ffddb2",1.58,3.7,51,1,true)
	spot(Vector3(1.43,2.37,3.78),Vector3(2.21,.97,3.25),"ffe0bb",1.05,2.9,48,1,true)
	cold=spot(Vector3(1.6,2.36,.18),Vector3(3.2,1.18,3.4),"bfdfff",2.,5.,53,1,false)
	for x in [1.6,4.8]:
		spot(Vector3(x,2.56,6.45),Vector3(x,.75,8.52),"e2efff" if x<3 else "ffc589",1.48 if x<3 else .78,4.3,53,2 if x<3 else 4,true)
	light(Vector3(3.8,1.68,3.37),"ffdbb4",.24,1.38)
	light(Vector3(2.62,1.76,2.32),"d3ebff",.32,1.46)

func spot(pos,target,tint,power,reach,angle,mask,shadow):
	var l=SpotLight3D.new()
	add_child(l)
	l.position=pos
	l.look_at(target)
	l.light_color=Color(tint)
	l.light_energy=power
	l.spot_range=reach
	l.spot_angle=angle
	l.spot_angle_attenuation=1.16
	l.light_cull_mask=mask
	l.light_specular=.58
	l.shadow_enabled=shadow
	l.shadow_bias=.027
	l.shadow_normal_bias=.53
	l.shadow_blur=1.6
	return l
