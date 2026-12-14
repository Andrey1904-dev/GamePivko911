extends SceneTree
const T=preload("res://scripts/domain/till.gd")
func _initialize():
	for x in [[500,100,400,0,0],[350,0,350,50,0],[500,150,350,50,0],[1000,400,600,0,200]]:
		var d={"drawer":T.seed_money(500000),"cash_kopecks":500000,"ledger":{},"cash_sales":0,"liability":0,"shift":{"volume":0,"income":0,"shortfall":0,"revenue":0},"sold":0}
		var r={"method":"cash","id":1,"price":40000,"net":(x[0]-x[1])*100,"volume":2000,"notes":T.pack(x[0]*100),"selected":T.pack(x[1]*100)}
		assert(T.post(d,r) and not T.post(d,r))
		assert(d.cash_kopecks==500000+x[2]*100 and r.shortfall==x[3]*100 and d.liability==x[4]*100)
		if x[4]:
			assert(T.refund(d,1) and not T.refund(d,1) and d.cash_kopecks==540000 and d.shift.revenue==40000)
	print("TILL OK")
	quit()
