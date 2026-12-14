extends RefCounted
const S=preload("res://scripts/domain/stock.gd")
const Eco=preload("res://scripts/domain/economy.gd")
const Till=preload("res://scripts/domain/till.gd")
var tab=""
var cart=-1
var quantity=1
var sku=0
var note=""
var sheet
var sheet_label
var slip=Vector3(1.6,.88,9.2)
var signs=[]
var board
var drums=[]
var markings=[]
func setup(room):
	for i in 12:
		var drum=room.group(room,room.rack_pos(i))
		drum.rotation.y=-PI/2
		room.tube(drum,Vector3(0,.27,0),.161,.49,"bbc0c6")
		for height in [.045,.185,.365,.50]:
			room.tube(drum,Vector3(0,height,0),.17,.023,"7b8587")
		room.tube(drum,Vector3(0,.53,0),.052,.05,"d39945")
		room.box(drum,Vector3(0,.27,-.16),Vector3(.241,.143,.013),"1b3532")
		for s in [-1,1]:room.box(drum,Vector3(s*.078,.446,-.141),Vector3(.072,.037,.021),"262727")
		markings.append(room.sign3(drum,Vector3(0,.27,-.17),"",.03,"fff2cc",true))
		room.Trim.contact(drum,Vector3(0,.019,0),.53,.52,.7)
		drums.append(drum)
	sheet=room.group(room,slip)
	room.box(sheet,Vector3.ZERO,Vector3(.228,.012,.162),"fff5cb")
	sheet_label=room.sign3(sheet,Vector3(0,.01,0),"",.022,"2e3442")
	sheet_label.rotation.x=-PI/2
	sheet.hide()
	room.box(room,Vector3(5.2,1.45,.055),Vector3(.68,.21,.03),"214037")
	room.tube(room.door,Vector3(-.84,1,.09),.023,.31,"999999")
	board=room.sign3(room,Vector3(5.2,1.45,.08),"",.093,"fff2cc")
func first(d,state):
	for b in d.lots:
		if b.state==state:return b.id
	return -1
func refresh(d):
	for drum in drums:drum.hide()
	for b in d.lots:
		if b.slot<0 or b.slot>=S.capacity(d) or b.state not in ["stock","empty","connected"]:continue
		drums[b.slot].show()
		markings[b.slot].text="№%d %s\n%s"%[b.id,S.NAMES[b.sku],"ПУСТАЯ" if not b.qty else str(b.qty)+" мл"]
	var id=first(d,"arrived")
	sheet.visible=id>0
	for b in d.lots:
		if b.id==id:
			var n=d.lots.filter(func(v):return v.get("shipment",v.id)==b.get("shipment",id)).size()
			sheet_label.text="№%d   •   %s\n%s   •   E"%[id,S.NAMES[b.sku],"%d × 5 л"%n if b.sku<3 else "%d шт"%b.qty]
	board.text="ОТКРЫТО" if d.started and not d.paused else "ЗАКРЫТО"
	for i in signs.size():signs[i].text=S.NAMES[i]+"\n%d ₽/л"%d.prices[i]
func report(d):
	var s=d.shift
	return "ДЕНЬ %d    /    %d мл продано   •   %d мл списано\nНаличные %.2f   /   карта %.2f   /   выручка %.2f\nСебестоимость %.2f    •    недобор %.2f\nПотери %.2f   /   порча %.2f   /   расходы %.2f\nНалог %.2f   /   комиссия %.2f   /   штрафы %.2f\nДолг сдачи %.2f   /   счета %.2f   /   прибыль %.2f ₽\nОстаток денег %.2f ₽   •   с резервом"%[d.day,s.volume,d.losses_ml-s.loss_start,(d.cash_sales-s.cash)/100.,(d.card_sales-s.card)/100.,s.revenue/100.,s.cost/100.,s.shortfall/100.,s.waste/100.,s.spoil/100.,s.expenses/100.,s.tax/100.,s.fee/100.,s.fine/100.,d.liability/100.,d.arrears/100.,Eco.profit(s)/100.,(d.cash_kopecks+d.bank+d.reserve_funds)/100.]
func key(c,g):
	confirm=""
	if c==KEY_T and tab!="":
		tab=""
		return true
	var tabs={KEY_T:"phone",KEY_I:"stock",KEY_P:"prices",KEY_J:"receipt"}
	if c in tabs:
		g.action("stop")
		tab=tabs[c]
		note=""
		return true
	if tab=="":return false
	if c==KEY_ESCAPE:
		tab=""
		return true
	if tab=="report" and c==KEY_ENTER:
		g.checkpoint()
		return true
	var d=g.book.duplicate(true)
	note=""
	if tab=="phone":
		if c>=KEY_1 and c<=KEY_7:
			cart=c-KEY_1
			quantity=1
		elif cart in [0,1,2] and c in [KEY_LEFT,KEY_RIGHT]:
			quantity=clampi(quantity+(1 if c==KEY_RIGHT else -1),1,S.capacity(d))
		elif cart>=0 and c==KEY_ENTER:
			note=S.purchase(d,cart,quantity)
			if not note:
				note="Оплачено, место закреплено. I — статус."
				cart=-1
				quantity=1
	elif tab=="prices":
		if c>=KEY_1 and c<=KEY_3:sku=c-KEY_1
		if c in [KEY_LEFT,KEY_RIGHT]:d.prices[sku]=clampi(d.prices[sku]+(2 if c==KEY_RIGHT else -2),2,2000)
	elif tab=="stock":
		if c in [KEY_7,KEY_8,KEY_9] and not g.o:
			var t=c-KEY_7
			var flush=mini(d.kegs[t],50)
			S.draw(d,t,flush,0,[])
			note="Промывка %d мл"%flush
		if c==KEY_R:note="Кега возвращена" if S.give_back(d,first(d,"empty")) else "Нет пустых кег"
		if c==KEY_M:
			note="Кеги перенесите от D5 на полку"
			for item in d.lots:
				if item.state=="signed" and item.sku>=3:
					if S.place(d,item.id):note="Упаковка размещена"
					break
		if c==KEY_V and d.reserve_funds>=100000:
			d.reserve_funds-=100000
			d.bank+=100000
		if c==KEY_F and d.bank>=100000 and not g.pay:
			d.bank-=100000
			d.cash_kopecks+=100000
			Till.add(d.drawer,Till.seed_money(100000))
		if c==KEY_B and not g.pay:
			var notes=Till.pack(100000,d.drawer)
			if notes and d.cash_kopecks-d.liability>=100000:
				Till.add(d.drawer,notes,-1)
				d.cash_kopecks-=100000
				d.bank+=100000
			else:note="Не хватает свободных наличных"
	Eco.settle(d)
	if g.store.save(d):
		g.book.merge(d,true)
		if g.pay:g.pay.drawer=g.book.drawer
	else:note="Ошибка записи"
	return true

const B=preload("res://scripts/domain/branch.gd")
var confirm=""
func command(g,cmd):
	var d=g.book.duplicate(true)
	var b=d.branch
	if cmd.begins_with("page."):
		tab=cmd.substr(5)
		note=""
		confirm=""
		return
	if cmd!=confirm:
		confirm=cmd
		note="Нажмите ещё раз для подтверждения"
		return
	confirm=""
	note=""
	match cmd:
		"staff":note=B.hire(d)
		"s","k":note=B.upgrade(d,cmd)
		"loan":
			if d.bank<b.loan:note="Не хватает денег"
			else:
				d.bank-=b.loan
				d.ledger["early:%d"%b.serial]=b.loan
				b.loan=0
				b.days=0
		"debt","lamp":
			note=g.Business.purchase(g.book,g.store,1 if cmd=="debt" else 2,g.book.transaction+1)
			g.set_light()
			return
		"holder":
			if b.holder:return
			if d.bank<250000:note="Не хватает денег"
			else:
				b.holder=true
				d.bank-=250000
		"agree","decline","pause","resume":
			if g.o or b.inspection or b.rejected:return
			if cmd=="agree" and not b.k:b.k=1
			if cmd=="decline" and not b.k:b.rejected=true
			if cmd=="resume" and b.k and g.open and not b.ended:b.active=true
			if cmd=="pause":B.stop(b)
		"keep","shut":
			if not B.resolve(d,cmd=="keep"):return
			tab=""
	if g.store.save(d):
		g.book.merge(d,true)
		if g.pay:g.pay.drawer=g.book.drawer
		if cmd in ["keep","shut"]:g.dismiss()
	else:note="Ошибка записи"
