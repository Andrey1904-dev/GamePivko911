extends Node3D
const Order=preload("res://scripts/domain/order.gd")
const Visitor=preload("res://scenes/customers/visitor.gd")
var dock=preload("res://scenes/shop/dock.gd").new()
var room=preload("res://scenes/shop/interior.gd").new()
var bench=preload("res://scenes/player/counter.gd").new()
var body=CharacterBody3D.new()
var cam=Camera3D.new()
var store=preload("res://scripts/save/store.gd").new()
var book
const Eco=preload("res://scripts/domain/economy.gd")
var office=preload("res://scripts/interaction/office.gd").new()
var speed=Eco.RATE
var fraction=0.
var forced_cash=0
var controlled_case=false
var officer
var case_id=0
var talking=false
func disputes():
	if officer or o or office.tab or selector or people.size():return
	case_id=Eco.issue(book)
	if not open or book.branch.inspection:return
	if case_id and book.ledger[case_id].issue!="police":return
	if not case_id and not book.branch.complaint:return
	officer=Visitor.new()
	add_child(officer)
	officer.setup(1)
	room.sign3(officer,Vector3(0,1.25,.211),"ПОЛИЦИЯ",.043,"fff2cc")
	room.tube(officer,Vector3(0,1.706,0),.137,.083,"18263b")
	room.tube(officer,Vector3(0,1.651,.11),.093,.012,"20222b")
	room.sign3(officer,Vector3(0,1.718,.144),"★",.046,"ffd679")

func response(c):
	var id=case_id
	if office.tab=="receipt" and c==KEY_H:
		for key in book.ledger:
			if typeof(key)==TYPE_INT and book.ledger[key].get("due",0):
				id=key
				break
	if not id or o:return false
	if c==KEY_Y and not talking:return false
	var d=book.duplicate(true)
	var action_name="refund" if c==KEY_H else ("refuse" if c==KEY_L else "fine")
	if not Eco.respond(d,id,action_name):
		say("Проверьте размен в ящике")
		return true
	if not store.save(d):
		say("Ошибка записи")
		return true
	book.merge(d,true)
	if officer:officer.depart()
	officer=null
	talking=false
	case_id=0
	office.tab=""
	say({"refund":"Сдача возвращена","refuse":"Отказ записан","fine":"Игровой штраф оформлен"}[action_name])
	return true
var save_in=15.
var closing=false
var until_visit=0.
const Business=preload("res://scripts/domain/business.gd")
var notice=""
func set_light():
	room.lamp.light_energy=.94 if book.lamp else 0.

var sequence=[]
var since=0.
var current
var o
var stage=0
var timer=0.
var hud
var fine=false
var open=false
var people=[]
var testing=false
func _ready():
	add_child(crew)
	add_child(room)
	add_child(bench)
	bench.setup(room)
	add_child(body)
	body.add_child(cam)
	cam.fov=60
	cam.near=.025
	body.position=Vector3(2,0,4.1)
	cam.position.y=1.7
	cam.rotation.x=deg_to_rad(-5)
	var ui=CanvasLayer.new()
	ui.name="UI"
	add_child(ui)
	hud=preload("res://scripts/ui/overlay.gd").new()
	ui.add_child(hud)
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	book=store.restore()
	office.setup(room)
	add_child(dock)
	dock.setup(self)
	if dock.held():body.position=Vector3(1.6,0,8.52)
	office.signs=room.price_signs
	set_light()
	add_child(register)
	register.setup(room)
	hud.setup(self)
	if store.warning:say(store.warning)
	elif book.next_id==1:say("Подойди к входной двери")
	if not book.closed:
		open=not book.paused
		until_visit=35.
		if book.pending:restore_counter()

	display()

const Stock=preload("res://scripts/domain/stock.gd")
const Catalog=preload("res://scripts/domain/catalog.gd")
const Payment=preload("res://scripts/domain/payment.gd")
var register=preload("res://scenes/shop/register.gd").new()
var pay
var profile
var greeting=""
var pickup=0.
var message=""
var msg_time=0.
var selector=false
var choice=0
var saved_view
var resume_view=false
func say(s):
	message=s
	msg_time=3.

func start():
	if open or store.blocked or book.clock>=Eco.END:return
	if book.closed:Eco.start(book)
	book.paused=false
	open=true
	store.warning=""
	notice=""
	if not store.save(book):say("Ошибка сохранения")
	office.refresh(book)
	disputes()
	if not current and not officer and not case_id and not book.branch.inspection:spawn()

func clock_step(dt):
	if not book.started or book.clock>=Eco.END:return
	fraction+=dt*speed
	var seconds=int(fraction)
	if seconds<=0:return
	fraction-=seconds
	book.clock=mini(Eco.END,book.clock+seconds)
	var changed=Stock.events(book)
	if changed:dock.arrivals()
	if o and o.flowing and not book.kegs[o.tap]:o.flowing=false
	if book.clock>=Eco.END:close_shift()
	save_in-=dt
	if changed or save_in<=0:
		save_in=15.
		if not store.save(book):say("Ошибка сохранения")

func spawn():
	var k=0 if book.next_id==1 else randi_range(0,49)
	if sequence:k=sequence.pop_front()
	var v=Visitor.new()
	add_child(v)
	v.setup(k)
	people.append(v)
	until_visit=Eco.interval(book)*randf_range(.65,1.35)

func close_shift():
	if not open:return
	open=false
	book.paused=true
	if book.branch.active:book.branch.ended=true
	B.stop(book.branch)
	if o:o.act("stop",0)
	for v in people.duplicate():
		if v!=current:
			v.depart()
			people.erase(v)
	if not store.save(book):say("Ошибка сохранения")

func checkpoint():
	if current or not book.started:return
	var d=book.duplicate(true)
	var day=d.day
	if not Eco.finish(d):return
	var next=d.shift
	d.shift=d.ledger["day%d"%day]
	d.report=office.report(d)
	d.shift=next
	Stock.events(d)
	if store.save(d):
		book.merge(d,true)
		office.tab=""
		notice="День завершён. J — итоги"
		fraction=0.
	else:office.note="Ошибка записи"

func stock_action(i,_connect_only):
	if store.blocked or register.active:return
	var d=book.duplicate(true)
	if not Stock.connect_keg(d,i):notice="Верните пустую кегу через I и проверьте резерв"
	elif not store.save(d):notice="Ошибка записи"
	else:
		book.merge(d,true)
		notice=Stock.NAMES[i]+" подключён"
	say(notice)

func accept(v):
	current=v
	profile=Catalog.get_profile(v.kind)
	greeting=profile.again if book.visits.has(v.kind) else profile.first
	if v.kind==3 and book.has("memo") and book.memo.lot and not book.memo.seen and Stock.available(book,1)>=profile.volume:
		greeting="«Янтарное» привёз! Вова, ты теперь у нас первая скрипка."
		book.memo.seen=true
		if not store.save(book):book.memo.seen=false
	book.visits[v.kind]=book.visits.get(v.kind,0)+1
	o=Order.new(book,book.next_id,v.kind,profile.tap,profile.volume)
	if Stock.available(book,o.tap)<profile.volume:book.branch.miss[o.tap]+=1
	book.next_id+=1
	stage=1
	since=0.
	current.play("Order")
	bench.bottle(o.goal,o.tap)
	msg_time=0.

func restore_counter():
	var r=book.pending
	sequence=[r.kind]
	spawn()
	current=people[0]
	current.path.clear()
	current.position=Vector3(3.7,0,2.56)
	profile=Catalog.get_profile(r.kind)
	o=Order.new(book,r.id,r.kind,r.tap,r.volume)
	o.bottles=r.items.duplicate(true)
	for b in o.bottles:
		bench.bottle(b.size,o.tap)
		bench.beer.show()
		bench.beer.scale.y=.188
		bench.beer.position.y=.098
		bench.head.hide()
		for bubble in bench.bubbles:bubble.hide()
		bench.park()
	o.ready=o.bottles.size()
	o.price=r.price
	stage=6 if r.status=="paid" else 5
	o.state=stage
	o.cost=r.get("cost",0)
	o.parts=r.get("parts",[])
	o.quote=r.get("quote",{})
	pay=Payment.new(o,profile.money,r)
	if stage==6:
		pay.mode="paid"
		pickup=-1.
	else:say("Заказ восстановлен. E у кассы")

func swap(i):
	if not o or stage>2 or o.ready or Stock.available(book,o.tap)>=o.volume:return
	if Stock.available(book,i)<o.volume:
		say("Недостаточно выбранного сорта")
		return
	if profile.flex:
		o.tap=i
		o.reprice()
		bench.tap=i
		bench.stream.position.x=bench.outlet(i).x
		bench.beer.material_override=bench.liquid_material(Stock.COLORS[i],false)
		bench.stream.material_override=bench.beer.material_override
	say(profile.swap+("  ✓ "+Stock.NAMES[i] if profile.flex else "  •  Отказ"))

func finish():
	register.close()
	bench.clear_order()
	room.register_sign.text="КАССА №1"
	current.depart()
	people.erase(current)
	current=null
	o=null
	pay=null
	timer=0
	stage=0
	if closing:checkpoint()
	elif not store.save(book):say("Ошибка сохранения")

func cancel():
	if not o or stage>=6 or pay and pay.mode=="processing":return
	if register.active:exit_register()
	o.cancel()
	book.pending={}
	finish()

func action(a):
	if not o:return
	if a=="stop":
		o.act(a,0)
		return
	if timer>0 or stage>=5:return
	if a in ["place","pull","cap"] and not reachable():
		say("Подойди ближе")
		return
	var selected=aimed_tap()
	if a in ["place","pull"] and selected!=o.tap:
		say("Выбери кран «"+Stock.NAMES[o.tap]+"»")
		return
	if a=="pull" and bench.pet.position.distance_to(bench.outlet(o.tap))>.003:return
	if not o.act(a,selected):
		if a=="take" and not Stock.units(book,2+o.goal/500):say("Нет ПЭТ. T — заказ")
		if a=="cap" and not Stock.units(book,6):say("Нет крышек. T — заказ")
		return
	stage=o.state
	if a=="take" and book.branch.get("prepared",false):
		book.branch.prepared=false
		timer=.25
	if a in ["take","place"]:
		bench.hands[0].get_node("AnimationPlayer").play("Grip")
		if not timer:timer=.46
	if a=="cap":timer=.65

func ready_bottle():
	bench.park()
	o.put_down()
	stage=o.state
	if stage==1:bench.bottle(o.goal,o.tap)
	else:
		pay=Payment.new(o,500 if testing and forced_cash else profile.money,{},forced_cash if testing else 0)
		book.pending=pay.record(o)
		if not store.save(book):say("Ошибка записи заказа")
		room.register_sign.text="%d ₽\n%s"%[o.price/100,"КАРТА" if pay.card else "НАЛИЧНЫЕ"]
		since=0.

func enter_register():
	if stage!=5 or register.active:return
	if not resume_view:saved_view=cam.global_transform
	resume_view=false
	register.open(pay)
	msg_time=0.
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func exit_register():
	if stage==6:
		var old=cam.global_transform
		body.rotation.y=0
		cam.global_transform=old
		saved_view=Transform3D(Basis(Vector3.RIGHT,-.31),body.global_position+Vector3.UP*1.7)
	register.close()
	current.solvers[0].influence=0
	resume_view=true
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func camera_step(dt):
	if register.active:
		var goal=Vector3(3.405,1.69,4.19)
		cam.global_position=cam.global_position.lerp(goal,minf(1,dt*10))
		var b=Basis.looking_at(Vector3(3.24,1.11,3.51)-goal)
		cam.global_basis=cam.global_basis.slerp(b,minf(1,dt*10))
	elif resume_view:
		cam.global_transform=cam.global_transform.interpolate_with(saved_view,minf(1.,dt*12.))
		if cam.global_position.distance_to(saved_view.origin)<.002:
			cam.global_transform=saved_view
			resume_view=false

func collect(dt):
	pickup+=dt
	if pickup<0:return
	var amount=smoothstep(0.,.52,pickup)
	for i in bench.tray.size():
		var p=bench.tray[i]
		var point=bench.slot(i)+Vector3(0,.116,-.045)
		current.reach(i,point,amount)
		if pickup>=.56 and p.get_parent()==bench:
			p.reparent(current,true)
			current.carried.append(p)
		if pickup>=.56:
			var f=smoothstep(.56,1.25,pickup)
			var target=current.to_global(current.rest(i))+Vector3(0,-.116,.045)
			var dest=bench.slot(i).lerp(target,f)
			dest.y+=sin(PI*f)*.215
			p.global_position=dest
			current.reach(i,dest+Vector3(0,.116,-.045),1.)
	if pickup<1.3:return
	var d=book.duplicate(true)
	d.ledger[o.id].status="given"
	d.completed_order_ids.append(o.id)
	d.pending={}
	if not store.save(d):
		say("Не удалось сохранить выдачу")
		return
	book.merge(d,true)
	for ik in current.solvers:ik.influence=0.
	room.register_sign.text="КАССА №1"
	finish()

func advance(dt):
	hud.advance(dt)
	clock_step(dt)
	staff_step(dt)
	for i in 2:
		var leaf=room.doors[i]
		var close=body.position.distance_to(leaf.position)<1.9 or (i==0 and staff and absf(staff.position.z-5.7)<1.5) or (i==1 and book.branch.guests.any(func(v):return absf(v.z-5.7)<1.6))
		leaf.rotation.y=move_toward(leaf.rotation.y,(1.56 if i==0 else -1.56) if close else 0.,dt*5)
	timer=maxf(0,timer-dt)
	msg_time=maxf(0,msg_time-dt)
	camera_step(dt)
	disputes()
	guest_step(dt)
	if open and not selector and not officer and not case_id and not book.branch.inspection and not book.branch.complaint:
		until_visit-=dt
		if until_visit<=0 and people.size()<3:spawn()
	if current:
		since+=dt
		if stage==1 and o.price>profile.budget and since>5:
			say(profile.name+"   /   Для меня дорого, в другой раз.")
			cancel()
		if current and since>profile.patience and stage<5:
			say(profile.name+" уходит. "+profile.wait)
			cancel()
	var near=book.branch.guests.any(func(v):return v.z<1.1)
	for v in get_children():
		if v is Visitor and not v.is_queued_for_deletion():
			if abs(v.position.z)<1.07 and v.position.x>4.7:near=true
			if v==officer:
				if v.step(dt,0) and not talking:
					talking=true
					v.play("Order")
					inspect_room()
				continue
			if v.step(dt,people.find(v)) and current==null:accept(v)
	room.door.rotation.y=move_toward(room.door.rotation.y,-1.56 if near else 0.,dt*5)
	if o:
		if o.flowing and (not reachable(true) or aimed_tap()!=o.tap or not focus() or hud.modal()):action("stop")
		o.tick(fine)
		if stage==4 and timer<=0 and bench.cap.visible and bench.pet.position.distance_to(bench.slot(o.ready))<.003:ready_bottle()
		if register.active:
			register.update(dt,pay,current,bench)
			if pay.mode=="processing" and pay.time>.84 and pay.commit(o,store,testing and controlled_case):
				stage=6
				pickup=-1.05
		if stage==6:
			if pickup>-.36 and register.active:exit_register()
			collect(dt)
	bench.update(dt,o,7 if stage==4 and timer<=0 else stage,cam)

func aimed_tap():
	var dir=-cam.global_basis.z
	if dir.z>=-.05:return -1
	var x=cam.global_position.x+dir.x*(3.52-cam.global_position.z)/dir.z
	return roundi((x-2.18)/.268)

func at_sign():
	var v=office.board.global_position-cam.global_position
	return v.length()<1.45 and -cam.global_basis.z.dot(v.normalized())>.958 and book.clock<Eco.END

func reachable(holding=false):
	var p=body.position
	var t=bench.outlet(o.tap)
	return p.z>=3.89 and absf(p.x-t.x)<.36 and Vector2(p.x-t.x,p.z-t.z).length()<(.95 if holding else .85) and bench.can_grip(p,o.tap)

func focus():
	if not o or stage>=6:return false
	if stage==1 and (body.position.z<3.89 or body.position.distance_to(Vector3(1.86,0,4.04))>(.49 if book.branch.holder else .35)):return false
	if stage in [2,3] and not reachable(o.flowing):return false
	if stage==5 and (body.position.z<3.89 or body.position.distance_to(Vector3(3.1,0,4.05))>.49):return false
	var p=[Vector3.ZERO,bench.START+Vector3.UP*.14,bench.outlet(o.tap)+Vector3.UP*.23,bench.outlet(o.tap)+Vector3.UP*.25,Vector3.ZERO,Vector3(3.1,1.08,3.35)][stage]
	var d=p-cam.global_position
	return d.length()<2.3 and -cam.global_basis.z.dot(d.normalized())>.87

func save_payment():
	book.pending=pay.record(o)
	if not store.save(book):say("Ошибка записи кассы")

func card_instead():
	if pay.mode not in ["offer","drawer"]:return
	var previous=pay.record(o)
	if not pay.return_for_card():return
	book.pending=pay.record(o)
	if not store.save(book):
		book.pending=previous
		pay=Payment.new(o,profile.money,previous)
		pay.status="Ошибка записи"
		return
	register.open(pay)

func payment_input(e):
	if pay.mode in ["processing","paid"]:return
	if e is InputEventKey and e.pressed and not e.echo:
		var c=e.physical_keycode
		if c==KEY_ESCAPE:exit_register()
		elif c==KEY_K:card_instead()
		elif c==KEY_R and pay.mode=="drawer":
			pay.reset_change()
			save_payment()
		elif c==KEY_X:cancel()
		elif c==KEY_D and pay.topup():save_payment()
		elif c==KEY_SPACE and not pay.card:pay.confirm(book.cash_kopecks)
		elif pay.card:
			if c in [KEY_ENTER,KEY_KP_ENTER]:pay.confirm(book.cash_kopecks)
			elif c==KEY_BACKSPACE:pay.digit("←")
			elif c==KEY_C:pay.digit("C")
			elif c>=KEY_0 and c<=KEY_9:pay.digit(str(c-KEY_0))
			elif c>=KEY_KP_0 and c<=KEY_KP_9:pay.digit(str(c-KEY_KP_0))
	if e is InputEventMouseButton and e.pressed and e.button_index in [1,2]:
		if pay.mode=="offer" and e.button_index==1:
			pay.accepted=true
			pay.mode="taking"
			save_payment()
			pay.time=0
			return
		var id=register.pick(cam,e.position)
		if id==null:return
		register.press(id,bench)
		if pay.card and e.button_index==1:
			if id=="OK":pay.confirm(book.cash_kopecks)
			else:pay.digit(id)
		elif pay.mode=="drawer":
			if typeof(id)==TYPE_STRING:
				if e.button_index!=1:return
				match id:
					"Выдать":pay.confirm(book.cash_kopecks)
					"Сброс":pay.reset_change();save_payment()
					"Карта":card_instead()
				return
			pay.choose(id,1 if e.button_index==1 else -1)
			save_payment()

func _input(e):
	if hud and hud.handle(e):return
	game_input(e)
	if hud and e is InputEventKey:hud.update_view()

func game_input(e):
	if register.active:
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_O:
			close_shift()
			return
		payment_input(e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var c=e.physical_keycode
		if c==KEY_E and not office.tab and at_sign():c=KEY_O
		if book.branch.inspection and not office.tab and c!=KEY_T:return
		if c in [KEY_H,KEY_L,KEY_Y] and not book.branch.inspection and response(c):return
		if book.branch.inspection and c in [KEY_ESCAPE,KEY_T]:
			office.confirm=""
			office.note=""
			office.tab="" if office.tab else "case"
			return
		if officer and c!=KEY_O and not book.branch.inspection:return
		if not selector and stage!=6:
			if office.key(c,self):return
			if c==KEY_E and dock.act():return
			if c==KEY_N and book.started and not o:
				close_shift()
				office.tab="report"
				office.note=""
				return
			if c==KEY_E and dock.held():
				say("Сначала поставьте кегу на полку")
				return
		if c in [KEY_F6,KEY_G] and stage!=6 and not case_id and book.clock<Eco.END:
			selector=not selector
			action("stop")
			return
		if selector:
			match c:
				KEY_LEFT:choice=posmod(choice-1,50)
				KEY_RIGHT:choice=(choice+1)%50
				KEY_UP:choice=(choice+10)%50
				KEY_DOWN:choice=posmod(choice-10,50)
				KEY_ESCAPE:selector=false
				KEY_ENTER:
					selector=false
					sequence=[choice]
					if not open and not closing:
						start()
						if current and open and people.size()<3:spawn()
					elif open and people.size()<3:spawn()
			return
		match c:
			KEY_ESCAPE:
				action("stop")
				if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			KEY_O:
				if open:close_shift()
				elif closing and not current:checkpoint()
				elif not closing:start()
			KEY_1,KEY_2,KEY_3:
				if o and stage<=2:swap(c-KEY_1)
				else:
					action("stop")
					office.tab="phone"
					office.cart=c-KEY_1
					office.quantity=1
			KEY_F1,KEY_F2,KEY_F3:stock_action(c-KEY_F1,true)
			KEY_7,KEY_8,KEY_9:stock_action(c-KEY_7,true)
			KEY_4,KEY_5:
				if book.closed:
					notice=Business.purchase(book,store,c-KEY_4+1,book.transaction+1)
					set_light()
			KEY_X:cancel()
			KEY_E:
				if focus():
					if stage==5:enter_register()
					else:action(["","take","place","cap",""][stage])
				elif stage==1:say("Возьми ПЭТ слева от кранов")
				elif stage in [2,3,5]:say("Подойди ближе")
	if selector or resume_view or stage==6 or office.tab:return
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		body.rotate_y(-e.relative.x*.002)
		cam.rotation.x=clampf(cam.rotation.x-e.relative.y*.002,-1.34,1.19)
	if e is InputEventMouseButton and e.button_index==1:
		if not e.pressed:action("stop")
		elif Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		elif focus() and stage==3:action("pull")
func _physics_process(dt):
	if testing:return
	var x=int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var z=int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	walk(body.basis*Vector3(x,0,z).normalized()*dt*1.65)
	fine=Input.is_key_pressed(KEY_SHIFT)
	advance(dt)
	display()

func display():
	room.daylight(book)
	dock.refresh()
	office.refresh(book)
	room.holder.visible=book.branch.holder
	for i in room.racks.size():room.racks[i].visible=i<Stock.capacity(book)
	for i in 2:room.seats[i+2].visible=book.branch.k>=i+2
	hud.update_view()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and o:action("stop")

func walk(delta):
	if hud.modal() or register.active or resume_view or stage in [4,6]:return
	for step in [Vector3(delta.x,0,0),Vector3(0,0,delta.z)]:
		var p=body.position+step
		if p.z>5.04 and p.z<5.4 and absf(p.x-4.4)<.25:continue
		if p.z>6.1 and p.x>2.34 and p.x<3.2 and p.z<9.:continue
		if p.z>6.13 and p.x>3.2 and p.x<4.13 and book.branch.k>=2:continue
		if dock.held() and p.z<6.:continue
		if p.z>8.96 and p.x<3.2:continue
		if p.z>8.11 and p.x>5.54:continue
		if p.x<.24 or p.x>6.16 or p.z<.39 or p.z>9.3:continue
		if p.x<4.34 and p.z>2.75 and p.z<3.91:continue
		if p.z>5.34 and p.z<5.96 and absf(p.x-1.6)>.3 and absf(p.x-5.45)>.3:continue
		if p.z>5.4 and absf(p.x-3.2)<.26:continue
		if p.z>5.99 and (p.x<.78 or p.x>5.92 or (p.x>3 and p.x<4.96 and p.z>7.72)):continue
		if stage==2 and (timer>0 or p.z>4.35 or p.x>3.1 or p.x<1.53):continue
		body.position=p

var staff
var crew=Node3D.new()
var work_time=0.
func staff_step(dt):
	var b=book.branch
	room.pack_box.visible=b.staff=="working" and b.get("prepared",false)
	if b.staff!="working":
		if staff:staff.queue_free();staff=null
		return
	if not staff:
		staff=Visitor.new()
		crew.add_child(staff)
		staff.setup(34)
		staff.position=Vector3(1.6,0,7)
	work_time+=dt
	var invoice=office.first(book,"arrived")
	var signed_id=office.first(book,"signed")
	var empty=office.first(book,"empty")
	var freight=Stock.cargo(book,"porter")
	var target=Vector3(1.6,0,8.52 if invoice>0 or signed_id>0 else (6.7 if empty>0 or o else 4.7))
	if freight:target=Vector3(1.1,0,room.rack_pos(freight.slot).z)
	staff.position=staff.position.move_toward(target,dt)
	staff.rotation.y=0 if target.z>staff.position.z else PI
	if staff.position!=target:
		staff.play("Walk")
		return
	staff.play("Wait")
	if work_time<4:return
	work_time=0.
	if freight:
		b.task="Кега на полке" if Stock.place(book,freight.id,"porter") else "Нет места"
	elif invoice>0:
		if Stock.accept(book,invoice):b.task="Принята накладная №%d"%invoice
	elif signed_id>0:
		for item in book.lots:
			if item.id!=signed_id:continue
			if item.sku<3:
				item.state="porter"
				b.task="Несу кегу №%d"%item.id
			else:Stock.place(book,signed_id)
	elif empty>0:b.task="Кега возвращена" if Stock.give_back(book,empty) else "Возврат недоступен"
	elif not o:
		b.prepared=true
		b.task="Тара у стойки"
	else:b.task="Ожидает у склада"
	store.save(book)

const B=preload("res://scripts/domain/branch.gd")
var actors={}
var forced_roll=-1
func dismiss():
	if officer:officer.depart()
	officer=null
	case_id=0
	talking=false

func inspect_room():
	var d=book.duplicate(true)
	B.inspect(d,case_id,forced_roll if testing else -1)
	if d.branch.inspection and case_id:d.ledger[case_id].issue="declined"
	if not store.save(d):
		talking=false
		return
	book.merge(d,true)
	if d.branch.inspection:
		office.tab="case"
		office.note=""
		office.confirm=""
	elif not case_id:
		say("Проверка завершена. Нарушений нет.")
		dismiss()

func guest_step(dt):
	var b=book.branch
	var now=Stock.now(book)
	if b.inspection:return
	var dirty=false
	if b.active and open and now>=b.next and b.visits+b.guests.size()<B.LIMIT[b.k] and b.guests.size()<b.k:
		b.next=now+randi_range(510,1260)
		b.serial+=1
		var seat=0
		for i in 3:
			if not b.guests.any(func(v):return v.seat==i):
				seat=i
				break
		b.guests.append({"id":"visit:%d"%b.serial,"kind":randi_range(3,49),"x":5.2,"z":-.81,"seat":seat,"phase":"in","seen":false,"until":0})
		dirty=true
	for v in b.guests.duplicate():
		if not actors.has(v.id):
			var actor=Visitor.new()
			crew.add_child(actor)
			actor.setup(v.kind)
			actors[v.id]=actor
		var a=actors[v.id]
		a.position=Vector3(v.x,0,v.z)
		if v.phase=="inside":
			a.play("Wait")
			if now>=v.until:
				B.complete(book,v)
				dirty=true
			continue
		var departing=v.phase=="out"
		var pos=Vector3(5.45,0,8.0-.65*v.seat)
		if departing:pos=Vector3(5.45,0,6.45 if v.z>6.46 else -1.2)
		elif v.z>6.05:pos=Vector3(4.65,0,8.0-.65*v.seat)
		var dir=pos-a.position
		a.rotation.y=atan2(dir.x,dir.z)
		a.play("Walk")
		a.position=a.position.move_toward(pos,dt*1.1)
		v.x=a.position.x
		v.z=a.position.z
		if not departing and not v.seen and v.z>3.1:
			v.seen=true
			var warning=B.observe(b,now)
			if warning:say(warning)
			dirty=true
		if a.position==pos:
			if departing:
				if v.z>0:continue
				b.guests.erase(v)
				actors.erase(v.id)
				a.queue_free()
			else:
				v.phase="inside"
				v.until=now+1200
			dirty=true
	for id in actors.keys():
		if not b.guests.any(func(v):return v.id==id):
			actors[id].queue_free()
			actors.erase(id)
	if dirty:store.save(book)
