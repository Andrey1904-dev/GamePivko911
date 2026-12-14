extends RefCounted
const COSTS=[0,120000,70000]

static func purchase(book,store,item,number):
	if item not in [1,2]:return "Нет операции"
	if not book.closed or number!=book.transaction+1:return "Операция недоступна"
	if item==1 and not book.debt:return "Кредит погашен"
	if item==2 and book.lamp:return "Подсветка уже установлена"
	if book.bank<COSTS[item]:return "Не хватает денег"
	var d=book.duplicate(true)
	d.bank-=COSTS[item]
	d.transaction=number
	match item:
		1:d.debt=0
		2:d.lamp=true
	if not store.save(d):return "Ошибка записи. Оплата отменена."
	book.merge(d,true)
	return ["Запас пополнен","Кредит погашен","Свет установлен"][item]
