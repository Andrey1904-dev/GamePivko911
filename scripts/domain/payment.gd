extends RefCounted
const Till=preload("res://scripts/domain/till.gd")
var drawer
var behavior
var accepted=false
var initial_offer
var notes={}
var price=0
var tender=0
var card=false
var amount=""
var coins={}
var change=0
var status=""
var mode=""
var time=0.
const DENOMS=Till.VALUES
func _init(o,money,saved={},forced=0):
	price=o.price
	drawer=o.book.drawer
	card=money==0
	if saved:
		tender=saved.received
		behavior=saved.get("behavior","restored")
		card=saved.method=="card"
		coins=saved.selected.duplicate()
		change=saved.change
		accepted=saved.get("accepted",false)
		notes=saved.notes.duplicate()
		initial_offer=saved.get("initial_offer",tender)
	else:
		var offer=Till.offer(price,money,o.kind)
		tender=forced if forced and not card else offer[0]
		behavior=offer[1]
		initial_offer=tender
		if not card:notes=Till.pack(tender)
	mode="terminal" if card else ("drawer" if accepted else "offer")

func topup():
	if mode!="drawer" or tender>=price:return false
	Till.add(notes,Till.pack(price-tender))
	tender=price
	status="Доплата принята"
	return true

func free_count(value):
	return drawer.get(value,0)+notes.get(value,0)-coins.get(value,0)

func choose(value,delta):
	if mode!="drawer" or not value in DENOMS:return
	if coins.get(value,0)+delta<0:return
	if delta>0 and free_count(value)<=0:
		status="Номинал закончился"
		return
	coins[value]=coins.get(value,0)+delta
	change+=value*delta*100
	status=""

func reset_change():
	if mode!="drawer":return
	coins.clear()
	change=0
	status=""

func return_for_card():
	if mode not in ["offer","drawer"]:return false
	coins.clear()
	notes.clear()
	change=0
	accepted=false
	tender=price
	amount=""
	status=""
	card=true
	mode="terminal"
	time=0.
	return true

func digit(c):
	if mode!="terminal":return
	status=""
	if c=="C":amount=""
	elif c=="←":amount=amount.left(maxi(0,amount.length()-1))
	elif c.is_valid_int() and amount.length()<6:amount+=c

func confirm(balance):
	if mode=="terminal":
		if amount.is_empty() or amount.to_int()*100!=price:
			status="Сумма не совпадает. Исправьте ввод."
			return false
	elif mode=="drawer":
		if balance+tender<change:
			status="Недостаточно денег в кассе"
			return false
	else:return false
	mode="processing"
	status="Обработка карты…" if card else "Передача сдачи…"
	time=0.
	return true

func record(o):
	return {"cost":o.cost,"parts":o.parts.duplicate(true),"quote":o.quote.duplicate(true),"id":o.id,"kind":o.kind,"tap":o.tap,"volume":o.volume,"items":o.bottles.duplicate(true),"price":price,"method":"card" if card else "cash","received":tender,"notes":notes.duplicate(),"accepted":accepted,"initial_offer":initial_offer,"behavior":behavior,"change":change,"selected":coins.duplicate(),"net":tender-change,"status":"ready"}

func commit(o,store,controlled=false):
	if mode!="processing" or o.state!=o.READY or o.book.ledger.has(o.id):return false
	var d=o.book.duplicate(true)
	var r=record(o)
	if not preload("res://scripts/domain/economy.gd").sale(d,r):return false
	preload("res://scripts/domain/economy.gd").schedule(d,r,controlled)
	if not store.save(d):
		mode="terminal" if card else "drawer"
		status="Не удалось записать оплату. Повторите."
		return false
	o.book.merge(d,true)
	o.state=o.PAID
	mode="paid"
	status="Успешно   •   %d ₽"%(price/100)
	return true
