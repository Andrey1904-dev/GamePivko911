extends RefCounted
var path="user://shop-v1.dat"
var warning=""
var blocked=false
const Eco=preload("res://scripts/domain/economy.gd")
func initial():
	return Eco.upgrade(legacy(),true)
func legacy():
	return {"schema_version":2,"kegs":[5000,0,0],"spares":[0],"visits":{},"ledger":{},"pending":{},"cash_sales":0,"card_sales":0,"closing":false,"shift":{},"day":0,"closed":true,"cash_kopecks":200000,"losses_ml":0,"completed_order_ids":[],"next_id":1,"debt":120000,"lamp":false,"sold":0,"transaction":0,"report":""}

func valid(d):
	if typeof(d)!=TYPE_DICTIONARY:return false
	var base=legacy()
	for k in base:
		if not d.has(k) or typeof(d[k])!=typeof(base[k]):return false
		if typeof(d[k])==TYPE_INT and ((d[k]<0 and k!="cash_sales") or d[k]>1000000000000):return false
	for key in ["drawer","work"]:
		if typeof(d.get(key))!=TYPE_DICTIONARY:return false
	for key in ["bank","reserve_funds","liability","clock","serial","refusals","arrears","charged"]:
		if typeof(d.get(key))!=TYPE_INT:return false
	for key in ["paused","started"]:
		if typeof(d.get(key))!=TYPE_BOOL:return false
	if typeof(d.get("lots"))!=TYPE_ARRAY or typeof(d.get("prices"))!=TYPE_ARRAY or d.prices.size()<7:return false
	for value in d.drawer:
		if not value in Eco.T.VALUES or typeof(d.drawer[value])!=TYPE_INT or d.drawer[value]<0:return false
	if typeof(d.get("branch"))!=TYPE_DICTIONARY or d.schema_version!=5 or Eco.T.total(d.drawer)!=d.cash_kopecks or d.bank<0 or d.reserve_funds<0 or d.liability<0 or d.started==d.closed or d.next_id<1 or d.debt not in [0,120000] or d.kegs.size()!=3:return false
	for n in d.kegs:
		if typeof(n)!=TYPE_INT or n<0 or n>5000:return false
	for t in d.spares:
		if t not in [0,1,2]:return false
	for key in Eco.new_shift(d):
		if typeof(d.shift.get(key))!=TYPE_INT:return false
	if not d.closed and (d.day<=0 or d.clock<Eco.START or d.clock>Eco.END):return false
	if d.pending:
		var r=d.pending
		if d.closed or r.get("status") not in ["paid","ready"]:return false
		for k in ["id","kind","tap","volume","price","net","received","change"]:
			if typeof(r.get(k))!=TYPE_INT:return false
		if r.kind<0 or r.kind>=50 or r.tap not in [0,1,2] or r.id<=0 or r.id>=d.next_id or r.id in d.completed_order_ids:return false
		if r.status=="paid" and d.ledger.get(r.id)!=r:return false
		if r.status=="ready" and d.ledger.has(r.id):return false
		if typeof(r.get("items"))!=TYPE_ARRAY or r.items.size() not in [1,2,3,4]:return false
		var amount=0
		for item in r.items:
			if typeof(item)!=TYPE_DICTIONARY or item.get("size") not in [500,1000,1500] or item.get("ml")!=item.size or not item.get("sealed"):return false
			amount+=item.size
		if amount!=r.volume or r.price<=0:return false
	var last=0
	for id in d.completed_order_ids:
		if typeof(id)!=TYPE_INT or id<=last or id>=d.next_id:return false
		last=id
	return true

func write_file(dest,data):
	var f=FileAccess.open(dest+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_var(data)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(dest+".tmp",dest)==OK

func save(d):
	if blocked or not valid(d):return false
	if not write_file(path,d):return false
	if not write_file(path+".bak",d):warning="Резервная копия недоступна"
	return true

func migrate(old):
	if typeof(old)!=TYPE_DICTIONARY:return {}
	if old.get("schema_version")==5:return old
	if old.get("schema_version") not in [1,2,3,4]:return {}
	var backup=path+".v"+str(old.schema_version)
	if not FileAccess.file_exists(backup) and not write_file(backup,old):
		blocked=true
		warning="Ошибка резервной копии"
		return {}
	if old.schema_version in [3,4]:
		var data=old.duplicate(true)
		if typeof(data.get("drawer"))!=TYPE_DICTIONARY or typeof(data.get("ledger"))!=TYPE_DICTIONARY or typeof(data.get("pending"))!=TYPE_DICTIONARY:return {}
		var drawer=Eco.T.exchange(data.drawer)
		if drawer==null or typeof(data.get("cash_kopecks"))!=TYPE_INT or typeof(data.get("bank"))!=TYPE_INT:return {}
		var cents=data.cash_kopecks-Eco.T.total(drawer)
		if cents<0 or cents>=100:return {}
		if cents:
			data.bank+=cents
			data.cash_kopecks-=cents
			data.ledger["drawer_cents_v5"]=cents
			warning="Остаток %d коп. перенесён в банк"%cents
		data.drawer=drawer
		var r=data.pending
		if r and r.get("status")=="ready" and r.get("method")=="cash":
			for key in ["notes","selected"]:
				if typeof(r.get(key))!=TYPE_DICTIONARY:return {}
				r[key]=Eco.T.exchange(r[key])
				if r[key]==null:return {}
			if Eco.T.total(r.notes)!=r.received or Eco.T.total(r.selected)!=r.change:return {}
			for v in r.selected:
				if r.selected[v]>drawer.get(v,0)+r.notes.get(v,0):return {}
		if old.schema_version==3:Eco.Branch.init(data)
		data.schema_version=5
		return data
	var copy=convert_v1(old.duplicate(true))
	for k in legacy():
		if not copy.has(k) or typeof(copy[k])!=typeof(legacy()[k]):return {}
	if copy.kegs.size()!=3:return {}
	for qty in copy.kegs:
		if typeof(qty)!=TYPE_INT or qty<0 or qty>5000:return {}
	for v in copy.spares:
		if v not in [0,1,2]:return {}
	return Eco.upgrade(copy)

func convert_v1(old):
	if typeof(old)!=TYPE_DICTIONARY or old.get("schema_version")!=1:return old
	if not old.get("closed",false) or typeof(old.get("reserve"))!=TYPE_INT or typeof(old.get("keg_ml"))!=TYPE_INT:return {}
	if old.reserve<0 or old.reserve%5000 or old.reserve>100000000 or old.keg_ml<0 or old.keg_ml>10000:return {}
	var d=legacy()
	for k in old:
		if d.has(k) and k!="schema_version":d[k]=old[k]
	var total=old.keg_ml+old.reserve
	d.kegs[0]=0 if total==0 else (total-1)%5000+1
	d.spares.resize((total-d.kegs[0])/5000)
	d.spares.fill(0)
	return d

func restore():
	var found=false
	for file in [path,path+".bak"]:
		if not FileAccess.file_exists(file):continue
		found=true
		var f=FileAccess.open(file,FileAccess.READ)
		if f and f.get_length()>8:
			var d=migrate(f.get_var(false))
			if valid(d):
				if file!=path:warning="Восстановлена резервная копия"
				elif not d.closed and not warning:warning="Смена восстановлена"
				if d.work:
					d.shift.waste+=d.work.cost
					d.losses_ml+=d.work.ml
					d.work={}
					warning="Незавершённый розлив списан"
				return d
	if found:
		blocked=true
		warning="Обе копии повреждены. Запись отключена."
	elif FileAccess.file_exists(path+".open"):warning="Первая смена прервана. Восстановлен старт."
	return initial()
