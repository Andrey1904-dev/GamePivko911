extends Control
const Stock=preload("res://scripts/domain/stock.gd")
const Eco=preload("res://scripts/domain/economy.gd")
const Catalog=preload("res://scripts/domain/catalog.gd")
const Paper=Color("fff1d7")
const Soft=Color("d2c5b1")
const Amber=Color("f7bb60")
const Green=Color("a7dbad")
const Red=Color("ff9887")
const Ink=Color("211d19")
const Back=Color("211d19f7")
const Raised=Color("393129")
const Line=Color("5a4d3e")
var g
var font
var bounds=Vector2(1280,720)
var buttons=[]
var cursor=Vector2(-1,-1)
var selected=-1
var debug=false
var help=false
var expanded=false
var page=0
var last=""
var reminder=0.
var previous_arrival=-1
var previous_empty=false
var violations=[]
var drawn=[]
var was_modal=false
var last_notice=""
var first=true
var status_age=0.
var old_status=""
var last_id=-1
var w=0.
var captured_before=true
func setup(shop):
	g=shop
	font=ThemeDB.fallback_font
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	first=not g.book.visits
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func modal():
	return help or g.selector or g.office.tab!=""
func screen():
	if help:return "help"
	if g.selector:return "selector"
	return g.office.tab
func lit(n):
	return ("%d"%[n/1000] if n%1000==0 else ("%.1f"%(n/1000.)).replace(".",","))+" л"
func rub(n):
	var a=str(absi(n)/100)
	var v=""
	while a.length()>3:
		v=" "+a.right(3)+v
		a=a.left(a.length()-3)
	return ("−" if n<0 else "")+a+v+(",%02d"%(absi(n)%100) if n%100 else "")+" ₽"
func clock_text():
	return "%02d:%02d"%[g.book.clock/3600,g.book.clock/60%60]
func update_view():
	var s=get_viewport().get_visible_rect().size
	scale=Vector2.ONE*minf(s.x/1280.,s.y/720.)
	bounds=s/scale
	var tab=screen()
	if last!=tab:
		last=tab
		selected=-1
		buttons.clear()
		expanded=false
		page=0
	if was_modal!=modal():
		was_modal=modal()
		if not g.testing:
			if was_modal:
				captured_before=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			elif not g.register.active and captured_before:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	var id=g.office.first(g.book,"arrived")
	if id>0 and previous_arrival!=id:g.say("Поставка приехала. Лист у D5")
	previous_arrival=id
	var empty=g.stage==3 and g.book.kegs[g.o.tap]==0
	if empty and not previous_empty:g.say("Кег пуст. Откройте склад  I")
	previous_empty=empty
	if g.notice and g.notice!=last_notice:
		last_notice=g.notice
		g.say(g.notice)
	if g.register.active and old_status!=g.pay.status:
		old_status=g.pay.status
		status_age=2.7
	if not g.register.active:old_status=""
	if g.o and g.o.id!=last_id:
		last_id=g.o.id
		first=g.book.visits.get(g.o.kind,1)==1 and g.book.next_id==2
	queue_redraw()

func advance(dt):
	reminder=maxf(0,reminder-dt)
	status_age=maxf(0,status_age-dt)

func dispatch(code):
	if typeof(code)==TYPE_STRING and code.begins_with("@"):
		g.office.command(g,code.substr(1))
	elif str(code)=="more":
		expanded=not expanded
		page=0
		selected=-1
	elif str(code)=="prev" or str(code)=="next":
		page=maxi(0,page+(-1 if str(code)=="prev" else 1))
	elif help:
		if code==KEY_ESCAPE:help=false
	else:
		var ev=InputEventKey.new()
		ev.physical_keycode=code
		ev.pressed=true
		g.game_input(ev)
	update_view()

func handle(e):
	if e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode
		if k==KEY_F9 and e.shift_pressed:
			debug=not debug
			queue_redraw()
			return true
		if k==KEY_SLASH and not g.register.active and not g.book.branch.inspection:
			help=not help
			g.action("stop")
			update_view()
			return true
		if k==KEY_Q and not modal() and not g.register.active:
			reminder=5.
			return true
	if screen()=="case" and e is InputEventKey and e.physical_keycode not in [KEY_T,KEY_ESCAPE,KEY_TAB,KEY_ENTER,KEY_SPACE]:return true
	if not modal():return false
	if e is InputEventMouse:
		cursor=e.position/scale
		selected=-1
		if e is InputEventMouseButton and e.pressed and e.button_index==1:
			for b in buttons:
				if b[0].has_point(cursor):
					dispatch(b[1])
					break
		queue_redraw()
	elif e is InputEventKey and e.pressed and not e.echo:
		var k=e.physical_keycode
		if k==KEY_TAB and buttons.size():
			selected=posmod(selected+(-1 if e.shift_pressed else 1),buttons.size())
			cursor=Vector2(-1,-1)
		elif k in [KEY_ENTER,KEY_SPACE] and selected>=0 and selected<buttons.size():
			dispatch(buttons[selected][1])
		elif k==KEY_SPACE and screen() in ["receipt","report"]:dispatch("more")
		elif k==KEY_PAGEUP:dispatch("prev")
		elif k==KEY_PAGEDOWN:dispatch("next")
		elif help:
			if k==KEY_ESCAPE:dispatch(k)
		elif g.selector:
			if k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_ESCAPE,KEY_G,KEY_F6]:dispatch(k)
		elif k in [KEY_ESCAPE,KEY_T,KEY_P,KEY_I,KEY_J] or (screen()=="receipt" and k==KEY_H):dispatch(k)
		elif screen()=="phone" and (k in [KEY_ENTER,KEY_LEFT,KEY_RIGHT] or k>=KEY_1 and k<=KEY_7):dispatch(k)
		elif screen()=="prices" and k in [KEY_LEFT,KEY_RIGHT,KEY_1,KEY_2,KEY_3]:dispatch(k)
		elif screen()=="stock" and k in [KEY_R,KEY_M,KEY_V,KEY_B,KEY_F,KEY_7,KEY_8,KEY_9]:dispatch(k)
		elif screen()=="report" and k==KEY_ENTER:dispatch(k)
		queue_redraw()
	return true

func rect(x,y,width,height,color=Back,r=10,edge=null):
	var style=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(r)
	if edge!=null:
		style.set_border_width_all(2)
		style.border_color=edge
	draw_style_box(style,Rect2(x,y,width,height))
func length_of(t,px):
	return font.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
func text_at(x,y,t,px=17,color=Paper,width=0.,align=0):
	t=str(t)
	while width>0 and length_of(t,px)>width and px>16:px-=1
	var span=length_of(t,px)
	if width>0 and span>width+1 or x<0 or y<0 or x+span>bounds.x+1 or y+px>bounds.y+1:
		if not t in violations:violations.append(t)
	drawn.append(t)
	draw_string(font,Vector2(x+(width-span)*align,y+font.get_ascent(px)),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
func paragraph(x,y,t,width,color=Paper):
	var line=""
	for word in t.split(" "):
		if length_of(line+" "+word,17)>width and line:
			text_at(x,y,line,17,color,width)
			y+=23
			line=""
		line+=(" " if line else "")+word
	if line:text_at(x,y,line,17,color,width)
	return y+23
func button(x,y,width,t,action,strong=false,h=38,marked=false):
	var focused=selected==buttons.size()
	var area=Rect2(x,y,width,h)
	buttons.append([area,action])
	var hover=area.has_point(cursor)
	rect(x,y,width,h,Amber if strong else (Line if hover else Raised),8,Paper if focused else (Amber if marked or hover else null))
	text_at(x+6,y+(h-22)*.5,t,17,Ink if strong else (Amber if marked else Paper),width-12,.5)
func hint():
	if g.timer>0 or g.resume_view or g.selector or g.register.active:return ""
	var dock_hint=g.dock.hint()
	if dock_hint:return dock_hint
	if g.at_sign():return "E   "+("Закрыть вход" if g.open else "Открыть магазин")
	if g.dock.held():return "Кега №%d   •   к месту %d"%[g.dock.held().id,g.dock.held().slot+1]
	if not g.o:return ""
	if g.stage in [2,3] and not g.reachable() and not g.o.flowing:return "Подойди ближе"
	if g.stage==2 and g.aimed_tap()!=g.o.tap:return "Наведись на "+Stock.NAMES[g.o.tap]
	if g.stage==5 and not g.focus() and (first or reminder>0):return "Подойди к кассе"
	if not g.focus():return ""
	match g.stage:
		1:return "E   Взять бутылку" if Stock.units(g.book,2+g.o.goal/500)>0 else "T   Заказать тару"
		2:
			if g.aimed_tap()==g.o.tap:return "E   Подставить бутылку"
		3:
			if g.o.flowing:return ""
			if g.o.ml>=g.o.goal:return "E   Закрутить крышку" if Stock.units(g.book,6)>0 else "T   Заказать крышки"
			if not g.book.kegs[g.o.tap]:return "I   Открыть склад"
			if g.aimed_tap()==g.o.tap and g.bench.pet.position.distance_to(g.bench.outlet(g.o.tap))<.003:return "ЛКМ   Налить"
		5:return "E   К расчёту"
	return ""

func badge(x,y,t,color=Paper):
	var width=length_of(t,17)+28
	rect(x,y,width,38)
	text_at(x+14,y+8,t,17,color)
func _draw():
	drawn.clear()
	buttons.clear()
	if not g:return
	if modal():
		draw_panel()
		return
	if g.register.active:
		checkout()
		return
	var mid=bounds/2.
	draw_circle(mid,3.8,Color("221c1695"),true,-1,true)
	draw_circle(mid,2.1,Paper,true,-1,true)
	if debug:
		rect(18,16,450,98)
		text_at(32,26,clock_text()+("   Открыто" if g.open else "   Закрыто")+"    ID "+str(g.book.next_id)+"    Этап "+str(g.stage))
		text_at(32,54,"Ящик "+rub(g.book.cash_kopecks)+"    Банк "+rub(g.book.bank),16,Paper,425)
		text_at(32,80,"мл "+str(g.book.kegs)+"   Очередь "+str(g.people.size()),16)
	var msg=g.message if g.msg_time>0 else ""
	if g.book.branch.inspection:
		badge(24,bounds.y-72,"T    Проверка • требуется решение")
	elif g.case_id:
		var r=g.book.ledger[g.case_id]
		rect(24,bounds.y-114,445,90)
		text_at(40,bounds.y-104,"Чек №%d   •   Верните %s"%[r.id,rub(r.due)],20)
		text_at(40,bounds.y-66,("Y   Штраф "+rub(r.fine_amount)) if g.talking else ("H   Вернуть     L   Отказать" if r.issue=="waiting" else "H   Вернуть     O   Впустить полицейского"),17,Amber)
	elif g.stage==3:
		var o=g.o
		var ix="%d/%d"%[o.ready+1,o.bottles.size()] if o.bottles.size()>1 else ""
		rect(24,bounds.y-101,284,77)
		text_at(41,bounds.y-91,"%d / %d мл"%[o.ml,o.goal],22)
		text_at(241,bounds.y-89,ix,18,Soft)
		rect(41,bounds.y-53,250,10,Line,5)
		if o.ml:rect(41,bounds.y-53,maxf(3.,250.*o.ml/o.goal),10,Green if o.ml==o.goal else Amber,5)
		if reminder>0 and not g.book.kegs[o.tap] and o.ml<o.goal and not msg:msg="Кег пуст. I — склад, %d — подключить"%(o.tap+7)
	elif g.o and g.stage!=6:
		order_card()
	if g.stage==6 and g.pickup<.45:msg=g.profile.thanks
	if msg and not (g.stage==3 and g.o.flowing):
		var length_px=length_of(msg,17)
		if length_px<444:badge(bounds.x-length_px-52,22,msg,Green if g.stage==6 else Paper)
		else:
			rect(bounds.x-440,20,420,81)
			paragraph(bounds.x-424,30,msg,388)
	var t=hint()
	if t:
		var offset=mid.x-58-length_of(t,17)-28
		badge(offset,mid.y-55,t,Amber)
	if reminder>0 and not g.o and not g.case_id:badge(24,bounds.y-64,clock_text()+"    O   Вход     /   Справка")
	if reminder>0 and g.stage==3 and not g.o.flowing:
		badge(24,bounds.y-148,Stock.NAMES[g.o.tap]+"  "+lit(g.o.volume)+"    В кеге %d мл"%g.book.kegs[g.o.tap])
func order_card():
	var o=g.o
	var y=132 if debug else 24
	var title=Stock.NAMES[o.tap]+"  ·  "+lit(o.volume)
	var extra=""
	if g.stage==5:extra=("Карта" if not g.pay.amount else "Ввод не завершён") if g.pay.card else ("Расчёт начат" if g.pay.accepted else "Наличные")
	elif g.stage<=2 and not o.ready and Stock.available(g.book,o.tap)<o.volume:extra="Мало пива. 1–3 замена, X отмена"
	elif g.stage==2 and g.aimed_tap()==o.tap and g.focus():extra="В кеге  %d мл"%g.book.kegs[o.tap]
	elif reminder>0:extra=" + ".join(o.bottles.map(func(b):return lit(b.size)))
	rect(24,y,320,112 if extra else 83)
	rect(24,y+12,4,58,Amber,2)
	text_at(42,y+10,title,22,Paper,285)
	text_at(42,y+46,"Готово %d из %d"%[o.ready,o.bottles.size()],17,Soft)
	text_at(185,y+43,rub(o.price),20,Amber,141,1.)
	if extra:text_at(42,y+79,extra,16,Soft,287)
	if g.stage==1 and (g.since<4.2 or (g.since>g.profile.patience*.7 and g.since<g.profile.patience*.7+4)):
		var line=g.profile.wait if g.since>4.2 else g.greeting
		var more=23 if length_of(g.profile.name,17)>335 else 0
		rect(24,bounds.y-118-more,368,94+more)
		var below=paragraph(40,bounds.y-107-more,g.profile.name,335,Amber)
		paragraph(40,below+3,line,335)
func checkout():
	var pay=g.pay
	var x=24
	var y=22
	if pay.card or pay.mode in ["offer","taking"]:
		rect(x,y,286,137)
		text_at(x+17,y+14,"Заказ",18,Soft)
		text_at(x+15,y+40,rub(pay.price),34,Amber,254)
		text_at(x+17,y+93,"Ввод" if pay.card else "В руках",17,Soft)
		text_at(x+83,y+85,(pay.amount+" ₽" if pay.amount else "—") if pay.card else rub(pay.tender),26,Paper,185,1.)
	var lines={"terminal":["Цифры   Ввести сумму","Enter   Подтвердить","C   Очистить","Esc   Выйти"],"offer":["ЛКМ   Принять "+rub(pay.tender),"K   Карта"],"taking":["Принимаю деньги…"],"processing":["Обработка…"],"paid":["✓   Оплачено"],"drawer":["ЛКМ   Добавить","ПКМ   Убрать","D   Запросить доплату","R   Сброс    K   Карта","Пробел   Подтвердить","Esc   Выйти"]}
	var rows=lines[pay.mode]
	var top=bounds.y-46-rows.size()*26
	rect(24,top,261,rows.size()*26+22)
	for i in rows.size():text_at(40,top+10+i*26,rows[i],17,Green if pay.mode=="paid" else Paper,254)
	if pay.status and status_age>0 and pay.mode in ["drawer","terminal"]:
		rect(x,194,286,69)
		paragraph(x+16,207,"Неверная сумма" if pay.card else pay.status,253,Green if pay.status=="Доплата принята" else Red)

func draw_panel():
	var tab=screen()
	w=398 if tab in ["phone","prices"] else (538 if tab=="help" else 474)
	var tablet=tab not in ["help","selector","report"]
	if tablet:w=510
	var x=(bounds.x-w+204)*.5 if tablet else bounds.x-w-24
	var y=(bounds.y-672)*.5
	rect(x-4,y-4,w+8,680,Color("14110ffc"),25,Line)
	rect(x,y,w,672,Color("24201c"),22)
	var titles={"shelf":"Склад • монтаж","staff":"Сотрудники","grow":"Развитие","money":"Финансы","demand":"Спрос","room":"Каморка","case":"Проверка","phone":"Закупки","prices":"Мои цены","stock":"Склад","report":"Итог дня","receipt":"Касса","help":"Управление","selector":"Покупатели"}
	text_at(x+22,y+19,titles[tab],26,Paper,w-208)
	text_at(x+w-188,y+25,clock_text(),18,Soft)
	button(x+w-111,y+15,94,"Esc   ×",KEY_ESCAPE)
	if g.o:
		var s="Заказ   "+Stock.NAMES[g.o.tap]+"  "+lit(g.o.volume)
		if g.stage==5:s="Ожидает оплаты   "+rub(g.o.price)
		if g.stage==6:s="✓   Оплачено"
		badge(20,24,s)
	if tablet and tab!="case":
		rect(x-213,y-4,212,680,Color("181716"),20,Line)
		text_at(x-190,y+25,"СУМКИН",22,Amber)
		for i in 9:
			var id=["phone","stock","prices","money","receipt","staff","grow","demand","room"][i]
			button(x-201,y+76+i*56,188,titles[id],"@page."+id,false,46,id==tab)
		text_at(x-187,y+616,"День %d"%(g.book.day+int(g.book.closed)),18,Soft)
		rect(x+20,y+79,w-40,2,Line,0)
	if tab=="phone":phone(x+20,y+116)
	elif tab=="prices":prices(x+20,y+125)
	elif tab=="stock":stock(x+20,y+122)
	elif tab=="help":instructions(x+23,y+75)
	elif tab=="selector":catalog(x+22,y+94)
	elif tab not in ["receipt","report"]:extra(tab,x+20,y+109)
	else:report(x+20,y+(74 if tab=="report" else 115),tab=="report")
	if g.office.note and tablet and tab!="receipt":
		paragraph(x+22,y+608,g.office.note,w-44,Green if g.office.note.begins_with("Оплачено") or g.office.note in ["Кега возвращена","Товар размещён"] else Amber)

func pair(x,y,title,value,width,accent=Paper):
	text_at(x,y,title,17,Soft,width*.51)
	text_at(x+width*.51,y-1,value,18,accent,width*.49,1.)

func phone(x,y):
	var off=g.office
	var d=g.book
	var width=w-40
	text_at(x,y,"Хмель Урала",17,Soft,119)
	text_at(x+121,y,"Банк  "+rub(d.bank),17,Paper,width-121,1.)
	for i in 7:
		var line=y+35+i*42
		var active=off.cart==i
		button(x,line,width,"",KEY_1+i,false,37,active)
		text_at(x+13,line+8,str(i+1),16,Amber)
		text_at(x+39,line+7,Stock.NAMES[i],17,Paper,128)
		text_at(x+178,line+8,("%d л"%(5*(off.quantity if active else 1))) if i<3 else "%d шт"%Stock.QUANTITY[i],16,Soft)
		text_at(x+230,line+7,rub(Stock.QUANTITY[i]*Stock.COST[i]*(off.quantity if active else 1)),17,Paper,width-244,1.)
	if off.cart<0:
		text_at(x,y+352,"Мест свободно   %d"%maxi(0,Stock.capacity(d)-Stock.slots(d))+"",20)
		text_at(x,y+392,"Доставка через час игры",17,Soft)
		text_at(x,y+419,"50 ₽ за доставку, 100 ₽ залог кеги",16,Soft)
	else:
		var id=off.cart
		var n=off.quantity
		if id<3:
			button(x,y+332,48,"−",KEY_LEFT)
			button(x+197,y+332,48,"+",KEY_RIGHT)
			text_at(x+60,y+341,"%d × 5 л  •  %d л"%[n,n*5],17)
			text_at(x+258,y+341,"Свободно %d мест"%maxi(0,Stock.capacity(d)-Stock.slots(d)),16,Soft)
		else:text_at(x,y+340,Stock.NAMES[id],19)
		text_at(x,y+380,"Через час    Доставка %d ₽    Залог %d ₽"%[n*Stock.DELIVERY/100,n*Stock.DEPOSIT/100 if id<3 else 0],17,Soft)
		button(x,y+414,width,"Оплатить   "+rub(Stock.total(d,id)*n)+"     ↵",KEY_ENTER,true,50)

func prices(x,y):
	var width=w-40
	var i=g.office.sku
	text_at(x,y,"За литр",17,Soft)
	for j in 3:
		var line=y+39+j*57
		button(x,line,width,"",KEY_1+j,false,49,j==i)
		text_at(x+14,line+13,"%d   %s"%[j+1,Stock.NAMES[j]],18,Paper)
		text_at(x+210,line+12,rub(g.book.prices[j]*100),20,Amber,width-225,1.)
	button(x,y+230,width*.5-5,"←     −2 ₽",KEY_LEFT)
	button(x+width*.5+5,y+230,width*.5-5,"+2 ₽     →",KEY_RIGHT)
	pair(x,y+305,"Закупка за литр",rub(Stock.COST[i]/5),width)
	text_at(x,y+356,"Тара с крышкой",18)
	text_at(x,y+387,"½ л   12 ₽     1 л   15 ₽     1½ л   20 ₽",16,Soft,width)
	paragraph(x,y+418,"Цена уже принятого заказа не изменится.",width)

func pages(x,y,count,step):
	var n=maxi(1,ceili(count/float(step)))
	page=mini(page,n-1)
	if n>1:
		button(x,y,55,"‹","prev")
		text_at(x+62,y+8,"%d / %d"%[page+1,n],16,Soft,100,.5)
		button(x+168,y,55,"›","next")

func stock(x,y):
	var d=g.book
	var width=w-40
	var rows=[]
	for group in [["Краны",["connected"]],["Резерв",["stock","empty"]],["Поставки",["transit","arrived","signed","carried","porter"]]]:
		var lines=[]
		for b in d.lots:
			if not b.state in group[1] or b.state=="stock" and b.sku>=3:continue
			var detail=""
			match b.state:
				"transit":detail="через %d мин"%ceili((b.arrival-Stock.now(d))/60.)
				"arrived":detail="на складе"
				"signed":detail="забрать у D5" if b.sku<3 else "разместить"
				"carried":detail="в руках"
				"porter":detail="у помощника"
				"empty":detail="пустая"
				_:detail="%d мл   •   %d ч"%[b.qty,maxi(0,(b.expires-Stock.now(d))/3600)]
			lines.append(["№%d  %s"%[b.id,Stock.NAMES[b.sku]],detail])
		rows.append([group[0],null])
		if not lines:lines.append(["Пусто",""])
		rows.append_array(lines)
	pages(x+width-223,y+267,rows.size(),9)
	for i in mini(9,rows.size()-page*9):
		var row=rows[i+page*9]
		if row[1]==null:text_at(x,y+i*29,row[0],18,Amber)
		else:pair(x+8,y+i*29,row[0],row[1],width-8)
	text_at(x,y+274,"Мест  %d из %d"%[Stock.slots(d),Stock.capacity(d)],16)
	text_at(x,y+315,"ПЭТ ½ / 1 / 1½     %d / %d / %d    Крышки %d"%[Stock.units(d,3),Stock.units(d,4),Stock.units(d,5),Stock.units(d,6)],16,Soft,width)
	button(x,y+355,205,"R   Возврат кеги",KEY_R)
	button(x+215,y+355,width-215,"M   Тара",KEY_M,true)
	pair(x,y+415,"Резерв денег",rub(d.reserve_funds),width)
	text_at(x,y+445,"B   В банк    F   Размен    V   Из резерва",16,Soft,width)

func report(x,y,end):
	var d=g.book
	var s=d.ledger.get("day%d"%d.day,d.shift) if d.closed else d.shift
	var width=w-40
	var fee=Eco.daily(d) if end else 0
	var profit=Eco.profit(s)-fee-(d.branch.reserve if d.branch.staff=="working" else 0)
	var money=(d.branch.reserve if d.branch.staff=="planned" else 0)+d.bank+d.cash_kopecks+d.reserve_funds-mini(fee,d.bank)
	text_at(x,y,"День %d"%d.day,17,Amber)
	for i in 3:
		var line=y+37+i*48
		text_at(x,line+6,["Выручка","Расходы","Прибыль"][i],19,Paper)
		text_at(x+126,line,rub([s.revenue,s.revenue-profit,profit][i]),27,(Green if profit>=0 else Red) if i==2 else Paper,width-126,1.)
	rect(x,y+185,width,2,Line,0)
	pair(x,y+200,"Деньги с резервом",rub(money),width)
	if expanded:
		var entries=[]
		for pair_row in [["Помощник",d.ledger.get("staff:%d"%d.day,d.branch.reserve if d.branch.staff=="working" else 0)],["Доля",s.get("share",0)],["Сюжетный платёж",s.get("story",0)],["Заём",d.branch.loan],["Продажи наличными",d.cash_sales-s.cash],["Картой",d.card_sales-s.card],["Себестоимость",s.cost],["Недобор",s.shortfall],["Потери и порча",s.waste+s.spoil],["Прочие расходы",s.expenses+fee],["Налог и комиссия",s.tax+s.fee],["Штрафы",s.fine],["Долг по сдаче",d.liability],["Счета",d.arrears+maxi(0,fee-d.bank)]]:
			entries.append([pair_row[0],rub(pair_row[1])])
		var ids=d.ledger.keys()
		ids.reverse()
		for id in ids:
			if typeof(id)!=TYPE_INT:continue
			var r=d.ledger[id]
			entries.append(["№%d  %s"%[id,Stock.NAMES[r.tap]],rub(r.net)])
			entries.append(["   Цена",rub(r.price)])
			if r.get("shortfall",0):entries.append(["   Недобор",rub(r.shortfall)])
			if r.get("refunded",0):entries.append(["   Возвращено",rub(r.refunded)])
			if r.get("due",0)>0:entries.append(["   Вернуть сдачу",rub(r.due)])
		pages(x+width-223,y+438,entries.size(),6)
		for j in mini(6,entries.size()-6*page):
			var row=entries[page*6+j]
			pair(x,y+242+j*31,row[0],row[1],width)
	else:
		pair(x,y+242,"Ящик",rub(d.cash_kopecks),width)
		pair(x,y+273,"Банк",rub(maxi(0,d.bank-fee)),width)
		if not end:
			var ids=d.ledger.keys()
			ids.reverse()
			var id=0
			for key in ids:
				if typeof(key)==TYPE_INT:
					id=key
					break
			if id:
				var r=d.ledger[id]
				text_at(x,y+311,"Чек №%d    %s    %s"%[id,Stock.NAMES[r.tap],lit(r.volume)],18,Amber,width)
				pair(x,y+340,"Карта" if r.method=="card" else "Получено",rub(r.received),width)
				pair(x,y+368,"Сдача",rub(r.change),width)
				pair(x,y+396,"Итого поступило",rub(r.net),width)
			else:text_at(x,y+330,"Продаж пока нет",17,Soft)
		else:
			text_at(x,y+325,"Продано  "+lit(s.volume),18)
			paragraph(x,y+364,"Включены расходы дня "+rub(fee)+". После подтверждения часы покажут 10:00.",width,Soft)
	button(x,y+438,196,"Свернуть" if expanded else "Детали и журнал","more")
	if end:button(x,y+510,width,"Завершить день     Enter",KEY_ENTER,true,52)
	elif d.liability:button(x,y+492,width,"H    Вернуть долг",KEY_H,true)

func catalog(x,y):
	var p=Catalog.get_profile(g.choice)
	text_at(x,y,"Гость %d из 50"%(g.choice+1),17,Soft)
	if length_of(p.name,22)>w-44:paragraph(x,y+49,p.name,w-44)
	else:text_at(x,y+49,p.name,32,Paper,w-44)
	text_at(x,y+110,Stock.NAMES[p.tap]+"  ·  "+lit(p.volume),22,Amber)
	text_at(x,y+151,"Наличные" if p.money else "Карта",18)
	button(x,y+230,200,"←   Предыдущий",KEY_LEFT)
	button(x+212,y+230,216,"Следующий   →",KEY_RIGHT)
	button(x,y+314,428,"Вызвать гостя   ↵",KEY_ENTER,true,52)
	paragraph(x,y+400,"Вызов откроет магазин или добавит покупателя в очередь.",423,Soft)

func instructions(x,y):
	var rows=[
		["WASD   Мышь","Идти и смотреть"],["O   N","Вход и итог дня"],["G / F6","Вызов. Стрелки ±1/10, Enter"],["Q   /","Подсказка и эта справка"],["E","ПЭТ, кран, крышка, касса, накладная"],["ЛКМ   Shift","Налив и тонкая струя"],["X   Esc","Отмена заказа и выход из режима"],["1–3","Замена сорта или корзина"],["7–9 / F1–F3","Подключить кегу"],["4   5","Кредит и свет до открытия"],["T   P   I   J","Планшет, цены, склад, чек"],["1–7   Enter","Товар и оплата. Цены 1–3, ← →"],["R   M   7–9","Склад. Возврат, размещение, промывка"],["B   F   V","Склад. В банк, размен, из резерва"],["ЛКМ / ПКМ","Принять деньги, добавить / убрать"],["D   Пробел","Попросить доплату, подтвердить"],["0–9   Enter","Терминал. C стереть, Backspace −1"],["H   L   Y","Вернуть сдачу, отказать, штраф"],["Tab   Enter","Фокус и выбор. PgUp / PgDn страницы"],["Пробел","Чек или итог. Раскрыть журнал"]]
	for i in rows.size():
		text_at(x,y+i*29,rows[i][0],16,Amber,131)
		text_at(x+137,y+i*29,rows[i][1],16,Paper,355)

const B=preload("res://scripts/domain/branch.gd")
func option(x,y,label,id):
	button(x,y,w-40,("Подтвердить   " if g.office.confirm==id else "")+label,"@"+id,true,46)

func extra(tab,x,y):
	var d=g.book
	var b=d.branch
	var width=w-40
	pair(x,y,"Свободно в банке",rub(d.bank),width,Green)
	y+=60
	match tab:
		"money":
			pair(x,y,"Ящик",rub(d.cash_kopecks),width)
			pair(x,y+40,"Резерв",rub(d.reserve_funds),width)
			pair(x,y+80,"Кредит",rub(d.debt),width)
			if d.debt:option(x,y+120,"Погасить до открытия","debt")
			pair(x,y+192,"Сюжетный заём",rub(b.loan),width)
			if b.loan:
				pair(x,y+232,"За %d дн. • в день"%b.days,rub(ceili(float(b.loan)/b.days)),width)
				option(x,y+280,"Погасить весь заём","loan")
		"staff":
			text_at(x,y,"Помощник склада",24)
			pair(x,y+50,"Смена %d"%(d.day+int(d.closed)),rub(B.WAGE),width)
			pair(x,y+94,"Зарезервировано",rub(b.reserve),width)
			paragraph(x,y+145,"Принимает поставки, готовит тару и возвращает пустые кеги. После выхода оплачивается вся смена.",width)
			if d.closed:option(x,y+271,"Отменить выход" if b.reserve else "Назначить на смену","staff")
			else:text_at(x,y+271,b.task if b.task else ("Не вышел" if b.staff=="absent" else "Не назначен"),18,Amber)
		"grow":
			text_at(x,y,"Стеллажи   S%d    •    %d мест"%[b.s,Stock.capacity(d)],22)
			button(x,y+54,width,"Склад    •    стеллажи","@page.shelf",true)
			if not d.lamp:option(x,y+136,"Свет до открытия   700 ₽","lamp")
			if not b.holder:option(x,y+210,"Дальше брать ПЭТ   2 500 ₽","holder")
		"shelf":
			text_at(x,y,"У стены склада    •    вид сверху",19)
			rect(x,y+42,width,176,Raised,12)
			text_at(x+181,y+50,"D5   Приёмка",16,Soft)
			text_at(x+184,y+182,"D3   В зал",16,Soft)
			for i in 2:
				var active=i==b.s
				var sy=y+126-i*73
				rect(x+12,sy,140,63,Amber if active else Line)
				text_at(x+23,sy+19,"S%d    %s"%[i+1,"занято" if i<b.s else ("сюда" if active else "позже")],16,Ink if active else Paper)
			text_at(x+188,y+113,"Проход",17,Soft)
			if b.s==2:text_at(x,y+250,"Оба места заняты. Всего 12 мест",20)
			else:
				text_at(x,y+245,"Модуль S%d   •   +%d места   •   %s"%[b.s+1,3+b.s,rub(B.SHELVES[b.s])],20)
				if b.get("rack",0):paragraph(x,y+298,"Уже оплачен. Подойдите к жёлтой метке S%d и нажмите E."%b.rack,width,Green)
				else:option(x,y+294,"Купить стеллаж","s")
			button(x,y+368,width,"Назад","@page.grow")
		"demand":
			text_at(x,y,"Не хватало при заказе",22)
			for i in 3:pair(x,y+60+i*50,Stock.NAMES[i],str(b.miss[i])+" раз",width)
			text_at(x,y+246,"За всё время, до замены сорта",17,Soft)
		"room":
			if b.rejected:text_at(x,y,"Аренда закрыта",21)
			elif g.o:text_at(x,y,"Сначала завершите заказ",20)
			elif not b.k:
				paragraph(x,y,"Сосед • Сдашь комнату за долю? За визит 300 ₽. Но гости на виду, возможны жалобы и штраф.",width)
				option(x,y+126,"Согласиться","agree")
				button(x,y+196,width,"Позже",KEY_ESCAPE)
				option(x,y+260,"Отказаться","decline")
			else:
				pair(x,y,"К%d    •    Визиты"%b.k,"%d / %d"%[b.visits,B.LIMIT[b.k]],width)
				if g.open and not b.ended:option(x,y+58,"Приостановить" if b.active else "Принимать гостей","pause" if b.active else "resume")
				else:text_at(x,y+58,"Доступно с новой смены",18,Soft)
				if b.k<3:option(x,y+147,"До %d визитов   %s"%[B.LIMIT[b.k+1],rub(B.ROOMS[b.k])],"k")
		"case":
			var lack=maxi(0,B.TERMS[0]-d.bank)
			text_at(x,y,"Комната обнаружена",22,Amber)
			if lack:
				var loan=B.total(lack)
				pair(x,y+45,"Дефицит",rub(lack),width)
				pair(x,y+83,"Вернуть за 6 дней",rub(loan),width)
				pair(x,y+120,"В конце дня",rub(ceili(float(loan)/B.DAYS)),width)
			if not lack or not b.loan:option(x,y+180,("Заём + " if lack else "")+"взятка 12 000 ₽","keep")
			option(x,y+254,"Закрыть • штраф 8 000 ₽","shut")
			paragraph(x,y+330,"Нехватка на штраф перейдёт в счета. Это вымышленное событие.",width,Soft)
