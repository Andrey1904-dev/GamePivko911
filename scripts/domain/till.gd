extends RefCounted
const VALUES=[1000,500,100,50,10,1]
const ODDS=[75,18,5,2]
const BY_NPC={}
static func total(notes):
	var n=0
	for v in notes:n+=v*notes[v]*100
	return n
static func pack(amount,stock=null):
	var out={}
	for v in VALUES:
		var count=amount/(v*100)
		if stock!=null:count=mini(count,stock.get(v,0))
		if count:
			out[v]=count
			amount-=v*count*100
	return out if amount==0 else {}
# Split each retired unit independently, so reserved units still exist after loading.
static func exchange(notes):
	var result={}
	for v in notes:
		if typeof(v)!=TYPE_INT or v not in VALUES+[5000,2000,200,5,2] or typeof(notes[v])!=TYPE_INT or notes[v]<0:return null
		var units=pack(v*100)
		for unit in units:result[unit]=result.get(unit,0)+units[unit]*notes[v]
	return result

static func seed_money(amount):
	var notes={}
	for v in [1,10,50,100,500,1000]:
		var n=mini(amount/(v*100),{1:100,10:40,50:10,100:10,500:4,1000:1}[v])
		notes[v]=n
		amount-=n*v*100
	add(notes,pack(amount))
	return notes
static func add(dest,notes,signum=1):
	for v in notes:dest[v]=dest.get(v,0)+signum*notes[v]
static func offer(price,money,kind):
	if money==0:return [price,"card"]
	var odds=BY_NPC.get(kind,ODDS)
	var roll=randi_range(0,99)
	if roll<odds[0]:
		for v in [money if money in VALUES else 0,100,500,1000]:
			if v*100>=price:return [v*100,"normal"]
	if roll<odds[0]+odds[1]:return [price,"exact"]
	return [price-mini(5000,price/200*100),"mistake" if roll<100-odds[3] else "intent"]
static func post(d,r):
	if d.ledger.has(r.id):return false
	var card=r.method=="card"
	if card:
		if r.net!=r.price:return false
		d.bank+=r.net
		d.card_sales+=r.net
	else:
		var drawer=d.drawer.duplicate()
		add(drawer,r.notes)
		add(drawer,r.selected,-1)
		for count in drawer.values():
			if count<0:return false
		if total(r.notes)-total(r.selected)!=r.net:return false
		if total(drawer)!=d.cash_kopecks+r.net:return false
		d.drawer=drawer
		d.cash_kopecks+=r.net
		d.cash_sales+=r.net
	r.shortfall=maxi(0,r.price-r.net)
	r.due=maxi(0,r.net-r.price)
	r.original_due=r.due
	r.revenue=r.price
	r.status="paid"
	d.liability+=r.due
	d.shift.income+=r.net
	d.shift.volume+=r.volume
	d.shift.revenue+=r.revenue
	d.shift.shortfall+=r.shortfall
	d.sold+=r.volume
	d.ledger[r.id]=r
	d.pending=r
	return true

static func refund(d,id):
	if not d.ledger.has(id):return false
	var r=d.ledger[id]
	if not r.get("due",0):return false
	var notes=pack(r.due,d.drawer)
	if not notes:return false
	add(d.drawer,notes,-1)
	d.cash_kopecks-=r.due
	d.liability-=r.due
	r.refunded=r.due
	r.due=0
	return true
