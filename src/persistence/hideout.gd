extends ProfileStore

const KIT_NAMES = ["Arctic Warfare", "Rook-9", "Vesper P9"]
const COST = [5, 3, 0]
const GOODS = ["Scrap", "Circuits", "Medicine"]
var market = preload("res://src/persistence/market.gd").new()
var stock := [5, 2, 1]
var pack := 0
var raids := 0
var wins := 0
var kit := 2
var packed_med := false
var settled := false


func _init(folder: String):
	super(folder)
	_load_file("hideout.json", _parse_home)
	if market.state.pending and not read_only:
		resolve(false, [0, 0, 0], false, false)


func _parse_home(text: String):
	var data = JSON.parse_string(text)
	if (
		not data is Dictionary
		or data.get("version") != 1
		or not data.get("stock") is Array
		or data.stock.size() != 3
	):
		return false
	for n in data.stock + [data.get("pack"), data.get("raids"), data.get("wins")]:
		if typeof(n) not in [TYPE_INT, TYPE_FLOAT] or n < 0 or n > 1e9 or n != floor(n):
			return false
	if data.pack > 3 or data.wins > data.raids:
		return false
	if data.has("market") and not market.restore(data.market):
		return false
	stock = data.stock.map(func(n): return int(n))
	pack = int(data.pack)
	raids = int(data.raids)
	wins = int(data.wins)
	return true


func _commit(goods: Array, level: int, runs: int, successes: int):
	var record = {
		"market": market.state,
		"version": 1,
		"stock": goods,
		"pack": level,
		"raids": runs,
		"wins": successes
	}
	if not _write("hideout.json", JSON.stringify(record)):
		return false
	stock = goods
	pack = level
	raids = runs
	wins = successes
	return true


func upgrade():
	if pack >= 3 or stock[1] < pack + 2:
		return false
	var goods = stock.duplicate()
	goods[1] -= pack + 2
	return _commit(goods, pack + 1, raids, wins)


func deploy(choice: int, bring_med: bool):
	if choice not in [0, 1, 2] or stock[0] < COST[choice] or (bring_med and stock[2] < 1):
		return false
	var goods = stock.duplicate()
	goods[0] -= COST[choice]
	goods[2] -= int(bring_med)
	if read_only or market.state.pending:
		return false
	market.state.pending = 1
	if not _commit(goods, pack, raids + 1, wins):
		market.state.pending = 0
		return false
	kit = choice
	packed_med = bring_med
	settled = false
	return true


func resolve(success: bool, cargo: Array, returned: bool, unused_med: bool):
	if settled:
		return true
	if not market.state.pending:
		return false
	var goods = stock.duplicate()
	if success:
		for i in 3:
			goods[i] += cargo[i]
		if returned:
			goods[0] += COST[kit]
		goods[2] += int(unused_med)
	var before = market.state.duplicate(true)
	market.advance(success)
	settled = _commit(goods, pack, raids, wins + int(success))
	if not settled:
		market.state = before
	return settled


func trade(i: int, buying: bool):
	var before = market.state.duplicate(true)
	var goods = stock.duplicate()
	if not market.trade(goods, i, buying):
		return false
	if _commit(goods, pack, raids, wins):
		return true
	market.state = before
	return false
