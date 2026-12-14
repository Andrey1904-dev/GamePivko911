extends "res://tests/run_tests.gd"
var dest=""
func shot(tag,n=5):
	for i in n:
		tick(1)
		await process_frame
	if DisplayServer.get_name()=="headless":return
	var cam=root.get_camera_3d()
	print(tag," ",cam.global_position," ",cam.global_rotation," ",cam.fov," ",game.book.clock," ",game.room.env.tonemap_exposure)
	check(root.get_texture().get_image().save_png(dest+"/"+tag+".png")==OK,"png")
func run():
	dest=OS.get_cmdline_user_args()[0]
	fresh()
	seed(1010)
	tick(195)
	walk_to(5.2)
	walk_to(5.2,1.1)
	aim(game.office.board.global_position)
	game.forced_cash=50000
	key(KEY_E)
	walk_to(5.2)
	walk_to(1.85)
	tick(180)
	check(game.open and game.current.kind==0,"Natasha")
	place()
	walk_to(2.06,4.185)
	game.cam.fov=78
	game.cam.look_at(Vector3(2.285,1.345,3.52))
	await shot("empty",24)
	click()
	tick(145)
	await shot("hero")
	check(game.o.ml==500,"half litre")
	click(false)
	await shot("stopped")
	game.cam.fov=48
	game.cam.look_at(Vector3(2.18,1.166,3.52))
	await shot("close")
	game.cam.fov=78
	game.cam.look_at(Vector3(2.285,1.345,3.52))
	pour(150)
	await shot("full")
	key(KEY_E)
	await shot("cap",34)
	tick(88)
	game.cam.fov=60
	begin()
	cash()
	change([100,100,100,1,1,1,1,1])
	await shot("till",22)
	key(KEY_SPACE)
	tick(54)
	tick(70)
	await shot("give",21)
	tick(94)
	check(game.book.completed_order_ids==[1] and game.book.kegs[0]==4000 and game.book.cash_kopecks==519500,"sale")
	game.cam.look_at(Vector3(3.7,1.48,2.56))
	await shot("wide")
	fresh()
	game.hud.hide()
	var cam=game.cam
	cam.fov=68
	for row in [["counter",Vector3(1.51,1.59,4.73),Vector3(2.42,1.22,3.15)],["glass",Vector3(1.62,1.385,3.99),Vector3(.864,1.118,3.31)],["store",Vector3(1.45,1.55,6.42),Vector3(1.27,.99,8.5)],["wall",Vector3(2.15,1.55,6.45),Vector3(3,1.32,8.9)],["room",Vector3(5.32,1.55,6.66),Vector3(4.4,1.14,8.94)],["day",Vector3(3.25,1.56,-4.13),Vector3(3.2,1.47,0)],["evening",Vector3(3.25,1.56,-4.13),Vector3(3.2,1.47,0)]]:
		if row[0]=="evening":game.book.clock=75600
		cam.global_position=row[1]
		cam.look_at(row[2])
		await shot(row[0],14)
	fresh()
	call_guest(0)
	walk_to(3.7)
	game.cam.fov=43
	game.cam.look_at(Vector3(3.7,1.51,2.56))
	await shot("face",35)
	game.book.clock=75100
	await shot("night")
	game.free()
	print("VIEWS010 ",not failed)
	quit(int(failed))
