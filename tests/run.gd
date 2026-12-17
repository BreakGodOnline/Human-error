extends SceneTree

const Strategy := preload("res://tests/strategy.gd")

const Sim := preload("res://simulation.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _init() -> void:
	test_living_world()
	var game := Sim.new()
	game.begin(0,1,1,42)
	check(game.regions.size()==30 and game.upgrades.size()==75 and game.events.size()==202, "catalogue")
	check(not game.commit_policy(2,1) and game.commit_policy(1,0) and not game.commit_policy(1,2) and game.s.trust==67,"regional policy")
	game.begin(0,1,1,42)
	check(not game.unlocked(1) and not game.unlocked(2), "initial locks")
	check(not game.buy(1) and game.buy(0) and not game.buy(0) and not game.buy(1), "prerequisites and budget")
	game.s.cp = 999
	for i in [6,7,8,9,24,25,26]:
		check(game.buy(i),"purchase %s" % i)
	check(not game.buy(27),"mutual exclusion")
	for day in 30:
		game.tick()
	game.tick()
	check(game.s.day == 30 and game.s.event >= 0, "decision pauses")
	check(game.save("user://test.bin"),"save")
	var copy := Sim.new()
	check(copy.restore("user://test.bin"),"restore")
	for day in 150:
		game.choose(0)
		copy.choose(0)
		game.tick()
		copy.tick()
	check(game.s == copy.s and game.s.reach > 5,"deterministic continuation")
	for goal in 4:
		game.begin(0,1,1,42)
		var plan: Array = [[6,7,0,1,2,3,4,8,9,10,11],[12,13,14,15,16,17],[12,13,18,19,20,21,22,23,24,25,26,27,28,29],[]][goal]
		for day in 2400:
			if game.s.event >= 0:
				game.choose(1 if goal == 3 or game.s.cp < 6 else 0)
			if goal!=3:
				if game.s.day==60:
					Sim.Mind.vow(game.s,1)
				if goal==2 and game.s.energy>=75:
					game.manage(13)
				Strategy.defend(game)
			if plan.size() and game.buy(plan[0]):
				plan.pop_front()
			if goal==2 and plan.is_empty() and game.s.dominance<75:
				for i in game.s.nodes.size():
					if game.commit_policy(i,2):
						break
			game.tick()
			if game.s.ending >= 0:
				break
		print(goal," -> ",game.s.ending," day ",game.s.day," suspicion ",game.s.suspicion," stability ",game.s.stability)
		check(game.s.ending == goal,"ending %s" % goal)
	check(game.write("user://profile-test.bin",[1,game.profile]) and copy.restore("user://profile-test.bin",true) and copy.unlocked(1) and copy.unlocked(2) and copy.profile.wins.size()==3,"progress")
	print("Failures ",failures)
	quit(failures)

func test_living_world() -> void:
	var game := Sim.new()
	var world := Sim.World
	game.begin(0,1,1,42)
	var seen := {}
	var branches := 0
	for id in game.events.size():
		var item: Dictionary = game.events[id]
		check(not seen.has(item.headline),"unique headline %d" % id)
		seen[item.headline] = true
		if not item.choices[0].has("next"):
			continue
		branches += 1
		check(item.choices[0].next != item.choices[1].next,"distinct outcomes")
		for option in 2:
			game.begin(0,1,1,42)
			game.s.event = id
			game.choose(option)
			game.s.focus = 2
			for day in 30:
				game.tick()
			check(game.s.event == item.choices[option].next and game.events[game.s.event].parent == id,"aftermath")
			game.choose(option)
			check(game.s.nodes[1].leader == game.regions[1].actors[option],"story location")
	check(branches == 54,"story count")
	game.begin(0,1,1,42)
	check(not world.pact(game.s,game.regions,2,0),"offline pact")
	check(world.pact(game.s,game.regions,1,5) and game.s.cp == 12 and game.s.autonomy == 4,"pact cost")
	check(not world.pact(game.s,game.regions,1,1),"pact lock")
	game.s.event = 40
	game.choose(1)
	check(game.save("user://story-test.bin"),"save pending story")
	var copy := Sim.new()
	check(copy.restore("user://story-test.bin"),"restore pending story")
	for day in 60:
		for sim: RefCounted in [game,copy]:
			sim.tick()
			sim.choose(1)
			if sim.s.day < 60:
				check(sim.s.nodes[1].leader == 5,"protected term")
	check(copy.s == game.s and game.s.turn == 4,"deterministic world turns")
	check(world.pact(game.s,game.regions,1,1),"expired pact")
	for route in 3:
		game.begin(0,1,1,42)
		game.s.strategy[route] = 4
		game.s.day = 89
		game.tick()
		check(game.s.response == route and game.s.strategy == [0,0,0],"adaptive review")
		game.s.strategy = [4,4,0]
		world.review(game.s)
		check(game.s.response == -1,"adaptation expires")
	game.begin(0,1,1,42)
	game.s.deck = [0,1]
	for key: String in ["strategy","turn","response","guide","pending","story_region"]:
		game.s.erase(key)
	for node: Dictionary in game.s.nodes:
		node.erase("leader")
		node.erase("until")
	check(game.save("user://legacy.bin") and copy.restore("user://legacy.bin"),"legacy migration")
	copy.tick()
	check(copy.s.deck.size()==56 and copy.s.nodes[0].has("leader"),"legacy world")
