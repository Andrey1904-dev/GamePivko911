extends SceneTree
const S=preload("res://scripts/domain/stock.gd")
const O=preload("res://scripts/domain/order.gd")
func _initialize():
	var store=preload("res://scripts/save/store.gd").new()
	store.path="user://migration-test.dat"
	if FileAccess.file_exists("user://test-only.dat"):
		var f=FileAccess.open("user://test-only.dat",FileAccess.READ)
		var prev=f.get_var(false)
		store.path="user://previous-copy-test.dat"
		assert(store.write_file(store.path,prev))
		var v2=store.restore()
		assert(prev.schema_version==1 and v2.cash_kopecks==prev.cash_kopecks and v2.day==prev.day and v2.completed_order_ids==prev.completed_order_ids)
		assert(S.available(v2,0)==prev.keg_ml+prev.reserve and v2.lamp==prev.lamp and v2.debt==prev.debt)
		print("001–003 copy day ",v2.day," balance ",v2.cash_kopecks," stock ",S.available(v2,0))
		store.path="user://migration-test.dat"
	var old={"schema_version":1,"day":9,"closed":true,"cash_kopecks":380000,"keg_ml":9600,"losses_ml":400,"completed_order_ids":[1,2],"next_id":4,"reserve":25000,"lamp":true,"debt":0,"sold":3000,"transaction":3,"report":"old"}
	store.write_file(store.path,old)
	var legacy=store.restore()
	assert(S.available(legacy,0)==34600 and legacy.day==9 and legacy.lamp and legacy.next_id==4)
	assert(S.buy(legacy,1)!="" and legacy.cash_kopecks==380000)
	store.path="user://004-copy-005-test.dat"
	var old4=store.legacy()
	if FileAccess.file_exists("user://test-update.dat"):
		var f4=FileAccess.open("user://test-update.dat",FileAccess.READ)
		old4=f4.get_var(false)
	assert(old4.schema_version==2)
	assert(store.write_file(store.path,old4))
	var migrated=store.restore()
	assert(FileAccess.file_exists(store.path+".v2") and migrated.ledger.size()==old4.ledger.size()+1)
	assert(migrated.debt==old4.debt and migrated.lamp==old4.lamp and migrated.kegs==old4.kegs and migrated.spares==old4.spares and migrated.cash_kopecks+migrated.bank==old4.cash_kopecks)
	for id in old4.ledger:assert(migrated.ledger[id]==old4.ledger[id])
	print("004 copy ",old4.cash_kopecks," kegs ",old4.kegs," ledger ",old4.ledger.size())
	var d=store.initial()
	d.bank=0
	assert(S.buy(d,1)!="" and d.lots.size()==6)
	for v in [500,1000,1500,2000,2500,3000]:
		var o=O.new(d,1,0,0,v)
		assert(o.bottles.size()==(1 if v<=1500 else 2))
		o.act("take",0)
		assert(not o.act("place",1))
		o.act("place",0)
		assert(not o.act("pull",1))
		if v==500:
			o.act("pull",0)
			for i in 1560:o.tick(false)
			assert(o.ml==500 and d.losses_ml==4500 and d.kegs[0]==0 and not o.act("pull",0))
			assert(not S.connect_keg(d,0) and S.give_back(d,1) and not S.give_back(d,1) and S.connect_keg(d,0))
	print("Migration, capacity, taps, 6 sizes OK")
	quit()
