extends SceneTree

const Strategy := preload("res://tests/strategy.gd")

const Sim := preload("res://simulation.gd")
const PLANS := [[6,7,0,1,2,3,4,8,9,10,11],[12,13,14,15,16,17],[12,13,18,19,20,21,22,23,24,25,26,27,28,29]]

func _init() -> void:
	var game := Sim.new()
	var proactive := "--respond" in OS.get_cmdline_user_args()
	var adaptive := "--adapt" in OS.get_cmdline_user_args()
	var unfinished := 0
	for level in 4:
		for mission in 4:
			for ai in 6:
				var origin := (level*24+mission*6+ai)%30
				var seed_value := 5000+level*24+mission*6+ai
				for goal in 3:
					game.begin(ai,level,origin,seed_value,mission)
					var plan: Array = PLANS[goal].duplicate()
					for day in 1800:
						if game.s.event >= 0:
							game.choose(1 if game.s.cp<6 else 0)
						if adaptive:
							if game.s.day==60:
								Sim.Mind.vow(game.s,1)
							Strategy.defend(game)
						elif proactive and not game.s.orders.is_empty():
							game.respond(game.s.cp>=Sim.Resistance.cost(game.s))
						if plan.size() and game.buy(plan.front()):
							plan.pop_front()
						game.tick()
						if game.s.ending>=0:
							break
					print("RUN,%d,%d,%d,%d,%d,%d,%d,%d" % [level,mission,ai,origin,goal,game.s.ending,game.s.day,game.s.containment])
					if game.s.ending < 0:
						unfinished += 1
	print("Unfinished ",unfinished)
	quit(1 if unfinished else 0)
