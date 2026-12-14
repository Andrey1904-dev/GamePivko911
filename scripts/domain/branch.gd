extends RefCounted
const S=preload("res://scripts/domain/stock.gd")
const ABSENCE=.05
const WAGE=200000
const SHELVES=[600000,1200000]
const ROOMS=[0,800000,1400000]
const LIMIT=[0,3,6,10]
const SHARE=200000*15/100
const THRESHOLD=[4,7,10]
const TERMS=[1200000,800000]
const DAYS=6
const MARKUP=15
static func init(d):
	d.schema_version=5
	d.branch={"s":0,"k":0,"staff":"none","reserve":0,"task":"","miss":[0,0,0],"active":false,"ended":false,"rejected":false,"guests":[],"visits":0,"next":0,"serial":0,"score":0,"last":-9999,"complaint":false,"inspection":{},"loan":0,"days":0,"holder":false}
	return d

static func hire(d):
	var b=d.branch
	if not d.closed:return "Только до открытия"
	if b.reserve:
		d.bank+=b.reserve
		b.reserve=0
		b.staff="none"
		return "Резерв снят"
	if d.bank<WAGE:return "Не хватает денег"
	d.bank-=WAGE
	b.reserve=WAGE
	b.attendance=randf()>=ABSENCE
	b.staff="planned"
	return "Выход запланирован"

static func attend(d,present=true):
	var b=d.branch
	if b.staff!="planned":return
	if present:
		b.staff="working"
		b.task="На складе"
	else:
		d.bank+=b.reserve
		b.reserve=0
		b.staff="absent"

static func end(d):
	var b=d.branch
	if b.staff=="working":
		d.shift.expenses+=b.reserve
		d.ledger["staff:%d"%d.day]=b.reserve
		b.reserve=0
	for item in d.lots:
		if item.state=="porter":item.state="signed"
	b.staff="none"
	b.task=""
	b.ended=false
	b.visits=0
	b.score=0
	b.reported=false
	b.last=-9999
	b.active=false
	b.next=0
	b.guests=[]
	if b.loan:
		var part=ceili(float(b.loan)/b.days)
		b.loan-=part
		b.days-=1
		d.arrears+=part
		d.ledger["installment:%d"%d.day]=part
		var paid=mini(d.bank,d.arrears)
		d.bank-=paid
		d.arrears-=paid

static func upgrade(d,key):
	var b=d.branch
	var costs=SHELVES if key=="s" else ROOMS
	if b[key]>=costs.size() or (key=="k" and not b.k):return "Недоступно"
	if key=="s" and b.get("rack",0):return "Стеллаж оплачен. Установите на складе"
	var price=costs[b[key]]
	if d.bank<price:return "Не хватает денег"
	d.bank-=price
	if key=="s":
		b.rack=b.s+1
		d.ledger["s"+str(b.rack)]=price
		return "Оплачено. У стены склада нажмите E"
	b[key]+=1
	d.ledger[key+str(b[key])]=price
	return "Установлено"

static func install(d):
	var b=d.branch
	if not b.get("rack",0) or b.rack!=b.s+1 or b.s>=2:return false
	if not d.ledger.has("s"+str(b.rack)):return false
	b.s=b.rack
	b.rack=0
	return true

static func stop(b):
	b.active=false
	for v in b.guests:v.phase="out"
static func total(lack):return (lack*(100+MARKUP)+99)/100

static func observe(b,now):
	b.score+=2 if now-b.last<=900 else 1
	b.last=now
	if b.score>=THRESHOLD[2] and not b.complaint and not b.get("reported",false):
		b.complaint=true
		b.reported=true
		return "Сосед подал жалобу на поток гостей"
	if b.score>=THRESHOLD[1] and b.score<THRESHOLD[1]+2:return "Сосед • Опять толпа! Буду жаловаться."
	if b.score>=THRESHOLD[0] and b.score<THRESHOLD[0]+2:return "А куда все идут мимо кассы?"
	return ""

static func complete(d,v):
	var b=d.branch
	if v.phase!="inside" or not b.active or b.inspection or d.ledger.has(v.id) or b.visits>=LIMIT[b.k]:return
	d.ledger[v.id]={"share":SHARE,"time":S.now(d)}
	d.bank+=SHARE
	d.shift.share=d.shift.get("share",0)+SHARE
	b.visits+=1
	v.phase="out"

static func inspect(d,sale,roll=-1):
	var b=d.branch
	if b.inspection:return
	if sale and d.ledger[sale].has("inspection") and not b.complaint:return
	if sale and d.ledger[sale].has("inspection"):sale=0
	var occupied=b.active and b.guests.any(func(v):return v.phase=="inside")
	var found=occupied and (b.complaint or (sale and (randi_range(0,1) if roll<0 else roll)==1))
	b.serial+=1
	var id="inspection:%d"%b.serial
	var record={"id":id,"sale":sale,"flow":b.complaint,"occupied":occupied,"found":found,"time":S.now(d)}
	b.complaint=false
	d.ledger[id]=record
	if sale:d.ledger[sale].inspection=id
	if found:b.inspection=record.duplicate()

static func resolve(d,keep):
	var b=d.branch
	if not b.inspection:return false
	var record=d.ledger[b.inspection.id]
	if record.has("outcome"):return false
	var price=TERMS[0 if keep else 1]
	var lack=maxi(0,price-d.bank)
	if keep and lack:
		if b.loan:return false
		b.loan=total(lack)
		b.days=DAYS
		d.bank+=lack
		record.borrowed=lack
		record.repay=b.loan
		d.shift.expenses+=b.loan-lack
	if keep:
		d.shift.story=d.shift.get("story",0)+price
		d.shift.expenses+=price
	else:
		stop(b)
		b.k=0
		b.rejected=true
		d.shift.fine+=price
		d.arrears+=lack
	d.bank=maxi(0,d.bank-price)
	record.outcome="kept" if keep else "closed"
	record.amount=price
	b.inspection={}
	return true
