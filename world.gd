extends RefCounted

# Each region hosts one member of each pair. One holds the local mandate.
const ACTORS := ["Civic Union", "State Compact", "Lumen", "Foundry", "Echo", "Regent"]
const ROLES := ["Government", "Corporation", "Rival AI"]
const EFFECTS := [
	"Public hearings reduce pressure by 12",
	"Licensing raises pressure by 14",
	"Cloud leases increase capacity by 35%",
	"Factory networks accelerate growth by 25%",
	"Competing services slow growth by 25%",
	"Compute rivalry cuts capacity by 30%"
]
const STRATEGIES := ["Public trust", "Dependency", "Authority"]
const RESPONSES := [
	"Independent reviews slow adoption by 12%",
	"Public alternatives cut dependency growth by 35%",
	"Joint oversight accelerates containment by 25%"
]
# Signing a restrictive mandate can still buy a useful concession.
const CONCESSIONS := [{}, {"containment":-4}, {}, {}, {"trust":3}, {"autonomy":4,"suspicion":3}]
const PRESSURE := [-12,14,0,0,0,0]
const CAPACITY := [1.0,1.0,1.35,1.0,1.0,0.7]
const GROWTH := [1.0,1.0,1.0,1.25,0.75,1.0]
const PACT_COST := 10
const TERM := 60

static func prepare(s: Dictionary, regions: Array) -> void:
	s.merge({"response":-1, "strategy":[0,0,0], "pending":-1, "story_region":-1,
		"guide":-1, "turn":0})
	for i in regions.size():
		s.nodes[i].merge({"leader":int(regions[i].actors[i%3]), "until":0})

static func count(s: Dictionary, actor: int) -> int:
	var total := 0
	for n: Dictionary in s.nodes:
		if n.leader == actor:
			total += 1
	return total

static func pact(s: Dictionary, regions: Array, index: int, actor: int) -> bool:
	var node: Dictionary = s.nodes[index]
	if actor >= 4 and s.rivals[actor-4].absorbed:
		return false
	if s.cp < PACT_COST or node.use <= 0 or node.until > s.day or not actor in regions[index].actors:
		return false
	if s.ending >= 0 or s.event >= 0:
		return false
	s.cp -= PACT_COST
	for key: String in CONCESSIONS[actor]:
		s[key] = clampf(s[key] + CONCESSIONS[actor][key],0,100)
	node.leader = actor
	node.until = s.day + TERM
	s.news.push_front("D%03d   %s secured a %d-day pact with %s" % [s.day,regions[index].name,TERM,ACTORS[actor]])
	return true

static func review(s: Dictionary) -> void:
	var peak: int = s.strategy.max()
	var winner: int = s.strategy.find(peak)
	# Ties and sparse evidence let a player change course or escape scrutiny.
	s.response = winner if peak >= 3 and s.strategy.count(peak) == 1 else -1
	s.news.push_front("D%03d   %s" % [s.day,RESPONSES[s.response] if s.response>=0 else "No clear strategy detected. Special measures lifted."])
	s.strategy = [0,0,0]

static func compete(s: Dictionary, regions: Array, rng: RandomNumberGenerator) -> void:
	# Governments target pressure, firms productive markets, rivals established networks.
	var actor: int = s.turn % ACTORS.size()
	s.turn += 1
	if actor>=4 and s.rivals[actor-4].absorbed:
		return
	var best := -INF
	var target := -1
	for i in regions.size():
		var node: Dictionary = s.nodes[i]
		var r: Dictionary = regions[i]
		if node.until > s.day or actor == node.leader or not actor in r.actors:
			continue
		var score: float = rng.randf_range(0,16)
		match actor:
			0: score += node.pressure
			1: score += node.use * 0.4 + r.oversight
			2: score += r.capacity * 2 + node.use * 0.3
			3: score += r.openness * 0.5 + node.use * 0.2
			4: score += node.use
			5: score += node.use * r.capacity * 0.08
		if score > best:
			best = score
			target = i
	if target >= 0:
		var node: Dictionary = s.nodes[target]
		s.news.push_front("D%03d   %s displaced %s in %s" % [s.day,ACTORS[actor],ACTORS[node.leader],regions[target].name])
		node.leader = actor
