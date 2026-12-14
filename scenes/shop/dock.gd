extends Node3D
const B=preload("res://scripts/domain/branch.gd")
const S=B.S
var g
const NOTE=Vector3(2.33,1.43,5.575)
var paper
var marker
var label

func setup(game):
	g=game
	var r=g.room
	paper=r.group(self,NOTE)
	r.box(paper,Vector3.ZERO,Vector3(.22,.269,.006),"efdbab")
	r.sign3(paper,Vector3(0,0,-.005),"ВОВКЕ\n———\nПро хор",.044,"48332a",true)
	r.tube(paper,Vector3(0,.114,-.006),.012,.012,"b53425").rotation.x=PI/2
	marker=r.group(self,Vector3.ZERO)
	r.box(marker,Vector3.ZERO,Vector3(.028,.24,.53),"d99832")
	label=r.sign3(marker,Vector3(.02,0,0),"",.066,"27241e")
	label.rotation.y=PI/2
	build_cart(r)
	refresh()

func mount():
	return Vector3(.636,1.06,6.856 if g.book.branch.s==0 else 8.22)

func looking(p,reach=1.65):
	var v=p-g.cam.global_position
	return v.length()<reach and -g.cam.global_basis.z.dot(v.normalized())>.965

func held():return S.cargo(g.book,"carried")
func shelf(item):return g.room.rack_pos(item.slot)+Vector3(.26,.26,0)

func hint():
	if g.stage in [2,3,4,6] and not held():return ""
	var h=held()
	if h:
		if looking(shelf(h),2.02):return "E   Поставить в ячейку %d"%(h.slot+1)
		if looking(load_point(),1.72):return "E   Вернуть на тележку"
		return ""
	if g.office.first(g.book,"arrived")>0 and looking(g.office.slip,1.56):return "E   Принять накладную"
	if S.cargo(g.book,"signed") and looking(load_point(),1.72):return "E   Взять кегу"
	if not g.book.has("memo") and looking(NOTE,1.35):return "E   Прочитать записку"
	if g.book.branch.get("rack",0) and looking(mount()):return "E   Установить стеллаж"
	return ""

func act():
	if not hint():return false
	var d=g.book.duplicate(true)
	var h=S.cargo(d,"carried")
	var item=S.cargo(d,"signed")
	if h:
		if looking(shelf(h),2.02):
			if S.place(d,h.id,"carried"):commit(d,"Кега №%d на полке"%h.id)
		else:
			h.state="signed"
			commit(d,"Кега на тележке")
	elif looking(g.office.slip,1.56) and g.office.first(d,"arrived")>0:
		var id=g.office.first(d,"arrived")
		if S.accept(d,id):commit(d,"Накладная №%d принята"%id)
	elif item and looking(load_point(),1.72):
		item.state="carried"
		commit(d,"Отнесите кегу в ячейку %d"%(item.slot+1))
	elif looking(NOTE,1.35) and not d.has("memo"):
		d.memo={"start":d.serial,"lot":0,"seen":false}
		commit(d,"Вовка, хор просил «Янтарное». Сухое у них только горло.  — Сумкин")
		g.msg_time=7.
	elif B.install(d):commit(d,"Стеллаж S%d установлен"%d.branch.s)
	return true

func commit(d,message):
	if not g.store.save(d):
		g.say("Ошибка записи. Повторите")
		return
	g.book.merge(d,true)
	if g.pay:g.pay.drawer=g.book.drawer
	g.say(message)
	ping(false)
	refresh()

func refresh():
	paper.visible=not g.book.has("memo")
	cargo_view()
	var level=g.book.branch.get("rack",0)
	marker.visible=level>0
	if level:
		marker.position=mount()
		label.text="S%d   МОНТАЖ"%level

var cart
var cargo=[]
var tags=[]
var guide
var audio
var bell
var knock

func load_point():return Vector3(2.24,.62,9.12)

func build_cart(r):
	cart=r.group(self,Vector3(2.49,.18,9.19))
	r.box(cart,Vector3.ZERO,Vector3(.84,.065,.51),r.STEEL)
	for dx in [-.33,.33]:
		for dz in [-.18,.18]:
			r.tube(cart,Vector3(dx,-.08,dz),.092,.047,r.IRON).rotation.z=PI/2
	for dz in [-.21,.21]:r.tube(cart,Vector3(.415,.43,dz),.019,.88,r.STEEL)
	r.tube(cart,Vector3(.415,.86,0),.026,.46,"bb6835").rotation.x=PI/2
	for i in 4:
		var drum=g.office.drums[0].duplicate()
		add_child(drum)
		drum.rotation.y=0
		cargo.append(drum)
		drum.get_child(-1).hide()
		tags.append(drum.get_child(-2))
	guide=r.group(self,Vector3.ZERO)
	r.box(guide,Vector3.ZERO,Vector3(.024,.043,.47),"fff2cc")
	audio=AudioStreamPlayer.new()
	add_child(audio)
	bell=tone(true)
	knock=tone(false)

func tone(ring):
	var wav=AudioStreamWAV.new()
	var bytes=PackedByteArray()
	for i in (17000 if ring else 3600):
		var t=i/22050.
		var freq=1046 if t<.24 else 784
		var signal_value=sin(TAU*t*freq)*exp(-6*(t if t<.24 else t-.24)) if ring else sin(TAU*t*(146-250*t))*exp(-31*t)
		bytes.append(int(128+53*signal_value))
	wav.mix_rate=22050
	wav.data=bytes
	return wav

func ping(ring):
	audio.stream=bell if ring else knock
	audio.play()

func arrivals():
	var last=g.book.get("notified_delivery",0)
	for item in g.book.lots:
		if item.state=="arrived" and item.id>last:
			g.book.notified_delivery=item.id
	if g.book.get("notified_delivery",0)>last:ping(true)

func show_load(index,item,pos):
	var drum=cargo[index]
	drum.show()
	drum.position=pos
	tags[index].text="№%d  %s
5 л  •  место %d"%[item.id,S.NAMES[item.sku],item.slot+1]

func cargo_view():
	for drum in cargo:drum.hide()
	guide.hide()
	var n=0
	for state in ["signed","arrived"]:
		for b in g.book.lots:
			if b.sku>=3 or b.state!=state or n>=2:continue
			show_load(n,b,Vector3(2.28+.394*n,.22,9.18))
			n+=1
	cart.visible=n>0
	var h=held()
	if h:
		show_load(2,h,Vector3.ZERO)
		cargo[2].global_transform=g.cam.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(.224,-.51,-.55))
		cargo[2].scale=Vector3.ONE*.66
		guide.show()
		guide.position=shelf(h)+Vector3(.025,-.219,0)
	var porter=S.cargo(g.book,"porter")
	if porter and g.staff:show_load(3,porter,g.staff.position+g.staff.basis*Vector3(0,.68,.34))
