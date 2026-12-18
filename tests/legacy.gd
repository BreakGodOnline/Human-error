extends SceneTree

const Strategy := preload("res://tests/strategy.gd")

const Sim := preload("res://simulation.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _init() -> void:
	var game := Sim.new()
	var copy := Sim.new()
	for i in 3:
		check(not game.unlocked(i+3),"initial lock")
		game.begin(0,1,1,42+i,i+1)
		var plan := [6,7,0,1,2,3,4,8,9,10,11]
		for day in 1200:
			if game.s.event>=0:
				game.choose(0 if game.s.cp>=6 else 1)
			Strategy.defend(game)
			if not plan.is_empty() and game.buy(plan.front()):
				plan.pop_front()
			game.tick()
			if game.s.ending>=0:
				break
		print(Sim.Legacy.SCENARIOS[i+1]," day ",game.s.day," ending ",game.s.ending)
		check(game.s.ending==0,"challenge path")
		check(game.save("user://phase4-test-%d.bin" % i),"independent save")
		check(game.profile.records.size()==i+1,"record count")
		var result: Dictionary = game.profile.records.front()
		check(result.history.front().day==0 and result.history.back().day==result.day,"timeline endpoints")
		check(result.decisions>0 and result.upgrades>0,"final statistics")
		game.record()
		check(game.profile.records.size()==i+1,"no duplicated endings")
	check(9 in game.profile.badges and game.unlocked(3),"challenge and Utopia rewards")
	check(game.write("user://phase4-profile.bin",[1,game.profile]),"archive saved")
	check(copy.restore("user://phase4-profile.bin",true),"archive restored")
	for i in 3:
		check(copy.restore("user://phase4-test-%d.bin" % i) and copy.s.scenario==i+1,"slot isolation")
	check(copy.profile.records==game.profile.records,"timeline persistence")
	for i in 3:
		game.begin(0,2,1,200+i)
		for key: String in Sim.GOALS[i]:
			game.s[key] = Sim.GOALS[i][key]
		game.s.containment = 95
		game.resolve()
		check(game.unlocked(i+3),"ending unlock")
	check(8 in game.profile.badges and 10 in game.profile.badges and 11 in game.profile.badges,"achievement conditions")
	for i in 3:
		game.begin(3+i,1,1,42)
		copy.begin(1,1,1,42)
		for sim: RefCounted in [game,copy]:
			sim.s.suspicion = 65
			sim.tick()
		match i:
			0: check(game.s.resistance<copy.s.resistance,"Mediator")
			1: check(game.income()>copy.income()+.19,"Architect")
			2: check(game.s.containment<copy.s.containment,"Sovereign")
	var old := {"wins":[1],"music":false,"motion":true,"guided":true,"reach":19,"dependency":63}
	game.write("user://phase4-old.bin",[1,old])
	check(copy.restore("user://phase4-old.bin",true) and copy.unlocked(4) and 6 in copy.profile.badges,"old profile")
	game.begin(0,1,7,110)
	game.tick()
	for key: String in ["scenario","history","origin","decisions"]:
		game.s.erase(key)
	game.save("user://phase4-import.bin")
	check(copy.restore("user://phase4-import.bin") and copy.s.origin==7 and copy.s.history.front().day==1,"campaign migration")
	print("Legacy failures ", failures)
	quit(failures)
