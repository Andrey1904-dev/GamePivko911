extends SceneTree
var game
var failed=false
const SAVE="user://test-009.dat"
func _initialize():
	call_deferred("run")
func check(ok,msg):
	if not ok:
		printerr("FAIL ",msg," stage=",game.stage)
		failed=true
func fresh(reset=true):
	if game:game.free()
	game=load("res://scenes/shop/shop.tscn").instantiate()
	game.testing=true
	game.store.path=SAVE
	if reset:
		for ext in ["",".bak"]:
			if FileAccess.file_exists(SAVE+ext):DirAccess.remove_absolute(SAVE+ext)
	root.add_child(game)
var elapsed=0
func tick(n):
	elapsed+=n
	for i in n:game.advance(1./60)
	game.display()
func key(code):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	game._input(e)
func walk_to(x,z=4.02):
	var target=Vector3(x,0,z)
	for i in 600:
		if game.body.position.is_equal_approx(target):return
		game.walk((target-game.body.position).limit_length(.0275))
		game.advance(1./60)
	check(false,"blocked "+str(game.body.position)+" to "+str(target))
func install_rack():
	key(KEY_ESCAPE)
	walk_to(1.6)
	walk_to(1.6,game.dock.mount().z)
	game.cam.look_at(game.dock.mount())
	key(KEY_E)
	tick(2)
	walk_to(1.6)
	key(KEY_T)
	game.hud.dispatch("@page.shelf")
func aim(pos):
	if pos==game.office.slip:
		if game.body.position.z<5.4:walk_to(1.6);walk_to(1.6,8.52)
	elif pos.z<3.8:
		if game.body.position.z>5.4:walk_to(1.6)
		if pos.x>3. and pos.z>3.:walk_to(3.1)
		elif game.stage==2:walk_to(pos.x)
		elif game.stage==1:walk_to(1.85)
	game.cam.look_at(pos)
func click(on=true,id=null,button=1):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=on
	if id!=null:e.position=game.cam.unproject_position(game.register.keys[id][0].global_position)
	game._input(e)
func call_guest(k):
	key(KEY_G)
	for i in posmod(k-game.choice,50):key(KEY_RIGHT)
	key(KEY_ENTER)
	tick(440)
	check(game.current!=null and game.current.kind==k,"arrival "+str(k))
func place():
	aim(game.bench.START+Vector3.UP*.14)
	key(KEY_E)
	tick(60)
	aim(game.bench.outlet(game.o.tap)+Vector3.UP*.23)
	key(KEY_E)
	tick(60)
	check(game.stage==3,"position")
func pour(t):
	click()
	tick(t)
	click(false)
func complete():
	while game.stage==1 and not failed:
		place()
		pour(game.o.goal*3/10)
		check(game.o.ml==game.o.goal,"full bottle")
		key(KEY_E)
		tick(110)
		check(game.bench.tray.size()==game.o.ready and game.stage in [1,5],"tray")
	check(game.stage==5,"ready")
func begin():
	aim(Vector3(3.1,1.08,3.35))
	key(KEY_E)
	tick(65)
	check(game.register.active,"register open")
func cash():
	click()
	tick(60)
	check(game.pay.mode=="drawer","drawer")
func give():
	tick(54)
	check(game.stage==6 and game.book.pending.status=="paid","paid")
	key(KEY_ENTER)
	key(KEY_SPACE)
	key(KEY_X)
	var pets=game.bench.tray.duplicate()
	var buyer=game.current
	tick(170)
	check(game.stage==0 and not game.book.pending,"collected")
	for p in pets:check(p.get_parent()==buyer,"same object")
func prepare400(value):
	fresh()
	offer400(value)
func offer400(value):
	key(KEY_P)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_ESCAPE)
	game.forced_cash=value*100
	elapsed=0
	call_guest(10)
	check(game.o.price==40000,"quote")
	key(KEY_P)
	key(KEY_RIGHT)
	key(KEY_ESCAPE)
	complete()
	check(game.o.price==40000,"locked")
	begin()
	cash()

func change(vals):
	for val in vals:click(true,val)
func payments():
	for x in [[500,[100],400],[350,[],350],[500,[100,50],350],[1000,[100,100,100,100],600]]:
		prepare400(x[0])
		change(x[1])
		key(KEY_SPACE)
		give()
		var r=game.book.ledger[1]
		check(game.book.cash_kopecks==500000+x[2]*100 and r.net==x[2]*100 and r.shortfall==maxi(0,40000-r.net) and r.due==maxi(0,r.net-40000),"example")
		print("receipt ",r.net," short ",r.shortfall," due ",r.due," cycle ",elapsed/60.)
	prepare400(350)
	key(KEY_D)
	key(KEY_D)
	key(KEY_SPACE)
	give()
	check(game.book.cash_kopecks==540000,"topup")
	prepare400(500)
	check(not game.register.keys.has(5000),"retired denomination")
	check(game.pay.change==0,"absent note")
	click(true,100)
	key(KEY_ESCAPE)
	tick(60)
	begin()
	check(game.pay.change==10000,"reserved")
	fresh(false)
	begin()
	check(game.pay.change==10000 and game.pay.mode=="drawer" and game.pay.tender==50000,"restore selection")
	click(true,100,2)
	key(KEY_X)
	check(game.book.cash_kopecks==500000 and game.book.kegs[0]==3000 and game.book.losses_ml==2000,"cancel")
	fresh()
	elapsed=0
	call_guest(2)
	complete()
	begin()
	key(KEY_8)
	key(KEY_ENTER)
	check(game.pay.mode=="terminal","wrong card")
	key(KEY_C)
	key(KEY_1)
	key(KEY_0)
	key(KEY_2)
	key(KEY_ENTER)
	give()
	check(game.book.cash_kopecks==500000 and game.book.card_sales==10200,"card")
	print("half cycle ",elapsed/60.)
	print("PAYMENTS ",not failed)
func order_pack(keycode):
	key(KEY_T)
	key(keycode)
	key(KEY_ENTER)
	key(KEY_ESCAPE)
func receive():
	var rate=game.speed
	game.speed=24
	tick(2)
	aim(game.office.slip)
	key(KEY_E)
	tick(1)
	if game.Stock.cargo(game.book,"signed"):
		lift()
		put_away()
		walk_to(1.6,8.52)
	else:
		key(KEY_I)
		key(KEY_M)
		key(KEY_ESCAPE)
	game.speed=rate
func lift():
	game.cam.look_at(game.dock.load_point())
	key(KEY_E)
	tick(2)
	check(not game.dock.held().is_empty(),"lift")
func put_away():
	var h=game.dock.held()
	if not h:return
	var target=game.dock.shelf(h)
	walk_to(1.43,target.z)
	game.cam.look_at(target)
	key(KEY_E)
	tick(2)
	check(not game.dock.held(),"placed")
func logistics():
	fresh()
	tick(90)
	check(game.book.clock==36000,"frozen")
	order_pack(KEY_2)
	order_pack(KEY_3)
	order_pack(KEY_1)
	var before=game.book.bank
	order_pack(KEY_1)
	check(game.book.bank==before and game.Stock.slots(game.book)==5,"no place")
	fresh(false)
	key(KEY_O)
	key(KEY_O)
	game.speed=3600
	tick(62)
	check(game.book.clock>=39600 and not game.open,"temporary closure")
	receive()
	key(KEY_8)
	receive()
	key(KEY_9)
	receive()
	key(KEY_I)
	key(KEY_M)
	key(KEY_ESCAPE)
	check(game.book.kegs==[5000,5000,5000] and game.book.spares==[0,0],"receipt once")
	game.speed=24
	call_guest(0)
	place()
	pour(1520)
	check(game.book.kegs[0]==0 and game.book.losses_ml==4000,"empty")
	key(KEY_X)
	key(KEY_I)
	key(KEY_R)
	key(KEY_R)
	key(KEY_ESCAPE)
	key(KEY_7)
	check(game.book.kegs[0]==5000 and game.book.spares==[0],"exchange")
	key(KEY_O)
	game.speed=43200
	tick(61)
	key(KEY_O)
	check(not game.open and game.book.clock==79200,"deadline")
	key(KEY_N)
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(game.book.closed and game.book.clock==36000 and game.book.day==1,"day once")
	for i in 4:
		key(KEY_O)
		key(KEY_N)
		key(KEY_ENTER)
	check(game.book.losses_ml==20000,"expiry")
	var cash=game.book.bank
	key(KEY_I)
	for i in 6:key(KEY_R)
	key(KEY_ESCAPE)
	check(game.book.bank==cash+20000,"two deposits")
	fresh(false)
	tick(120)
	check(game.book.losses_ml==20000 and game.book.bank==cash+20000,"restart expiry")
	print("SUPPLY ",not failed)
func debt_case():
	fresh()
	game.controlled_case=true
	order_pack(KEY_2)
	offer400(1000)
	change([100,100,100,100])
	key(KEY_SPACE)
	give()
	check(game.book.liability==20000 and game.book.cash_kopecks==560000,"complaint debt")
	key(KEY_O)
	game.speed=3600
	tick(65)
	receive()
	key(KEY_8)
	check(game.book.kegs[1]==5000 and game.case_id==1,"arrived and delayed")
	key(KEY_O)
	check(game.open and game.book.day==1,"reopen")
	key(KEY_N)
	key(KEY_ENTER)
	check(game.book.closed and game.book.day==1 and game.book.liability==20000,"next")
	fresh(false)
	tick(4)
func cases():
	debt_case()
	key(KEY_H)
	key(KEY_H)
	fresh(false)
	check(not game.book.liability and game.book.cash_kopecks==540000 and game.book.ledger[1].refunded==20000 and game.book.ledger.day1.revenue==40000,"refund once")
	debt_case()
	key(KEY_L)
	key(KEY_O)
	key(KEY_O)
	game.speed=3600
	tick(66)
	game.speed=24
	key(KEY_O)
	tick(440)
	check(game.talking and game.officer!=null,"police arrival")
	var before=game.book.bank
	var fine=game.book.ledger[1].fine_amount
	key(KEY_Y)
	key(KEY_Y)
	fresh(false)
	check(game.book.bank==before-fine and game.book.shift.fine==fine and not game.book.ledger[1].issue=="police","one fine")
	print("CASES ",not failed)
func empty():
	fresh()
	var fixture=game.store.initial()
	fixture.drawer={}
	fixture.cash_kopecks=0
	fixture.bank=0
	check(game.store.save(fixture),"test fixture")
	fresh(false)
	order_pack(KEY_2)
	check(game.book.lots.size()==6 and not game.book.bank,"insufficient funds")
	offer400(500)
	click(true,100)
	check(game.pay.change==0 and game.pay.free_count(100)==0,"empty drawer")
	key(KEY_X)
	check(not game.book.cash_kopecks and game.book.drawer.is_empty(),"return tender")
	print("EMPTY ",not failed)

func boundary():
	fresh()
	call_guest(0)
	game.speed=43200
	tick(65)
	check(game.book.clock==79200 and not game.open and game.current!=null,"deadline active")
	game.speed=24
	complete()
	begin()
	cash()
	key(KEY_D)
	key(KEY_SPACE)
	give()
	key(KEY_N)
	key(KEY_ENTER)
	check(game.book.closed and game.book.sold==1000 and game.book.ledger[1].price==19500,"Natasha and PET")
	print("BOUNDARY ",not failed)

func run():
	var mode=OS.get_cmdline_user_args()[0]
	match mode:
		"payments":payments()
		"supply":logistics()
		"empty":empty()
		"boundary":boundary()
		"cases":cases()
		"checkpoint":
			prepare400(500)
			change([100])
			key(KEY_SPACE)
			tick(54)
			check(game.stage==6 and game.book.pending.status=="paid" and game.bench.tray.size()==2,"paid before handover")
			print("CHECKPOINT ",not failed)
		"restart":
			fresh(false)
			check(game.stage==6 and game.book.cash_kopecks==540000 and game.bench.tray.size()==2 and game.book.kegs[0]==3000,"paid restored")
			key(KEY_SPACE)
			key(KEY_ENTER)
			tick(180)
			check(game.book.completed_order_ids==[1] and game.book.cash_kopecks==540000 and game.book.ledger[1].status=="given","single handover")
			print("RESTART ",not failed)
	game.free()
	quit(int(failed))
