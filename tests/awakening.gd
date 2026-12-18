extends SceneTree

const Strategy := preload("res://tests/strategy.gd")

const Sim := preload("res://simulation.gd")
const Mind := Sim.Mind
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _init() -> void:
	test_diplomacy()
	test_resistance()
	test_paranoid_domination()
	var game := Sim.new()
	for route in 3:
		game = Sim.new()
		game.begin(0,1,1,42)
		var plan := range(30+route*15,45+route*15)
		if route==2:
			plan = [12,13,14,15]+plan
		for day in 1400:
			if game.s.event>=0:
				game.choose(1 if game.s.cp<6 else 0)
			if game.s.day==60:
				Mind.vow(game.s,1 if route==2 else 0)
			if route==2 and game.s.energy>=75:
				game.manage(13)
			Strategy.defend(game)
			if route==2 and game.s.fleet>=35:
				for id in 2:
					var r: Dictionary = game.s.rivals[id]
					if not r.absorbed:
						Mind.act(game.s,id,4 if r.zones.size()<=4 else 2,game.regions)
						break
			if plan.size() and game.upgrades[plan[0]].has("trait") and game.s[game.upgrades[plan[0]].trait]<game.upgrades[plan[0]].minimum:
				Mind.cultivate(game.s,Mind.TRAITS.find(game.upgrades[plan[0]].trait))
			if plan.size() and game.buy(plan[0]):
				plan.pop_front()
			if route==2 and plan.is_empty() and game.s.stability>60:
				for index in game.s.nodes.size():
					if game.commit_policy(index,2):
						break
			game.tick()
			if game.s.ending>=0:
				break
		print("Route ",route," result ",game.s.ending," day ",game.s.day," stability ",game.s.stability," absorbed ",game.s.absorbed," remaining ",plan)
		check(game.s.ending==4+route,"new ending")
		if game.s.ending==4+route:
			check(game.unlocked([8,6,7][route]) and 12+route in game.profile.badges,"new unlock and badge")
			if route==2:
				check(Sim.World.count(game.s,4)+Sim.World.count(game.s,5)==0,"absorbed mandates")
			var count: int = game.profile.records.size()
			check(game.continue_world(),"continue")
			for day in 100:
				if game.s.event>=0:
					game.choose(0 if game.s.cp>=6 else 1)
				game.govern()
				game.tick()
			check(game.s.ending==-1 and game.profile.records.size()==count,"endless governance")
	print("Awakening failures ",failures)
	quit(failures)

func test_diplomacy() -> void:
	var game := Sim.new()
	game.begin(0,1,1,99)
	check(game.events.size()==202 and game.upgrades.size()==75 and Sim.TYPES.size()==10 and Sim.Legacy.SCENARIOS.size()==9,"catalogue")
	game.s.cp = 400
	for turn in 3:
		check(Mind.act(game.s,0,1 if turn==2 else 0,game.regions),"negotiate then ally")
		check(not Mind.act(game.s,0,0,game.regions),"cooldown")
		for day in 10:
			game.tick()
	check(game.s.rivals[0].allied and game.s.rivals[0].progress==0 and game.s.rivals[1].progress>0,"independent expansion")
	game.choose(0)
	check(Mind.act(game.s,0,3,game.regions) and not game.s.rivals[0].allied,"betrayal")
	for day in 30:
		game.tick()
	game.choose(0)
	check(Mind.vow(game.s,0) and not Mind.vow(game.s,1),"irreversible promise")
	var copy := Sim.new()
	check(game.save("user://mind-test.bin") and copy.restore("user://mind-test.bin"),"save diplomacy")
	for day in 430:
		for sim: RefCounted in [game,copy]:
			sim.choose(0)
			sim.tick()
	check(game.s==copy.s and game.s.leader==0 and game.s.memory[0]!=0,"elections and deterministic recall")
	game.s.rivals[1].progress = 100
	game.resolve()
	check(game.s.ending==7 and not game.continue_world(),"rival victory")
	for scenario in range(4,9):
		game.begin(0,1,1,42,scenario)
		game.tick()
		check(game.s.scenario==scenario,"challenge")
	for i in 4:
		game.begin(i+6,1,1,42)
		check(game.s[Mind.TRAITS[i]]==35,"personality bonus")
	game.begin(0,1,1,42)
	game.s.cp = 500
	for id in range(30,75):
		var upgrade: Dictionary = game.upgrades[id]
		if upgrade.has("trait"):
			game.s.owned = [int(upgrade.requires)]
			game.s[upgrade.trait] = upgrade.minimum-1
			check(not game.buy(id),"trait requirement")
			check(Mind.cultivate(game.s,Mind.TRAITS.find(upgrade.trait)) and game.buy(id),"trained purchase")
	game.begin(0,1,1,42)
	game.s.day = 65
	game.s.deck = [1,2]
	for key: String in ["rivals","empathy","thoughts","endless","awareness"]:
		game.s.erase(key)
	check(game.save("user://earlier-save.bin") and copy.restore("user://earlier-save.bin"),"old slot")
	check(copy.s.rivals.size()==2 and copy.s.day==65 and copy.s.deck.size()==32,"old deck updated")

func test_resistance() -> void:
	var game := Sim.new()
	var copy := Sim.new()
	for measure in 3:
		game.begin(0,1,1,99)
		var s := game.s
		s.day = 78
		s.suspicion = measure*40
		s.next = 160
		Sim.Resistance.turn(s,game.regions)
		check(s.orders==[1] and s.measure==measure and s.deadline==90,"order warning")
		check(game.save("user://orders-test.bin") and copy.restore("user://orders-test.bin"),"pending order")
		for day in 12:
			game.tick()
			copy.tick()
		check(game.s==copy.s and s.nodes[1].closed==90+Sim.Resistance.DURATION[measure],"enforcement date")
		check(s.ignored==1 and s.containment>=4 and not game.respond(false),"expired warning")
		check(is_equal_approx(s.adoption,s.nodes[1].use/60.0 if measure==0 else 0.0),"active service")
		game.expand()
		check(s.reach==1,"isolated regions cannot expand")
		while s.day<s.nodes[1].closed:
			if s.event>=0:
				game.choose(1)
			game.tick()
		check(s.adoption>0 and s.power>8,"recovery")
	game.begin(0,1,1,99)
	game.s.nodes[1].until = 100
	Sim.Resistance.announce(game.s,game.regions)
	check(game.s.orders.is_empty(),"protected mandate")
	game.s.nodes[1].until = 0
	Sim.Resistance.announce(game.s,game.regions)
	game.s.cp = 0
	check(not game.respond(true) and game.respond(false) and not game.respond(false),"single response")
	check(game.s.nodes[1].use==3 and game.s.containment==5,"voluntary withdrawal")
	game.s.suspicion = 90
	game.s.cp = 50
	Sim.Resistance.announce(game.s,game.regions)
	var price := Sim.Resistance.cost(game.s)
	check(game.respond(true) and game.s.cp==50-price and game.s.next==21,"audit price")
	check(game.s.adoption==0 and game.s.nodes[1].closed==36,"coalition enforces partial blackout")

func test_paranoid_domination() -> void:
	# Expand infrastructure and convert surplus energy before claiming authority.
	var game := Sim.new()
	game.begin(5,2,1,44)
	var plan := [12,13,14,15,18,19,20,21,22,23,24,25,26,27,28,29]
	for day in 1000:
		if game.s.event>=0:
			game.choose(1 if game.s.cp<6 else 0)
		if game.s.day==60:
			Mind.vow(game.s,1)
		if game.s.energy>=75:
			game.manage(13)
		Strategy.defend(game)
		if plan.size() and game.buy(plan.front()):
			plan.pop_front()
		if plan.is_empty() and game.s.dominance<75:
			for i in game.s.nodes.size():
				if game.commit_policy(i,2):
					break
		game.tick()
		if game.s.ending>=0:
			break
	print("Hard Domination day ",game.s.day," containment ",game.s.containment)
	check(game.s.ending==2,"defensive Hard Domination")
