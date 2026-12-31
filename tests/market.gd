extends SceneTree

const Home = preload("res://src/persistence/hideout.gd")


func _initialize():
	var path = OS.get_environment("DEAD_AIR_TEST_DIR").path_join(
		"economy-%d" % Time.get_ticks_usec()
	)
	var home = Home.new(path)
	var m = home.market
	var s = m.state
	var gross = s.wallet + s.till
	assert(home.trade(0, false))
	assert(s.wallet + s.till == gross and s.goods[0] == 4)
	assert(home.trade(0, true))
	assert(s.wallet + s.till == gross and home.stock[0] == 5)
	assert(not home.trade(2, true))
	for day in 5:
		assert(home.deploy(2, false))
		var before = s.till + s.wallet + s.households
		assert(home.resolve(true, [4, 0, 0], true, false))
		assert(s.till + s.wallet + s.households == before + s.income - s.expenses)
		assert(home.resolve(true, [4, 0, 0], true, false))
		assert(home.wins == day + 1)
		for unit in 4:
			assert(home.trade(0, false))
	assert(m.stage() == 3 and m.rank(0) == 2 and m.open_count() == 3)
	assert(s.visitors >= 5 and s.payroll == 9)
	var saved = Home.new(path)
	assert(saved.market.state == s and saved.stock == home.stock)
	for day in 10:
		assert(home.deploy(2, false))
		assert(home.resolve(false, [5, 5, 5], false, false))
	assert(m.stage() == 0 and m.open_count() == 1 and s.short > 0)
	var stock = home.stock[0]
	assert(home.deploy(1, true))
	var abandoned = Home.new(path)
	assert(abandoned.stock[0] == stock - 3 and abandoned.market.state.pending == 0)
	assert(abandoned.market.state.days == 16 and abandoned.wins == 5)
	for day in 4:
		assert(abandoned.deploy(2, false))
		assert(abandoned.resolve(true, [3, 0, 0], true, false))
		for unit in 3:
			assert(abandoned.trade(0, false))
	assert(abandoned.market.stage() >= 1 and abandoned.market.rank(0) == 2)
	print("Currency flow, merchants, growth, shortage, abandonment and recovery OK")
	quit()
