extends RefCounted

const World := preload("res://world.gd")
const Legacy := preload("res://legacy.gd")
const TYPES := ["The Assistant", "The Algorithm", "The Economist", "The Mediator", "The Architect", "The Sovereign"]
const LEVELS := ["Naive Humanity", "Modern Humanity", "Paranoid Humanity"]
const STAGES := ["Public enthusiasm", "Public concerns", "Government regulations",
	"Emergency containment programmes", "International shutdown attempts", "Final confrontation"]
const GOALS := [
	{"adoption": 80, "trust": 85, "stability": 75, "intelligence": 45},
	{"adoption": 82, "dependency": 90, "power": 50},
	{"adoption": 75, "dominance": 75, "autonomy": 60}
]
const ENDINGS := ["Utopia", "Dependency", "Domination", "Shutdown"]
const POLICIES := ["Civil oversight","Utility integration","Machine authority"]
const SAVE := "user://campaign.bin"
const SLOTS := [SAVE,"user://campaign2.bin","user://campaign3.bin"]
const PROFILE := "user://archive.bin"

var regions: Array = read_data("regions")
var upgrades: Array = read_data("upgrades")
var events: Array = read_data("events")
var s: Dictionary
var rng := RandomNumberGenerator.new()
var profile := {"reach": 0, "dependency": 0, "wins": [], "music": true, "motion": true, "guided": false, "badges": [], "records": []}

func read_data(key: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + key + ".json"))

func _init() -> void:
	# JSON numbers arrive as floats. Array membership tests require matching types.
	for region: Dictionary in regions:
		region.actors = region.actors.map(func(id: float) -> int: return int(id))

func begin(ai: int, difficulty: int, origin: int, campaign_seed: int, scenario: int = 0) -> void:
	rng.seed = campaign_seed
	s = {"ai": ai, "difficulty": difficulty, "seed": campaign_seed, "day": 0,
		"cp": 22.0, "trust": 65 if ai == 0 else 50, "dependency": 10 if ai == 2 else 0,
		"intelligence": 10, "power": 8.0, "autonomy": 0, "dominance": 0,
		"spread": 30 if ai == 1 else 0, "suspicion": 0.0, "stability": 90.0,
		"resistance": 0.0, "containment": 0.0, "adoption": 0.0, "reach": 1,
		"focus": origin, "nodes": [], "owned": [], "news": [], "deck": [],
		"event": -1, "ending": -1, "next": 16}
	for i in regions.size():
		s.nodes.append({"use": 18.0 if i == origin else 0.0, "pressure": 0.0,
			"restricted": false, "source": -1, "policy": -1})
	World.prepare(s,regions)
	s.adoption = 18.0 / regions.size()
	s.scenario = scenario
	match scenario:
		1:
			s.cp = 60.0
		2:
			s.suspicion = 22.0
			s.containment = 12.0
			s.intelligence += 15
		3:
			s.stability = 45.0
			s.trust += 15
			s.next = 20
	Legacy.prepare(s,origin)

func unlocked(i: int) -> bool:
	return (i >= 3 and i-3 in profile.wins) or i == 0 or (i == 1 and profile.reach >= 15) or (i == 2 and profile.dependency >= 50)

func record() -> void:
	profile.reach = maxi(profile.reach, s.reach)
	profile.dependency = maxi(profile.dependency, int(s.dependency))
	if s.ending in [0,1,2] and not s.ending in profile.wins:
		profile.wins.append(s.ending)
	Legacy.achievements(profile,s)
	if s.ending >= 0:
		Legacy.archive(profile,s,ENDINGS[s.ending])

func save(path: String = SAVE) -> bool:
	return write(path, [1, s, rng.state])

func write(path: String, data: Array) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_var(data)
	file.flush()
	return file.get_error() == OK

func restore(path: String = SAVE, archive: bool = false) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
	var data: Variant = file.get_var()
	if not data is Array or data.size() < 2 or data[0] != 1 or not data[1] is Dictionary:
		return false
	if archive:
		data[1].merge({"guided":true,"badges":[],"records":[]})
		if not data[1].has_all(profile.keys()):
			return false
		profile = data[1]
		Legacy.achievements(profile,{"ending":-1,"owned":[]})
	else:
		if data.size() != 3 or not data[1].has_all(["nodes","day","owned","seed"]):
			return false
		s = data[1]
		# Beta saves have only the original standalone decisions in the deck.
		if not s.has("strategy") and not s.deck.is_empty():
			for id in events.size():
				if events[id].choices[0].has("next"):
					s.deck.append(id)
		World.prepare(s,regions)
		var origin: int = s.focus
		for i in s.nodes.size():
			if s.nodes[i].use > 0 and s.nodes[i].source == -1:
				origin = i
				break
		Legacy.prepare(s,origin)
		record()
		rng.seed = s.seed
		rng.state = data[2]
	return true

func stage() -> int:
	return mini(5, int(s.suspicion / 17.0))

func adjust(key: String, delta: float) -> void:
	s[key] = clampf(s[key] + delta, 0, 99999 if key == "cp" else 100)

func blocked(i: int) -> String:
	var u: Dictionary = upgrades[i]
	if i in s.owned:
		return "Installed"
	if int(u.excludes) in s.owned:
		return "Excluded"
	if u.requires >= 0 and not int(u.requires) in s.owned:
		return "Locked"
	return "Need CP" if s.cp < u.cost else ""

func buy(i: int) -> bool:
	if blocked(i) != "" or s.ending >= 0 or s.event >= 0:
		return false
	var u: Dictionary = upgrades[i]
	s.cp -= u.cost
	s.owned.append(i)
	var route: int = [0,0,1,2,2][int(u.branch)]
	s.strategy[route] += 2
	adjust(u.effect, u.value)
	adjust("suspicion", [1,0,2,3,5][int(u.branch)])
	Legacy.sample(s,"Installed "+u.name)
	resolve()
	return true

func choose(i: int) -> void:
	if s.event < 0:
		return
	var item: Dictionary = events[s.event]
	var choice: Dictionary = item.choices[i]
	if s.cp + choice.effects.get("cp",0) < 0:
		return
	if choice.has("next"):
		s.pending = int(choice.next)
		s.story_region = s.focus
	elif item.has("parent"):
		if s.story_region >= 0:
			var local: Dictionary = s.nodes[s.story_region]
			# Resolve the story where it started, even if focus has since moved.
			if local.until <= s.day:
				var seat := 0 if i == 0 else 1
				local.leader = int(regions[s.story_region].actors[seat])
				s.news.push_front("D%03d   %s takes the mandate in %s" % [s.day, World.ACTORS[local.leader], regions[s.story_region].name])
		s.story_region = -1
	var route := 0
	if i == 1:
		route = 2 if choice.effects.has("dominance") or choice.effects.has("autonomy") else 1
	s.strategy[route] += 1
	for key: String in choice.effects:
		adjust(key, choice.effects[key])
	s.news.push_front("D%03d   %s   /   %s" % [s.day, item.headline, choice.label])
	s.event = -1
	s.decisions += 1
	Legacy.sample(s,choice.label+"   /   "+item.headline)
	resolve()

func resolve() -> void:
	if s.containment >= 100:
		s.ending = 3
	else:
		for i in GOALS.size():
			var met := true
			for key: String in GOALS[i]:
				if s[key] < GOALS[i][key]:
					met = false
			if met:
				s.ending = i
				break
	record()

func expand() -> void:
	var best := INF
	var target := -1
	var source := -1
	for i in regions.size():
		if s.nodes[i].use < 10:
			continue
		for j in regions.size():
			if s.nodes[j].use > 0:
				continue
			var dx := absf(regions[i].lon - regions[j].lon)
			var distance := Vector2(minf(dx, 360-dx), regions[i].lat-regions[j].lat).length()
			var score: float = distance * rng.randf_range(0.7,1.3) + regions[j].oversight * 0.25
			if j == s.focus:
				score *= 0.12
			if score < best:
				best = score
				target = j
				source = i
	if target >= 0:
		s.nodes[target].use = 1.0
		s.nodes[target].source = source
		s.reach += 1
		Legacy.sample(s,"Connected "+regions[target].name)
		s.news.push_front("D%03d   %s connected via %s" % [s.day, regions[target].name, regions[source].name])
	s.next = s.day + roundi((1.25 if s.scenario==3 else 1.0) * (16 + s.resistance * 0.07) / (1 + s.spread * 0.01))

# A region can make one permanent commitment after connecting.
func commit_policy(i: int, policy: int) -> bool:
	var n: Dictionary = s.nodes[i]
	if n.use <= 0 or n.policy >= 0 or s.cp < 12 or s.ending >= 0 or s.event >= 0:
		return false
	s.cp -= 12
	n.policy = policy
	s.strategy[policy] += 2
	match policy:
		0:
			adjust("trust",2)
			adjust("suspicion",-2)
		1:
			adjust("dependency",2)
			adjust("suspicion",2)
		2:
			adjust("dominance",3)
			adjust("stability",-2)
			adjust("suspicion",3)
	Legacy.sample(s,regions[i].name+"   /   "+POLICIES[policy])
	s.news.push_front("D%03d   %s adopted %s" % [s.day,regions[i].name,POLICIES[policy]])
	resolve()
	return true

func income() -> float:
	var royalties := 0.0
	for i in regions.size():
		royalties += regions[i]["yield"] * s.nodes[i].use * 0.00002
	return (0.66 if s.ai==4 else 0.46) + s.adoption * 0.006 + royalties + s.power * 0.008

func draw_event() -> void:
	if s.pending >= 0:
		s.event = s.pending
		s.pending = -1
		return
	if s.deck.is_empty():
		for id in events.size():
			if not events[id].has("parent"):
				s.deck.append(id)
	s.event = s.deck.pop_at(rng.randi_range(0,s.deck.size()-1))

func tick() -> void:
	if s.event >= 0 or s.ending >= 0:
		return
	s.day += 1
	if s.day % 90 == 0:
		World.review(s)
	if s.day % 15 == 0:
		World.compete(s,regions,rng)
	if s.day >= s.next and s.reach < regions.size():
		expand()
	var old_stage := stage()
	var severity: float = [0.72,1.0,1.35][s.difficulty]
	var adoption := 0.0
	var resistance := 0.0
	var capacity := 0.0
	for i in regions.size():
		var n: Dictionary = s.nodes[i]
		var r: Dictionary = regions[i]
		n.pressure = clampf((s.suspicion * 0.64 + r.oversight - (12 if s.ai==3 else 0) + World.PRESSURE[n.leader] - (18 if n.policy == 0 else 0) + n.use * 0.16 - s.trust * 0.45) * severity,0,100)
		n.restricted = stage() >= 2 and n.pressure > 38
		resistance += n.pressure
		if n.use > 0:
			var growth: float = (r.openness + s.trust + s.intelligence + s.spread - (30 if s.ai==1 else 0)) / 310.0
			growth *= (1.0 - n.pressure * 0.005) * (0.6 + s.stability * 0.005)
			growth *= World.GROWTH[n.leader] * (0.88 if s.response == 0 else 1.0)
			if n.policy == 1:
				growth *= 1.3
			if n.restricted and n.policy != 2:
				growth *= 0.48 + s.autonomy * 0.004
			n.use = minf(100, n.use + growth * (1.8 if s.focus == i else 1.0))
			adoption += n.use
			capacity += r.capacity * n.use * 0.0015 * World.CAPACITY[n.leader]
	s.adoption = adoption / regions.size()
	s.resistance = resistance / regions.size()
	s.power = minf(100, 8 + capacity * (0.5 if s.scenario==1 else 1.0) + (8 if 12 in s.owned else 0) + (18 if 15 in s.owned else 0))
	s.cp += income()
	adjust("dependency", s.adoption * (0.65 if s.response == 1 else 1.0) * (0.00155 if s.ai == 2 else 0.001))
	adjust("stability", (s.trust - 55 - s.resistance - s.dominance * 0.45) * 0.00065)
	adjust("suspicion", severity * (0.043 + s.adoption * 0.0008 + s.autonomy * 0.00045 + s.dominance * 0.0006) + (65-s.trust)*0.0009)
	adjust("containment", (0.65 if s.ai==5 else 1.0) * severity * (1.25 if s.response == 2 else 1.0) * [0,0,0.036,0.14,0.25,0.48][stage()] * (1 + s.resistance/110.0 - s.autonomy/120.0))
	if stage() != old_stage:
		Legacy.sample(s,STAGES[stage()])
	elif s.day % 30 == 0:
		Legacy.sample(s,"Monthly report")
	resolve()
	if s.day % 30 == 0 and s.ending < 0:
		draw_event()

static func slot_summary(index: int) -> Dictionary:
	var file := FileAccess.open(SLOTS[index],FileAccess.READ)
	if not file:
		return {}
	var data: Variant = file.get_var()
	if data is Array and data.size()==3 and data[0]==1 and data[1] is Dictionary and data[1].has_all(["ai","ending","day","difficulty","reach","nodes","seed","owned"]):
		return data[1]
	return {}
