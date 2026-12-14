extends Node3D
const Payment=preload("res://scripts/domain/payment.gd")
var room
var panel
var keys={}
var hand_item
var screen
var reader
var base=Vector3(3.135,1.21,3.395)
var pocket=Vector3(3.645,1.012,3.59)
var offer=Vector3(3.48,1.365,3.28)
var active=false
var slide=0.
func setup(r):
	room=r
	reader=room.group(self,pocket)
	room.bevel(reader,Vector3.ZERO,Vector3(.149,.048,.215),"203d42")
	room.box(reader,Vector3(0,.026,-.05),Vector3(.115,.004,.071),"48ad98")
	room.tube(reader,Vector3(0,-.146,0),.018,.289,"203d42")
	reader.rotation.x=.45
	for i in 12:
		room.box(reader,Vector3((i%3-1)*.035,.029,.005+i/3*.024),Vector3(.029,.008,.018),["ba4238","cf9731","368460"][i%3] if i>8 else "353739")
	reader.hide()

var tray
var amounts=[]
var stacks={}
var hover=null
func button(id,x,y,w,h,color):
	var p=room.group(tray if typeof(id)==TYPE_INT else panel,Vector3(x,y,.017))
	room.box(p,Vector3.ZERO,Vector3(w,h,.012),color)
	var title=room.sign3(p,Vector3(0,0,.008),str(id),minf(.022,w*.36),"fff2cc")
	if str(id)=="OK":title.text="ВВОД"
	keys[id]=[p,w,h,title]

func open(pay):
	close()
	active=true
	slide=0.
	panel=room.group(self,base)
	panel.rotation.x=-.48
	var width=.306 if pay.card else .524
	room.bevel(panel,Vector3(0,0,-.024),Vector3(width+.034,.367,.065),"242323",.015)
	room.box(panel,Vector3.ZERO,Vector3(width,.342,.022),"192c26")
	screen=room.sign3(panel,Vector3(0,.127,.016),"",.019,"afffd9")
	if pay.card:
		for i in 12:
			var id=["1","2","3","4","5","6","7","8","9","C","0","←"][i]
			button(id,(i%3-1)*.083,.065-i/3*.051,.074,.044,"a82f36" if id=="C" else "40555c")
		button("OK",0,-.139,.241,.045,"207a4c")
	else:
		make_drawer()
	hand_item=room.group(self,offer)
	room.box(hand_item,Vector3.ZERO,Vector3(.134,.075,.005),"284553" if pay.card else "53886c")
	room.sign3(hand_item,Vector3(0,0,.004),"МИР" if pay.card else "%d ₽"%(pay.tender/100),.023,"fff2cc")
	reader.show()
	if not pay.card:
		var j=0
		for v in pay.notes:
			for n in pay.notes[v]:
				var pos=Vector3(.026*(j%5),.03*(j/5)-.08,.003*j+.008)
				if v>=50:room.box(hand_item,pos,Vector3(.081,.048,.004),"468267" if j%2 else "8a624b")
				else:room.tube(hand_item,pos,.02,.004,"bc8d48").rotation.x=PI/2
				room.sign3(hand_item,pos+Vector3(0,0,.003),str(v),.014,"fff2cc")
				j+=1

func close():
	active=false
	keys.clear()
	stacks.clear()
	amounts.clear()
	if is_instance_valid(tray):tray.queue_free()
	if is_instance_valid(panel):panel.queue_free()
	if is_instance_valid(hand_item):hand_item.queue_free()
	reader.hide()

func pick(cam,p):
	if not active or not panel.visible:return null
	for key in keys:
		var b=keys[key]
		var normal=b[0].global_basis.z
		var hit=Plane(normal,b[0].global_position+normal*.01).intersects_ray(cam.project_ray_origin(p),cam.project_ray_normal(p))
		if hit==null:continue
		var local=b[0].to_local(hit)
		if abs(local.x)<b[1]/2 and abs(local.y)<b[2]/2:return key
	return null

func press(id,bench):
	if not keys.has(id):return
	if typeof(id)==TYPE_INT and not stacks[id].visible and keys[id][4].text=="":return
	var p=keys[id][0]
	bench.pressed=p.global_position+Vector3(-.018,0,.035)
	bench.finger_time=.21
	p.position.z=.01
	var tw=p.create_tween()
	tw.tween_property(p,"position:z",.017,.12)

func update(dt,pay,v,bench):
	if not active:return
	pay.time+=dt
	var opening=pay.mode not in ["offer","taking","paid"]
	slide=move_toward(slide,1. if opening else 0.,dt*4)
	panel.position=base
	if not pay.card:tray.position.z=3.276+.376*slide
	panel.visible=slide>.01
	var moving=pay.mode=="processing"
	var f=smoothstep(.0,.56,pay.time)
	var point=offer
	hand_item.visible=pay.mode!="paid"
	if pay.card:
		screen.text=pay.amount if pay.amount else "—"
		screen.pixel_size=.00057
		if moving:
			point=offer.lerp(pocket+Vector3.UP*.04,f)
			hand_item.rotation.x=-PI*.45*f
		if pay.mode=="paid":
			var back=smoothstep(.84,1.32,pay.time)
			point=(pocket+Vector3.UP*.04).lerp(offer,back)
			hand_item.visible=true
			hand_item.rotation.x=-PI*.45*(1.-back)
	else:
		update_drawer(pay)
		if pay.mode=="taking" or moving:
			var end=base+Vector3(.06,-.13,.22)
			var pos=offer.lerp(end,(1.-f) if moving else f)
			hand_item.position=pos
			bench.pressed=pos
			bench.finger_time=.12
			if moving:
				for m in hand_item.get_children().slice(2):m.hide()
				hand_item.visible=pay.change>0
				hand_item.get_child(1).text="%d ₽"%(pay.change/100)
			elif pay.time>.58:pay.mode="drawer"
		elif pay.mode=="drawer":hand_item.hide()
	if pay.card or pay.mode=="offer":hand_item.position=point
	v.reach(0,point-Vector3(.02,0,.05),1.)

func make_drawer():
	for i in 3:
		var y=.117-i*.07
		var title=room.sign3(panel,Vector3(-.234,y,.016),["ЗАКАЗ","ПОЛУЧЕНО","НАБРАНО"][i],.031,"eee5cf")
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var value=room.sign3(panel,Vector3(.233,y,.016),"",.038,"fff2cc")
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		amounts.append(value)
		room.box(panel,Vector3(0,y-.035,.013),Vector3(.465,.0018,.002),"686957")
	button("Выдать",-.142,-.11,.19,.065,"ce8434")
	button("Сброс",.034,-.11,.137,.065,"45534b")
	button("Карта",.175,-.11,.125,.065,"45534b")
	keys["Выдать"][3].modulate=Color("251b13")
	for id in ["Сброс","Выдать","Карта"]:keys[id][3].pixel_size=.00046
	tray=room.group(self,Vector3(3.135,.982,3.276))
	tray.rotation.x=-PI/2
	room.box(tray,Vector3(0,0,-.045),Vector3(.599,.353,.096),"282623")
	room.box(tray,Vector3(.291,0,.026),Vector3(.005,.326,.047),"353432")
	room.bevel(tray,Vector3(0,-.177,-.022),Vector3(.606,.016,.121),"393631")
	room.box(tray,Vector3(0,-.187,-.036),Vector3(.32,.01,.021),"121110")
	room.tube(tray,Vector3(0,-.193,.003),.013,.018,"b29b6f")
	for i in 6:
		var id=Payment.DENOMS[i]
		var x=(i-2.5)*.097
		room.box(tray,Vector3(x-.048,0,.026),Vector3(.005,.326,.047),"353432")
		button(id,x,0,.091,.317,"1e1d1b")
		var p=keys[id][0]
		var stack=room.group(p,Vector3(0,.047,.009))
		stacks[id]=stack
		if i<4:
			var tone=["93b9a2","bf9a9f","cfad83","98b5c7"][i]
			for j in 3:
				room.box(stack,Vector3(.001*j,0,j*.003),Vector3(.077,.19,.002),tone)
			for s in [-1,1]:
				room.box(stack,Vector3(s*.032,0,.008),Vector3(.003,.166,.001),"786854")
			room.sign3(stack,Vector3(0,-.058,.01),str(id),.022,"473a37").rotation.z=PI/2
			room.tube(stack,Vector3(0,.015,.01),.023,.003,"b4a68b").rotation.x=PI/2
			for dx in [-.012,.012]:room.box(stack,Vector3(dx,.055,.018),Vector3(.004,.099,.006),"bbc0c6")
			room.box(stack,Vector3(0,.006,.018),Vector3(.035,.007,.008),"bbc0c6")
		else:
			for j in 6:
				var pos=Vector3(.015*cos(j*3),-.068+j*.028,j*.005)
				var radius=.023 if i==4 else .019
				room.tube(stack,pos,radius,.005,"b78640" if i==4 else "93908a").rotation.x=PI/2
				room.tube(stack,pos+Vector3.BACK*.003,radius*.81,.002,"dfb961" if i==4 else "bbc0c6").rotation.x=PI/2
				room.sign3(stack,pos+Vector3.BACK*.005,str(id),.014,"5a4935")
		keys[id][3].position=Vector3(0,-.104,.017)
		keys[id][3].pixel_size=.00037
		keys[id].append(room.sign3(p,Vector3(0,-.065,.017),"",.017,"ffdc99"))

func update_drawer(pay):
	tray.visible=slide>.01
	for i in 3:
		var amount=[pay.price,pay.tender if pay.accepted else 0,pay.change][i]
		amounts[i].pixel_size=.00043 if amount>=10000000 else .00059
		amounts[i].text=str(amount/100)+(",%02d"%(amount%100) if amount%100 else "")+" ₽"
	var cam=get_viewport().get_camera_3d()
	hover=pick(cam,get_viewport().get_mouse_position()) if cam else null
	for id in keys:
		var title=keys[id][3]
		if typeof(id)==TYPE_STRING:
			title.modulate=Color("ffcc72" if is_same(hover,id) else ("251b13" if id=="Выдать" else "fff2cc"))
			continue
		var free=pay.free_count(id)
		var count=pay.coins.get(id,0)
		stacks[id].visible=free>0
		title.pixel_size=.00031 if free>=1000 else .00037
		title.text=str(id)+" ₽\n"+(str(free)+" шт" if free else "пусто")
		title.modulate=Color("ffbd51" if is_same(hover,id) or count else ("fff2cc" if free else "bcb7ac"))
		keys[id][4].text="×"+str(count) if count else ""
