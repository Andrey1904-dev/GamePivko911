extends "res://tests/run_tests.gd"
const T=preload("res://scripts/domain/till.gd")

func sale(price=195,offered=500):
	fresh()
	game.book.prices[0]=price-15
	game.forced_cash=offered*100
	call_guest(0)
	# Expensive 499 ₽ fixture keeps the same one-litre order and PET calculation.
	game.profile.budget=60000
	complete()
	begin()
	cash()
	check(game.pay.price==price*100 and game.pay.tender==offered*100,"quote")
	check(game.register.keys.size()==9 and game.pay.DENOMS==[1000,500,100,50,10,1],"six")

func run():
	for row in [[499,[1],0,0],[195,[100,100,50],55,0],[195,[100,100,100,10],0,5],[195,[],305,0]]:
		sale(row[0])
		change(row[1])
		var amount=game.pay.change
		click(true,"Выдать")
		click(true,"Выдать")
		give()
		fresh(false)
		var d=game.book
		check(d.cash_kopecks==550000-amount and d.liability==row[2]*100 and d.shift.shortfall==row[3]*100 and d.completed_order_ids==[1],"net "+str(row))
		print(row," cash ",d.cash_kopecks)
	sale(195,5000)
	check(game.pay.notes=={1000:5},"large tender")
	change([1000,1000,10,1])
	click(true,10,2)
	check(game.pay.change==200100,"over 1000")
	click(true,"Сброс")
	check(not game.pay.change and game.pay.free_count(1000)==6,"release")
	change([1000,1])
	key(KEY_ESCAPE)
	tick(60)
	begin()
	check(game.pay.change==100100,"reentry")
	key(KEY_K)
	fresh(false)
	begin()
	check(game.pay.card and not game.pay.change and game.book.cash_kopecks==500000,"cash cancelled")
	key(KEY_2)
	key(KEY_ENTER)
	check(game.pay.mode=="terminal","wrong amount")
	key(KEY_C)
	for c in [KEY_1,KEY_9,KEY_5,KEY_ENTER]:key(c)
	give()
	fresh(false)
	check(game.book.cash_kopecks==500000 and game.book.card_sales==19500,"card once")
	sale(499)
	var old=game.book.duplicate(true)
	old.drawer={1000:4,500:2}
	check(game.store.write_file(SAVE,old),"fixture")
	fresh(false)
	begin()
	click(true,1)
	check(game.pay.change==0 and game.pay.free_count(1)==0,"no singles")
	key(KEY_X)
	migrate()
	print("CASH008 ",not failed)
	game.free()
	quit(int(failed))

func migrate():
	sale()
	var old=game.book.duplicate(true)
	old.schema_version=4
	old.drawer={2000:2,200:4,100:1,5:18,2:5}
	old.cash_kopecks+=37
	old.pending.notes={5000:1}
	old.pending.received=500000
	old.pending.selected={200:1,5:1,2:1}
	old.pending.change=20700
	old.pending.net=479300
	game.store.write_file(SAVE,old)
	fresh(false)
	begin()
	var d=game.book
	check(d.cash_kopecks==500000 and T.total(d.drawer)==500000 and d.bank==old.bank+37 and d.reserve_funds==old.reserve_funds and d.branch==old.branch,"legacy value")
	check(game.pay.change==20700 and game.pay.coins=={100:2,1:7} and game.pay.notes=={1000:5},"reserved")
	click(true,"Выдать")
	tick(54)
	check(game.stage==6 and d.cash_kopecks==979300,"legacy post")
	var paid=d.duplicate(true)
	paid.schema_version=4
	paid.pending.notes={5000:1}
	paid.ledger[1]=paid.pending
	game.store.write_file(SAVE,paid)
	fresh(false)
	tick(180)
	check(game.book.cash_kopecks==979300 and game.book.completed_order_ids==[1] and game.book.ledger[1].notes=={5000:1},"legacy paid")
	game.store.write_file(SAVE,old)
	fresh(false)
	begin()
	key(KEY_X)
	fresh(false)
	check(not game.book.pending and game.book.cash_kopecks==500000 and game.book.bank==old.bank+37,"legacy cancel")
