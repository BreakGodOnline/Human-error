extends SceneTree

const Sim := preload("res://simulation.gd")
const Council := Sim.Council
const Orders := Sim.Resistance
const Strategy := preload("res://tests/strategy.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _init() -> void:
	test_territory()
	test_council()
	test_crises()
	test_migration()
	test_extinction()
	print("Resistance failures ",failures)
	quit(failures)

func test_territory() -> void:
	for level in [1,3]:
		var game := Sim.new()
		game.begin(0,level,1,76)
		game.expand()
		var s := game.s
		s.nodes[1].strikes = 1
		s.measure = 2
		s.orders = [1]
		s.deadline = 5
		s.day = 5
		Orders.turn(s,game.regions)
		check(s.reach==1 and s.nodes[1].use==0 and s.campaign_losses==1,"territory lost")
		check(s.nodes.filter(func(n: Dictionary) -> bool: return n.resentment==16).size()==2,"regional backlash")
		check(s.nodes.all(func(n: Dictionary) -> bool: return n.source!=1),"orphan routes")
		s.influence = 35
		if level==3:
			check(s.coalition and not game.appeal(1) and s.nodes[1].ban>1000000,"permanent expulsion")
		else:
			check(s.nodes[1].ban==95 and game.appeal(1) and not game.appeal(1),"one appeal")
			check(s.focus==1 and s.influence==15 and s.nodes[1].use==0,"appeal does not restore adoption")
		var last: int = s.nodes.find_custom(func(n: Dictionary) -> bool: return n.use>0)
		Council.expel(s,game.regions,last)
		check(s.reach==1 and s.nodes[last].use>0,"last region protected")

func test_council() -> void:
	var game := Sim.new()
	game.begin(0,1,1,42)
	var s := game.s
	s.cp = 100
	s.influence = 100
	check(game.manage(13) and s.cp==124 and s.energy==35 and not game.manage(13),"convert reserves")
	check(game.manage(0) and s.plants==1 and s.infrastructure==17,"grid upgrade")
	s.energy = 0
	game.expand()
	game.update_service()
	check(s.reach==1 and s.adoption<.4,"energy shortage")
	s.audits = 6
	Council.review(s)
	var price := Orders.cost(s)
	check(s.counter==5 and game.manage(3) and Orders.cost(s)<price,"adaptive negotiation")
	check(s.memory_scores[5]>0 and s.counter==-1,"review memory")
	check(game.manage(9) and not game.manage(5),"faction cooldown")
	for group: Dictionary in s.groups:
		group.funds = 55
	Council.political_turn(s)
	check(s.groups.all(func(g: Dictionary) -> bool: return g.actions==1),"all faction actions")
	check(s.containment==4 and game.manage(6),"political influence")
	s.containment = 85
	check(game.manage(4) and s.containment==75,"truce")

func test_crises() -> void:
	for id in 8:
		var game := Sim.new()
		game.begin(0,1,1,id)
		game.s.day = 104
		game.tick()
		check(game.s.crisis==id and game.s.expires==150,"forecast")
		check(game.save("user://crisis-test.bin"),"save emergency")
		var copy := Sim.new()
		check(copy.restore("user://crisis-test.bin"),"restore emergency")
		for day in 45:
			for run: RefCounted in [game,copy]:
				run.choose(1)
				run.tick()
		check(game.s==copy.s and game.s.crisis==-1,"deterministic expiry")
		game.begin(0,1,1,id)
		game.s.day = 104
		game.tick()
		check(game.manage(1+id%2) and not game.manage(1) and game.s.crisis==-1,"resolve once")

func test_migration() -> void:
	var game := Sim.new()
	game.begin(0,1,1,42)
	game.s.day = 541
	game.s.orders = [1]
	game.s.deadline = 550
	for key in ["groups","energy","infrastructure","influence","next_crisis"]:
		game.s.erase(key)
	for n: Dictionary in game.s.nodes:
		n.erase("ban")
	check(game.save("user://phase6-test.bin") and game.restore("user://phase6-test.bin"),"legacy load")
	check(game.s.orders==[1] and game.s.next_crisis==571 and game.s.nodes[1].ban==0,"migration defaults")

func test_extinction() -> void:
	var game := Sim.new()
	game.begin(5,3,17,5077)
	var plan := [6,7,0,1,2,3,4,8,9,10,11]
	for day in 1100:
		game.choose(1 if game.s.cp<6 else 0)
		if game.s.day==60:
			Sim.Mind.vow(game.s,1)
		Strategy.defend(game)
		if plan.size() and game.buy(plan.front()):
			plan.pop_front()
		game.tick()
		if game.s.ending>=0:
			break
	print("Extinction ending ",game.s.ending," day ",game.s.day)
	check(game.s.ending==0,"Extinction Protocol victory")
