extends RefCounted
const Branch=preload("res://scripts/domain/branch.gd")
const S=preload("res://scripts/domain/stock.gd")
const T=preload("res://scripts/domain/till.gd")
const MONTHLY=[9000,1500,1000,2000,3000,1500,2000,2000,6000]
const RENT=0
const TAX_BP=600
const CARD_BP=180
const START=36000
const END=79200
const RATE=24
const BASE_INTERVAL=60.
const SEASONS=[.7,1.,1.45,1.]
static func new_shift(d):
	return {"cost":0,"income":0,"volume":0,"loss_start":d.losses_ml,"cash":d.cash_sales,"card":d.card_sales,"revenue":0,"shortfall":0,"waste":0,"spoil":0,"expenses":0,"tax":0,"fee":0,"fine":0}
static func upgrade(d,fresh=false):
	d.schema_version=3
	d.bank=0
	d.reserve_funds=0
	d.clock=START
	d.started=not d.closed
	d.paused=d.closing
	d.closing=false
	d.serial=0
	d.liability=0
	d.lots=[]
	d.prices=S.PRICE.duplicate()
	d.reputation=1.
	d.refusals=0
	d.work={}
	d.arrears=0
	d.charged=-1
	if fresh:
		d.cash_kopecks=500000
		d.reserve_funds=500000
		d.bank=4000000
	d.drawer=T.seed_money(d.cash_kopecks)
	d.bank+=d.cash_kopecks-T.total(d.drawer)
	d.cash_kopecks=T.total(d.drawer)
	for t in 3:
		if d.kegs[t]:S.lot(d,t,"connected",t,d.kegs[t])
	for i in d.spares.size():S.lot(d,d.spares[i],"stock",3+i,5000)
	for t in range(3,7):S.lot(d,t,"stock",-1,300 if t==6 else 100)
	var opening=0
	for b in d.lots:opening+=S.charge(b,b.qty)
	if fresh:d.bank-=opening
	d.ledger["opening"]={"time":S.now(d),"inventory":opening,"paid":opening if fresh else 0}
	var s=new_shift(d)
	if d.started:
		s.merge(d.shift,true)
		s.revenue=s.income
	d.shift=s
	return Branch.init(d)
static func expense(d,n):
	var paid=mini(d.bank,n)
	d.bank-=paid
	d.arrears+=n-paid
static func settle(d):
	var paid=mini(d.bank,d.arrears)
	d.bank-=paid
	d.arrears-=paid
static func sale(d,r):
	if not T.post(d,r):return false
	r.time=S.now(d)
	r.fee=(r.net*CARD_BP+5000)/10000 if r.method=="card" else 0
	r.tax=(r.revenue*TAX_BP+5000)/10000
	d.shift.cost+=r.cost
	d.shift.tax+=r.tax
	d.shift.fee+=r.fee
	expense(d,r.tax+r.fee)
	return true
static func profit(s):
	return s.get("share",0)+s.revenue-s.shortfall-s.cost-s.waste-s.spoil-s.expenses-s.tax-s.fee-s.fine
static func interval(d):
	var mult=1.28 if (maxi(1,d.day)-1)%7 in [4,5] else 1.
	if d.clock>=61200 and d.clock<75600:mult*=1.45
	mult*=SEASONS[((maxi(1,d.day)-1)/90)%4]*d.reputation
	var ratio=0.
	for i in 3:ratio+=d.prices[i]/float(S.PRICE[i])/3.
	mult*=1.3 if ratio<=.8 else (1. if ratio<1.1 else (.9 if ratio<1.2 else (.7 if ratio<1.5 else .3)))
	return BASE_INTERVAL/maxf(.05,mult)
static func start(d):
	if d.started or not d.closed:return false
	d.started=true
	d.day+=1
	d.closed=false
	d.paused=false
	Branch.attend(d,d.branch.get("attendance",true))
	return true
static func daily(d):
	var n=(MONTHLY.reduce(func(a,b):return a+b)+RENT)*100
	return d.day*n/30-(d.day-1)*n/30
static func finish(d):
	if not d.started or d.pending or d.charged==d.day:return false
	Branch.end(d)
	var fee=daily(d)
	d.shift.expenses+=fee
	expense(d,fee)
	d.charged=d.day
	d.started=false
	d.closed=true
	d.paused=false
	d.clock=START
	d.ledger["day%d"%d.day]=d.shift.duplicate()
	d.shift=new_shift(d)
	return true

# Fictional shop events. Draw once, persist outcome and timestamp on the sale.
static func schedule(d,r,controlled=false):
	if not r.due:return
	var chance=minf(.25,.018+.035*d.refusals+.006*(r.kind%5)+r.due/1000000.)
	r.issue="waiting"
	r.notice_at=S.now(d)+(3600 if controlled else randi_range(2,38)*3600)
	r.escalate=controlled or randf()<chance
	r.delay=3600 if controlled else randi_range(2,24)*3600
	r.fine_amount=(randi_range(1000,3000) if d.refusals==0 else (randi_range(3000,10000) if d.refusals<3 else randi_range(10000,30000)))*100

static func issue(d):
	for id in d.ledger:
		if typeof(id)!=TYPE_INT:continue
		var r=d.ledger[id]
		if not r.get("due",0) or r.status!="given":continue
		if r.issue=="waiting" and S.now(d)>=r.notice_at:return id
		if r.issue=="police" and S.now(d)>=r.visit_at:return id
	return 0
static func respond(d,id,answer):
	if not d.ledger.has(id):return false
	var r=d.ledger[id]
	if not r.get("due",0):return false
	if answer=="refund":
		if not T.refund(d,id):return false
		r.issue="resolved"
		r.refund_at=S.now(d)
		return true
	if answer=="refuse" and r.issue=="waiting" and S.now(d)>=r.notice_at:
		d.refusals+=1
		r.issue="police" if r.escalate else "declined"
		r.visit_at=S.now(d)+r.delay
		return true
	if answer=="fine" and r.issue=="police" and S.now(d)>=r.visit_at and not r.has("fine_at"):
		r.fine_at=S.now(d)
		r.issue="fined"
		d.shift.fine+=r.fine_amount
		expense(d,r.fine_amount)
		d.reputation=maxf(.55,d.reputation-.06)
		return true
	return false
