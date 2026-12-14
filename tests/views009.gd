extends "res://tests/run_tests.gd"
var dest=""
func shot(tag):
	for i in 12:
		tick(1)
		await process_frame
	root.get_texture().get_image().save_png(dest+"/"+tag+".png")
	check(not game.hud.violations,tag)
func run():
	dest=OS.get_cmdline_user_args()[0]
	fresh()
	seed(999)
	tick(200)
	order_pack(KEY_2)
	order_pack(KEY_2)
	key(KEY_O)
	key(KEY_O)
	game.speed=3600
	tick(62)
	game.speed=24
	var camera=Camera3D.new()
	game.add_child(camera)
	camera.current=true
	game.hud.hide()
	camera.fov=73
	for r in [["counter",Vector3(1.81,1.63,4.52),Vector3(2.26,1.17,3.33)],["snacks",Vector3(.92,1.32,4.03),Vector3(.86,1.12,3.35)],["day",Vector3(3.21,1.64,-3.94),Vector3(3.2,1.41,0)],["warehouse",Vector3(1.58,1.61,6.51),Vector3(1.16,.94,8.52)],["delivery",Vector3(1.46,1.61,7.85),Vector3(1.95,.96,9.24)],["room",Vector3(5.36,1.61,6.67),Vector3(4.52,1.06,8.9)],["evening",Vector3(3.21,1.64,-3.94),Vector3(3.2,1.41,0)]]:
		if r[0]=="evening":game.book.clock=75600
		camera.position=r[1]
		camera.look_at(r[2])
		await shot(r[0])
	game.hud.show()
	fresh()
	game.forced_cash=50000
	call_guest(0)
	complete()
	begin()
	cash()
	change([100,100,50])
	tick(30)
	await shot("cash")
	await episode()
	game.free()
	print("VIEWS ",not failed)
	quit(int(failed))

func episode():
	fresh()
	tick(185)
	walk_to(2.33,4.52)
	game.cam.look_at(game.dock.NOTE)
	await shot("letter")
	key(KEY_E)
	await shot("note")
	walk_to(1.6)
	key(KEY_T)
	for cmd in ["page.grow","page.shelf","s","s"]:game.hud.dispatch("@"+cmd)
	await shot("purchase")
	install_rack()
	key(KEY_ESCAPE)
	key(KEY_T)
	key(KEY_2)
	key(KEY_RIGHT)
	await shot("basket")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	key(KEY_O)
	key(KEY_O)
	game.speed=3600
	tick(62)
	game.speed=24
	aim(game.office.slip)
	key(KEY_E)
	lift()
	await shot("carry")
	put_away()
	walk_to(1.6,8.52)
	lift()
	put_away()
	walk_to(1.9,7.44)
	game.cam.look_at(Vector3(.35,.68,7.44))
	await shot("installed")
	key(KEY_8)
	walk_to(1.6)
	walk_to(3.6)
	call_guest(3)
	game.cam.look_at(Vector3(3.7,1.49,2.56))
	await shot("lida")
	check(game.book.memo.seen,"Lida reacts")
