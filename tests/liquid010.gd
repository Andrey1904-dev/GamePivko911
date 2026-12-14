extends "res://tests/run_tests.gd"
func run():
	for k in [2,0,1]:
		fresh()
		call_guest(k)
		place()
		var o=game.o
		var b=game.bench
		var initial=game.book.kegs[0]
		check(not b.beer.visible and not b.head.visible,"empty")
		pour(o.goal*3/20)
		tick(15)
		check(o.ml==o.goal/2 and not b.stream.visible and is_equal_approx(b.beer.scale.y,.094),"half")
		check(game.book.kegs[0]==initial-o.ml,"no visual cost")
		b.pet.rotation.z=.16
		tick(3)
		check(is_equal_approx(b.beer.scale.y,.094) and o.ml==o.goal/2,"small tilt")
		b.pet.rotation.z=0
		pour(o.goal*3/20)
		check(o.ml==o.goal and is_equal_approx(b.beer.scale.y,.188),"full")
		key(KEY_E)
		tick(110)
		check(game.stage==5 and b.cap.visible and b.tray.size()==1,"sealed")
		print("BOTTLE ",o.goal," ml ",not failed)
	game.free()
	quit(int(failed))
