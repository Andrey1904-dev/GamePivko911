extends "res://tests/run_tests.gd"
var dimensions=""
func frame(tag,n=5):
	for i in n:
		tick(1)
		await process_frame
	var img=root.get_texture().get_image()
	if dimensions=="":dimensions="%dx%d"%[img.get_width(),img.get_height()]
	img.save_png("/tmp/aft9_"+dimensions+"_"+tag+".png")
	check(game.hud.violations.is_empty(),tag+" layout "+str(game.hud.violations))

func pointer_at(p):
	var e=InputEventMouseButton.new()
	e.button_index=1
	e.pressed=true
	e.position=p*game.hud.scale
	game._input(e)

func run():
	fresh()
	seed(6006)
	tick(181)
	await frame("start")
	check(not game.hud.debug and game.hud.drawn.is_empty(),"idle")
	key(KEY_SLASH)
	await frame("help")
	key(KEY_TAB)
	check(game.hud.selected==0,"keyboard focus")
	key(KEY_ESCAPE)
	key(KEY_T)
	await frame("choose")
	pointer_at(game.hud.buttons[11][0].get_center())
	check(game.office.cart==1,"mouse selects second line")
	await frame("cart")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	key(KEY_O)
	key(KEY_O)
	game.speed=3600
	tick(61)
	game.speed=24
	aim(game.office.slip)
	await frame("invoice")
	check(game.hud.hint().contains("накладную"),"invoice prompt")
	receive()
	key(KEY_8)
	key(KEY_I)
	await frame("inventory")
	key(KEY_ESCAPE)
	game.controlled_case=true
	game.forced_cash=100000
	key(KEY_P)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	await frame("prices")
	key(KEY_ESCAPE)
	call_guest(10)
	aim(Vector3(3.7,1.32,2.56))
	await frame("order")
	var original=game.profile.name
	game.profile.name="Александра Константиновна Воскресенская"
	await frame("long")
	game.profile.name=original
	check(game.hud.hint()=="","no distant prompt")
	aim(game.bench.START+Vector3.UP*.14)
	await frame("take")
	check(game.hud.hint().contains("Взять"),"context")
	aim(Vector3(3.7,1.52,2.56))
	check(game.hud.hint()=="","prompt cleared")
	place()
	pour(450)
	key(KEY_E)
	tick(110)
	place()
	click()
	tick(60)
	key(KEY_T)
	var ml=game.o.ml
	await frame("modal")
	pointer_at(Vector2(640,360))
	key(KEY_E)
	tick(15)
	check(game.o.ml==ml and not game.o.flowing and game.stage==3,"no input behind panel")
	key(KEY_ESCAPE)
	click()
	await frame("pour",25)
	check(game.hud.drawn.size()==2,"only gauge")
	click(false)
	pour(150-ml*3/10-25)
	key(KEY_E)
	tick(110)
	begin()
	cash()
	change([100,100,100,100])
	await frame("drawer",25)
	key(KEY_ESCAPE)
	tick(55)
	check(not game.register.active and game.pay.change==40000,"exit")
	begin()
	key(KEY_SPACE)
	give()
	key(KEY_O)
	game.speed=3600
	tick(66)
	game.speed=24
	aim(Vector3(3.7,1.3,2.56))
	await frame("complaint")
	key(KEY_L)
	key(KEY_O)
	key(KEY_O)
	game.speed=3600
	tick(66)
	game.speed=24
	key(KEY_O)
	tick(440)
	await frame("visit",16)
	key(KEY_Y)
	key(KEY_J)
	await frame("receipt")
	key(KEY_SPACE)
	await frame("details")
	key(KEY_ESCAPE)
	key(KEY_N)
	await frame("report")
	key(KEY_ENTER)
	check(game.book.closed and game.book.ledger[1].net==60000,"report")
	fresh()
	call_guest(2)
	complete()
	begin()
	key(KEY_9)
	check(game.pay.status=="","no early warning")
	key(KEY_ENTER)
	await frame("error")
	check(game.pay.mode=="terminal" and game.hud.drawn.has("Неверная сумма"),"error only after submit")
	key(KEY_C)
	key(KEY_1)
	key(KEY_0)
	key(KEY_2)
	key(KEY_ENTER)
	give()
	check(game.book.card_sales==10200,"card")
	# Presentation-only boundary fixture, never written to a save.
	var old=game.book
	game.book=old.duplicate(true)
	game.book.bank=98765432109
	game.book.shift.revenue=98765432109
	game.office.tab="receipt"
	await frame("large")
	game.office.tab=""
	game.book=old
	fresh()
	key(KEY_T)
	for page_name in ["staff","grow","money","room","demand"]:
		game.hud.dispatch("@page."+page_name)
		await frame("tablet_"+page_name)
	if dimensions=="1280x720":await atlas()
	print("GRAPH ",dimensions," ",not failed)
	game.free()
	quit(int(failed))

func atlas():
	fresh()
	tick(185)
	walk_to(5.2)
	walk_to(5.2,1.12)
	aim(game.office.board.global_position)
	await frame("sign")
	walk_to(5.2)
	walk_to(1.6)
	key(KEY_T)
	for page_name in ["money","staff","grow","demand","room"]:
		game.hud.dispatch("@page."+page_name)
		await frame(page_name)
		if page_name=="grow":
			game.hud.dispatch("@page.shelf")
			await frame("rack_plan")
			for i in 2:
				game.hud.dispatch("@s")
				game.hud.dispatch("@s")
				install_rack()
	key(KEY_ESCAPE)
	game.hud.hide()
	game.bench.hide()
	var camera=Camera3D.new()
	game.add_child(camera)
	camera.current=true
	camera.fov=75.
	for row in [
		["A",Vector3(.4,1.57,.58),Vector3(2.42,1.2,3.54)],
		["B",Vector3(5.98,1.62,.49),Vector3(3.21,1.1,3.47)],
		["C",Vector3(1.48,1.7,5.25),Vector3(3.7,1.,1.)],
		["D",Vector3(5.85,1.62,5.37),Vector3(4.23,1.2,.12)],
		["E",Vector3(3.22,1.72,-3.95),Vector3(3.2,1.43,0)],
		["F",Vector3(2.19,1.45,1.41),Vector3(2.2,1.13,3.3)],
		["G",Vector3(2.45,1.58,4.2),Vector3(2.45,1.25,3.44)],
		["H",Vector3(3.48,1.54,4.),Vector3(3.45,1.06,3.26)],
		["stock",Vector3(1.6,1.57,5.83),Vector3(1.53,.81,8.46)],
		["back",Vector3(5.45,1.6,5.87),Vector3(4.6,.89,8.92)]]:
		if row[0] in ["stock","back"]:
			walk_to(1.6 if row[0]=="stock" else 5.45,4.5)
			tick(25)
		camera.position=row[1]
		camera.look_at(row[2])
		await frame(row[0])
	game.room.roof.hide()
	camera.position=Vector3(3.2,2.68,4.8)
	camera.look_at(Vector3(3.2,0,4.8),Vector3.BACK)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=10.6
	await frame("plan")
	for i in 3:
		fresh()
		if i:
			order_pack(KEY_1+i)
			key(KEY_O)
			key(KEY_O)
			game.speed=3600
			tick(65)
			game.speed=24
			receive()
			key(KEY_7+i)
		call_guest([0,3,4][i])
		place()
		click()
		await frame("tap"+str(i+1),32)
		check(game.o.ml>0,"flow at tap")
		click(false)
