extends RefCounted

const NAMES = ["Mara", "Ivo", "Sana"]
const JOBS = ["Salvager", "Technician", "Medic"]
const RANKS = ["Apprentice", "Specialist", "Master"]
const STAGES = ["Outpost", "Hamlet", "Crossroads", "Trading post"]
const BASE = [5, 10, 14]
var state: Dictionary = {
	"wallet": 18,
	"households": 0,
	"local_sales": 0,
	"payroll": 0,
	"previous_rep": 3,
	"till": 40,
	"goods": [3, 1, 1],
	"xp": [0, 0, 0],
	"rep": 3,
	"visitors": 1,
	"sales": 0,
	"income": 0,
	"expenses": 0,
	"days": 0,
	"pending": 0,
	"short": 0
}


func restore(raw):
	if not raw is Dictionary:
		return false
	var clean = state.duplicate(true)
	for key in clean:
		var value = (
			raw.get(key, clean[key])
			if key in ["households", "local_sales", "payroll", "previous_rep"]
			else raw.get(key)
		)
		if clean[key] is Array:
			if not value is Array or value.size() != 3:
				return false
			for i in 3:
				if not valid_count(value[i]):
					return false
				clean[key][i] = int(value[i])
		else:
			if not valid_count(value):
				return false
			clean[key] = int(value)
	if clean.rep > 11 or clean.visitors > 6 or clean.pending > 1:
		return false
	state = clean
	return true


func valid_count(n):
	return typeof(n) in [TYPE_INT, TYPE_FLOAT] and n >= 0 and n <= 1e9 and floor(n) == n


func stage():
	return floori(state.rep / 3.0)


func rank(i):
	return mini(2, floori(state.xp[i] / 4.0))


func open_count():
	return mini(3, 1 + stage())


func price(i, buying):
	var value = BASE[i] + clampi(3 - state.goods[i], -2, 3)
	return value + 3 - rank(i) if buying else value


func trade(stock, i, buying):
	if i < 0 or i >= open_count():
		return false
	var cost = price(i, buying)
	if buying and (state.goods[i] <= 0 or state.wallet < cost):
		return false
	if not buying and (stock[i] <= 0 or state.till < cost):
		return false
	var amount = 1 if buying else -1
	stock[i] += amount
	state.goods[i] -= amount
	state.wallet -= cost * amount
	state.till += cost * amount
	return true


func _local_trade(workers):
	var s = state
	s.payroll = mini(s.till, workers * 3)
	s.till -= s.payroll
	s.households += s.payroll
	s.local_sales = 0
	for offset in workers:
		var i = (s.days + offset) % workers
		var cost = price(i, true)
		if s.households >= cost and s.goods[i] > 0:
			s.goods[i] -= 1
			s.households -= cost
			s.till += cost
			s.local_sales = cost
			s.xp[i] += 1
			break


# One market day per deployment. Craftspeople turn stock into exports for caravans.
func advance(success):
	var s = state
	s.pending = 0
	s.days += 1
	var returning = s.sales >= 2
	s.income = 0
	s.sales = 0
	s.short = 0
	var workers = open_count()
	var arrivals = 1 + stage() + int(success) + int(returning)
	s.visitors = mini(6, arrivals)
	for visitor in s.visitors:
		var sold = false
		for offset in workers:
			var i = (s.days + visitor + offset) % workers
			if s.goods[i] <= 0:
				continue
			s.goods[i] -= 1
			s.income += BASE[i] + 5 + rank(i) * 2
			s.xp[i] += 1
			s.sales += 1
			sold = true
			break
		if not sold:
			s.short += 1
	s.till += s.income
	_local_trade(workers)
	s.expenses = mini(s.till, 5)
	s.till -= s.expenses
	var change = (
		int(success) + int(s.sales >= 2) - int(not success) - int(s.short > 0) - int(s.till < 8)
	)
	var previous = s.rep
	s.rep = clampi(s.rep + change, 0, 11)
	s.previous_rep = previous
	# A subsistence shipment keeps the basic trader available after a collapse.
	if s.goods[0] == 0 and s.till < 8:
		s.goods[0] = 1
