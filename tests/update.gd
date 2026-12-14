extends "res://tests/run_tests.gd"
const B=preload("res://scripts/domain/branch.gd")
func choose(cmd):
	game.hud.dispatch("@"+cmd)
	if not cmd.begins_with("page."):game.hud.dispatch("@"+cmd)

func run():
	fresh()
	var d=game.book
	var old=d.duplicate(true)
	if FileAccess.file_exists("user://test-005.dat"):
		old=FileAccess.open("user://test-005.dat",FileAccess.READ).get_var(false)
		print("006 fixture ",old.schema_version)
	old.erase("branch")
	old.schema_version=3
	game.store.write_file(SAVE,old)
	fresh(false)
	check(game.book.bank==old.bank and game.book.lots==old.lots and game.book.ledger==old.ledger and game.book.branch.s==0 and FileAccess.file_exists(SAVE+".v3"),"migration")
	fresh()
	var bank=game.book.bank
	key(KEY_T)
	choose("page.grow")
	choose("page.shelf")
	choose("s")
	install_rack()
	tick(1)
	check(game.room.racks[7].visible and not game.room.racks[8].visible,"rack")
	choose("s")
	install_rack()
	choose("page.staff")
	choose("staff")
	choose("staff")
	check(game.book.bank==bank-1800000,"cancel")
	choose("staff")
	game.book.branch.attendance=true
	var absent=game.book.duplicate(true)
	B.attend(absent,false)
	check(absent.bank==bank-1800000 and not absent.branch.reserve,"absence")
	key(KEY_ESCAPE)
	key(KEY_O)
	key(KEY_O)
	fresh(false)
	key(KEY_N)
	key(KEY_ENTER)
	fresh(false)
	check(game.book.bank==bank-2000000-game.Eco.daily(game.book) and game.book.ledger["staff:1"]==200000 and game.book.branch.s==2,"salary once")
	for i in 10:order_pack([KEY_2,KEY_3,KEY_1][i%3])
	check(game.Stock.slots(game.book)==12,"12 places")
	fresh()
	walk_to(5.2)
	walk_to(5.2,1.1)
	aim(game.office.board.global_position)
	check(game.hud.hint().begins_with("E"),"sign")
	key(KEY_E)
	walk_to(5.2)
	walk_to(1.85)
	tick(160)
	aim(game.bench.START+Vector3.UP*.14)
	key(KEY_E)
	tick(50)
	walk_to(2.18)
	aim(game.bench.outlet(0)+Vector3.UP*.23)
	key(KEY_E)
	tick(60)
	click()
	tick(45)
	walk_to(2.18,5)
	var ml=game.o.ml
	click(false)
	aim_far()
	click()
	tick(15)
	check(ml>0 and game.o.ml==ml and not game.o.flowing,"distance")
	walk_to(2.18)
	aim_far()
	pour(300)
	key(KEY_E)
	tick(110)
	begin()
	cash()
	key(KEY_SPACE)
	give()
	check(game.book.sold==1000,"door sale")
	story()
	compare()
	print("UPDATE ",not failed)
	game.free()
	quit(int(failed))
func aim_far():
	game.cam.look_at(game.bench.outlet(0)+Vector3.UP*.23)
func story():
	fresh()
	seed(707)
	key(KEY_T)
	choose("page.room")
	choose("agree")
	choose("k")
	choose("k")
	key(KEY_ESCAPE)
	key(KEY_O)
	key(KEY_T)
	choose("page.room")
	choose("resume")
	key(KEY_ESCAPE)
	tick(575)
	check(game.book.branch.guests[0].phase=="inside","guest arrival")
	key(KEY_X)
	game.until_visit=99999
	var balance=game.book.bank
	game.speed=144
	for i in 18000:
		game.advance(1./60)
		if game.book.branch.inspection:break
	var b=game.book.branch
	print("FLOW ",b.score," visits ",b.visits," inspection ",b.inspection)
	check(b.inspection.get("flow",false) and b.visits>0 and game.book.bank==balance+b.visits*30000,"independent complaint")
	if b.inspection:
		fresh(false)
		key(KEY_T)
		choose("shut")
		fresh(false)
		check(game.book.branch.rejected and not game.book.branch.k and game.book.shift.fine==800000,"closure")
	for roll in 2:
		debt_case()
		key(KEY_L)
		key(KEY_T)
		choose("page.room")
		choose("agree")
		key(KEY_ESCAPE)
		key(KEY_O)
		key(KEY_T)
		choose("page.room")
		choose("resume")
		key(KEY_ESCAPE)
		tick(560)
		key(KEY_X)
		game.forced_roll=roll
		game.book.ledger[1].visit_at=game.Stock.now(game.book)
		game.book.bank=700000
		tick(400)
		check((game.book.branch.inspection.size()>0)==bool(roll) and game.talking,"conditional roll")
		if roll:
			fresh(false)
			check(game.book.branch.inspection.get("sale")==1,"saved roll")
			key(KEY_T)
			game.hud.dispatch("@keep")
			key(KEY_ESCAPE)
			check(game.book.bank==700000 and game.book.branch.loan==0,"decline loan")
			key(KEY_T)
			choose("keep")
			fresh(false)
			check(game.book.branch.loan==575000 and game.book.bank==0 and game.book.branch.k==1 and not game.book.branch.inspection,"loan once")

func compare():
	var hits=0
	for i in 200:
		seed(7000+i)
		var d=game.store.initial()
		d.branch.active=true
		d.branch.guests=[{"phase":"inside"}]
		d.ledger[1]={}
		B.inspect(d,1)
		if d.branch.inspection:hits+=1
		var serial=d.branch.serial
		B.inspect(d,1)
		check(d.branch.serial==serial,"one draw")
	check(hits>75 and hits<125,"seed split")
	print("Detected ",hits," / 200")
	for level in [0,1,3]:
		fresh()
		seed(707)
		var d=game.book
		var start=d.bank
		if level:
			d.branch.k=1
			for i in level-1:B.upgrade(d,"k")
		game.Eco.start(d)
		game.open=true
		d.branch.active=level>0
		game.until_visit=99999
		game.speed=144
		for i in 18000:
			game.advance(1./60)
			if d.branch.inspection:
				B.resolve(d,true)
				game.dismiss()
				game.office.tab=""
		print("K",level," visits ",d.branch.visits," share ",d.shift.get("share",0)/100," story ",d.shift.get("story",0)/100," net ",(d.bank-start)/100)
