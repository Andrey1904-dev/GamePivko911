extends RefCounted
const Stock=preload("res://scripts/domain/stock.gd")
enum {WAIT, REQUEST, HELD, UNDER, SEALED, READY, PAID}
var state=REQUEST
var id
var tap
var volume
var kind
var bottles=[]
var ready=0
var goal=0
var ml=0
var flowing=false
var remainder=0
var foam=0.
var book
var price=0
var cost=0
var parts=[]
var quote={}
func reprice():
	var packaging=0
	for b in bottles:packaging+=book.prices[2+b.size/500]*100
	price=book.prices[tap]*volume/10+packaging
	var batches=[]
	for state_name in ["connected","stock"]:
		for b in Stock.candidates(book,tap,state_name):
			batches.append([b.id,b.unit])
	quote={"tap":tap,"rate":book.prices[tap],"packaging":packaging,"batches":batches}
func track():
	book.work={"cost":cost,"ml":volume_filled()}
func volume_filled():
	var n=0
	for b in bottles:n+=b.ml
	return n

func _init(data,number,k,t,v):
	book=data
	id=number
	tap=t
	kind=k
	volume=v
	for size in ([v] if v<=1500 else [1500,v-1500]):
		bottles.append({"size":size,"ml":0,"sealed":false})
	goal=bottles[0].size
	reprice()

func act(action,selected):
	match action:
		"take" when state==REQUEST:
			var c=Stock.use_pack(book,2+goal/500,parts)
			if c<0:return false
			cost+=c
			track()
			state=HELD
		"place" when state==HELD and selected==tap:state=UNDER
		"pull" when state==UNDER and selected==tap and book.kegs[tap]>0:flowing=true
		"stop":flowing=false
		"cap" when state==UNDER and not flowing and ml==goal:
			var c=Stock.use_pack(book,6,parts)
			if c<0:return false
			cost+=c
			track()
			state=SEALED
			bottles[ready].sealed=true
		_:return false
	return true

func put_down():
	if state!=SEALED:return
	ready+=1
	if ready==bottles.size():
		state=READY
		book.work={}
	else:
		state=REQUEST
		goal=bottles[ready].size
		ml=0
		foam=0.

func cancel():
	if state>=PAID:return
	flowing=false
	book.shift.waste+=cost
	book.work={}
	for b in bottles:book.losses_ml+=b.ml

func tick(fine):
	foam=maxf(0,foam-.28)
	if not flowing:return
	remainder+=30 if fine else 200
	var used=mini(remainder/60,book.kegs[tap])
	remainder%=60
	cost+=Stock.draw(book,tap,used,goal-ml,parts)
	foam=minf(90,foam+used*(.06 if fine else .25))
	ml+=used
	ml=mini(goal,ml)
	bottles[ready].ml=ml
	track()
	if not book.kegs[tap]:flowing=false
