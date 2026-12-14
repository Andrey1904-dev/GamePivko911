extends SceneTree
const Eco=preload("res://scripts/domain/economy.gd")
const S=Eco.S
const T=Eco.T
const C=preload("res://scripts/domain/catalog.gd")
const O=preload("res://scripts/domain/order.gd")
const Pay=preload("res://scripts/domain/payment.gd")
var d
var missed
var gaps
var loss
var margin
var first
var sold
var arrivals
var revenue
func request(t):
	var result=S.buy(d,t)
	if result=="Недостаточно денег в банке":
		gaps+=1
		if not first:first=d.day
func handle():
	S.events(d)
	for b in d.lots:
		if b.state=="empty":S.give_back(d,b.id)
		if b.state=="arrived":
			S.accept(d,b.id)
			S.place(d,b.id)
	for i in 3:
		if not d.kegs[i]:S.connect_keg(d,i)
func restock(strategy):
	for t in range(3,7):
		if S.units(d,t)<(40 if t==6 else 15):request(t)
	for t in 3:
		var waiting=0
		for b in d.lots:
			if b.sku==t and b.state=="transit":waiting+=5000
		if S.available(d,t)+waiting<[800,2500,5100][strategy]:request(t)
func customer(k,strategy):
	var p=C.get_profile(k)
	var t=p.tap
	var v=p.volume
	if S.available(d,t)<v and p.flex:
		for i in 3:
			if S.available(d,i)>=v:
				t=i
				break
	if S.available(d,t)<v:return false
	var o=O.new(d,d.next_id,k,t,v)
	d.next_id+=1
	if o.price>p.budget:return false
	var counts=[0,0,0]
	for b in o.bottles:counts[b.size/500-1]+=1
	for i in 3:
		if counts[i]>S.units(d,i+3):return false
	if S.units(d,6)<o.bottles.size():return false
	for b in o.bottles:
		o.act("take",t)
		o.act("place",t)
		var left=b.size
		while left:
			handle()
			var used=mini(left,d.kegs[t])
			assert(used>0)
			o.cost+=S.draw(d,t,used,used,o.parts)
			left-=used
		var extra=mini(d.kegs[t],[5,25,90][strategy]) if o.ready==o.bottles.size()-1 else 0
		S.draw(d,t,extra,0,o.parts)
		o.ml=b.size
		b.ml=b.size
		o.act("cap",t)
		o.put_down()
	var pay=Pay.new(o,0 if not p.money else -1,{},o.price)
	var r=pay.record(o)
	assert(Eco.sale(d,r))
	r.status="given"
	d.pending={}
	d.completed_order_ids.append(o.id)
	return true
func simulate(strategy):
	seed(50005)
	d=preload("res://scripts/save/store.gd").new().initial()
	d.prices=[ [180,200,260],[198,220,286],[144,160,208] ][strategy] + [12,15,20,0]
	missed=0
	gaps=0
	loss=0
	margin=0
	first=0
	sold=0
	arrivals=0
	revenue=0
	for day in 90:
		Eco.start(d)
		handle()
		restock(strategy)
		while d.clock<Eco.END:
			d.clock+=roundi(24*maxf(31.,Eco.interval(d)*randf_range(.65,1.35)))
			if d.clock>=Eco.END:break
			handle()
			arrivals+=1
			if customer(randi_range(0,49),strategy):sold+=1
			else:missed+=1
			handle()
			restock(strategy)
		var deposit=T.pack(maxi(0,d.cash_kopecks-500000),d.drawer)
		T.add(d.drawer,deposit,-1)
		d.bank+=T.total(deposit)
		d.cash_kopecks-=T.total(deposit)
		Eco.settle(d)
		Eco.finish(d)
		var s=d.ledger["day%d"%d.day]
		margin+=Eco.profit(s)
		loss+=s.waste+s.spoil
		revenue+=s.revenue
		if d.arrears and not first:first=day+1
		assert(T.total(d.drawer)==d.cash_kopecks and d.bank>=0 and S.slots(d)<=5)
		if day in [29,59,89]:
			print("strategy=%d day=%d visits=%d sales=%d missed=%d revenue=%.2f losses=%.2f profit=%.2f bank=%.2f money=%.2f arrears=%.2f failed_buys=%d gap_day=%d"%[strategy,day+1,arrivals,sold,missed,revenue/100.,loss/100.,margin/100.,d.bank/100.,(d.cash_kopecks+d.bank+d.reserve_funds)/100.,d.arrears/100.,gaps,first])
func _initialize():
	for i in 3:simulate(i)
	print("SIM OK")
	quit()
