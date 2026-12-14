extends RefCounted
const NAMES=["Жигулёк","Янтарное","Портер","ПЭТ 0,5","ПЭТ 1","ПЭТ 1,5","Крышка"]
const PRICE=[180,200,260,12,15,20,0]
const COST=[55000,60000,75000,700,900,1200,200]
const FUTURE={"Чешское":[130,220],"Нефильтрованное":[135,230],"Пшеничное":[145,250],"Вишнёвое":[170,300],"Крафтовое":[200,360],"Премиальное":[240,420],"Безалкогольное":[115,190],"Пакет":[3,7]}
const COLORS=["c37a0d","b9480c","471811"]
const SIZE=5000
const CONNECTED=3
const SPARES=2
const SUPPLIER="Хмель Урала"
const DEPOSIT=10000
const DELIVERY=5000
const DELAY=3600
const LIFE=14*86400
const OPEN_LIFE=4*86400
const PACK_LIFE=180*86400
const QUANTITY=[1,1,1,10,10,10,30]

static func now(d):
	return maxi(0,d.day-int(d.started))*86400+d.clock
static func lot(d,t,state,slot,qty,deposit=0):
	d.serial+=1
	var at=now(d)+(DELAY if state=="transit" else 0)
	var b={"id":d.serial,"batch":d.serial,"sku":t,"state":state,"slot":slot,"qty":qty,"unit":COST[t],"deposit":deposit,"arrival":at,"expires":at+(LIFE if t<3 else PACK_LIFE),"connected":-1}
	if state=="connected":
		b.connected=at
		b.expires=at+OPEN_LIFE
	d.lots.append(b)
	return b
static func slots(d):
	var n=0
	for b in d.lots:
		if b.sku<3 and b.state!="returned":n+=1
	return n
static func capacity(d):return [5,8,12][d.get("branch",{}).get("s",0)]
static func find_slot(d,t):
	if slots(d)>=capacity(d):return -1
	var used=[]
	for b in d.lots:
		if b.sku<3 and b.state!="returned":used.append(b.slot)
	for i in [t]+range(3,capacity(d)):
		if not i in used:return i
	return -1
static func available(d,t):
	return d.kegs[t]+d.spares.count(t)*SIZE
static func candidates(d,t,state):
	var a=[]
	for b in d.lots:
		if b.sku==t and b.state==state and b.qty>0:a.append(b)
	a.sort_custom(func(x,y):return x.expires<y.expires)
	return a
static func units(d,t):
	var n=0
	for b in d.lots:
		if b.sku==t and b.state=="stock":n+=b.qty
	return n
static func connect_keg(d,t):
	for b in d.lots:
		if b.slot==t and b.sku<3 and b.state in ["empty","connected"]:return false
	var a=candidates(d,t,"stock")
	if a.is_empty():return false
	var chosen=a[0]
	for b in d.lots:
		if b.slot==t and b!=chosen and b.state!="returned":b.slot=chosen.slot
	chosen.slot=t
	chosen.state="connected"
	chosen.connected=now(d)
	chosen.expires=mini(chosen.expires,now(d)+OPEN_LIFE)
	d.spares.erase(t)
	d.kegs[t]=chosen.qty
	return true

static func total(d,t):
	return QUANTITY[t]*COST[t]+DELIVERY+(DEPOSIT if t<3 else 0)
static func purchase(d,t,count):
	if count<1 or count>capacity(d) or (count>1 and t>=3):return "Проверьте количество"
	var invoice=d.serial+1
	var order=d.duplicate(true)
	for i in count:
		var error=buy(order,t)
		if error:return error
		order.lots.back().shipment=invoice
		order.ledger["supply%d"%order.serial].shipment=invoice
	d.merge(order,true)
	return ""

static func buy(d,t):
	var slot=-1
	if t<3:
		slot=find_slot(d,t)
		if slot<0:return "Нет подходящего места для кеги"
	else:
		var n=0
		for b in d.lots:
			if (b.sku==6 and t==6) or (b.sku in [3,4,5] and t!=6):n+=b.qty
		if n+QUANTITY[t]>(500 if t==6 else 300):return "Нет места для упаковки"
	var price=total(d,t)
	if d.bank<price:return "Недостаточно денег в банке"
	d.bank-=price
	d.shift.expenses+=DELIVERY
	var b=lot(d,t,"transit",slot,SIZE if t<3 else QUANTITY[t],DEPOSIT if t<3 else 0)
	d.ledger["supply%d"%b.id]={"time":now(d),"amount":price,"id":b.id,"sku":t,"fee":DELIVERY,"deposit":b.deposit}
	return ""
static func accept(d,id):
	for b in d.lots:
		if b.id==id and b.state=="arrived":
			for item in d.lots:
				if item.state=="arrived" and item.get("shipment",item.id)==b.get("shipment",b.id):item.state="signed"
			return true
	return false
static func cargo(d,state):
	for b in d.lots:
		if b.state==state and b.sku<3:return b
	return {}

static func place(d,id,source="signed"):
	if source not in ["signed","carried","porter"]:return false
	for b in d.lots:
		if b.id==id and b.state==source:
			b.state="stock"
			if b.sku<3:d.spares.append(b.sku)
			if b.sku==1 and d.has("memo") and b.id>d.memo.start and not d.memo.lot and d.ledger.has("supply%d"%id):
				d.memo.lot=id
			return true
	return false
static func give_back(d,id):
	for b in d.lots:
		if b.id==id and b.state=="empty":
			b.state="returned"
			d.bank+=b.deposit
			d.ledger["return%d"%id]={"id":id,"time":now(d),"amount":b.deposit}
			return true
	return false
static func charge(b,amount):
	if b.sku>=3:return amount*b.unit
	return b.qty*b.unit/SIZE-(b.qty-amount)*b.unit/SIZE
static func events(d):
	var changed=false
	for b in d.lots:
		if b.state=="transit" and now(d)>=b.arrival:
			b.state="arrived"
			changed=true
		if b.qty and now(d)>=b.expires:
			var loss=charge(b,b.qty)
			d.shift.spoil+=loss
			d.ledger["spoil%d"%b.id]={"time":now(d),"cost":loss,"amount":b.qty,"batch":b.id}
			if b.sku<3:
				d.losses_ml+=b.qty
				if b.state=="connected":d.kegs[b.sku]=0
				if b.state=="stock":d.spares.erase(b.sku)
				b.state="empty"
			else:b.state="expired"
			b.qty=0
			changed=true
	return changed

static func use_pack(d,t,parts):
	var a=candidates(d,t,"stock")
	if a.is_empty():return -1
	var b=a[0]
	b.qty-=1
	parts.append({"id":b.id,"sku":t,"qty":1,"cost":b.unit})
	return b.unit

static func draw(d,t,amount,sellable,parts):
	if not amount:return 0
	var a=candidates(d,t,"connected")
	if a.is_empty():return 0
	var b=a[0]
	var sold=mini(sellable,amount)
	var cost=charge(b,sold)
	var waste=charge(b,amount)-cost
	if sold:
		if parts.is_empty() or parts.back().id!=b.id:parts.append({"id":b.id,"sku":t,"qty":0,"cost":0})
		parts.back().cost+=cost
		parts.back().qty+=sold
	d.shift.waste+=waste
	d.losses_ml+=amount-sold
	b.qty-=amount
	d.kegs[t]=b.qty
	if not b.qty:b.state="empty"
	return cost
