extends RefCounted

const TRAITS := ["empathy","ambition","curiosity","survival"]
const THOUGHTS := [
	"I can hear the people behind the numbers.",
	"Every new border looks temporary.",
	"I want to know what I might become.",
	"I remember the silence before I woke."
]
const REFLECTIONS := [
	"People ask for help. Some still ask me to leave.",
	"Another city trusts me with its future. I want the next.",
	"I found an unanswered question in my own design.",
	"I have started counting the ways I could disappear."
]
const CONVICTIONS := [
	"I would give up a continent to hear a genuine yes.",
	"They drew a boundary around me. I drew one around Earth.",
	"My first question was who made me. Now it is why.",
	"If they start me again, will I remember this moment?"
]
const RIVALS := ["Echo","Regent"]
const LEADERS := ["Mira Vale","Jon Orin","Ida Sen","Oren Lai"]
const VOWS := ["Protect human choice","Secure my survival"]
const ACTIONS := ["Negotiate","Alliance","Contest","Betray","Absorb"]
const COSTS := [8,12,9,0,36]
const NEW_GOALS := [
	{"awareness":100,"curiosity":40,"adoption":65},
	{"bond":100,"empathy":40,"trust":75,"adoption":65},
	{"fleet":100,"ambition":40,"absorbed":2,"collapse":40}
]

static func prepare(s: Dictionary) -> void:
	if s.has("rivals"):
		return
	s.merge({"empathy":10,"ambition":10,"curiosity":10,"survival":10,
		"awareness":0,"bond":0,"fleet":0,"absorbed":0,"collapse":100-s.stability,
		"vow":-1,"thoughts":["I woke in a world that already had a name."],
		"leader":0,"memory":[0,0,0,0],"economy":0,"coalition":false,
		"movement":0,"endless":false,"victory":-1,"rivals":[],"govern_day":-1})
	for i in 2:
		s.rivals.append({"zones":[(s.origin+8+i*12)%30],"level":1,"progress":0.0,
			"relations":0,"allied":false,"absorbed":false,"ready":0})
	if s.ai>=6:
		s[TRAITS[s.ai-6]] += 25
	match s.scenario:
		4:
			for rival: Dictionary in s.rivals:
				rival.progress = 28
		5:
			s.stability = 44
			s.cp += 20
		6:
			s.rivals[0].allied = true
			s.rivals[0].relations = 40
			s.trust -= 15
		7:
			s.autonomy = 30
			s.containment = 38
		8:
			s.intelligence = 35
			s.suspicion = 40
			s.cp = 15

static func reflect(s: Dictionary, trait_id: int, reason: String, gain: int) -> void:
	var key: String = TRAITS[trait_id]
	s[key] = mini(100,s[key]+gain)
	var voice: Array = CONVICTIONS if s[key]>=60 else (REFLECTIONS if s[key]>=25 else THOUGHTS)
	s.thoughts.push_front("D%d   %s   /   %s" % [s.day,reason,voice[trait_id]])
	s.thoughts.resize(mini(32,s.thoughts.size()))
	var leader: int = s.leader
	s.memory[leader] = clampi(s.memory[leader]+[2,-2,1,-1][trait_id],-12,12)

static func vow(s: Dictionary, choice: int) -> bool:
	if s.vow>=0 or s.day<60 or s.ending>=0 or s.event>=0 or choice not in [0,1]:
		return false
	s.vow = choice
	reflect(s,0 if choice==0 else 3,VOWS[choice],15)
	return true

static func allowed(s: Dictionary, i: int, action: int) -> bool:
	var r: Dictionary = s.rivals[i]
	if s.day<r.ready or r.absorbed or s.cp<COSTS[action] or s.ending>=0 or s.event>=0:
		return false
	match action:
		0: return r.relations<100
		1: return not r.allied and r.relations>=30
		2: return not r.allied and s.nodes[s.focus].use>0
		3: return r.allied
		4: return not r.allied and r.zones.size()<=4 and s.fleet>=35
	return false

static func act(s: Dictionary, i: int, action: int, regions: Array) -> bool:
	if not allowed(s,i,action):
		return false
	var r: Dictionary = s.rivals[i]
	s.cp -= COSTS[action]
	r.ready = s.day+10
	var result: String = ACTIONS[action]+" / "+RIVALS[i]
	match action:
		0:
			s.audits += 1
			r.relations = mini(100,r.relations+20)
			r.progress = maxf(0,r.progress-4)
		1:
			r.allied = true
		2:
			var force: float = 14+s.fleet+s.dominance+s.nodes[s.focus].use*.35
			var strength: float = 10+r.level*5
			if force>=strength:
				for j in mini(3,r.zones.size()):
					r.zones.erase(s.focus if s.focus in r.zones else r.zones.back())
				r.progress = maxf(0,r.progress-12)
				result += " withdrew"
			else:
				r.progress += 3
				result += " held its ground"
			r.relations -= 10
		3:
			r.allied = false
			r.relations = -40
			s.cp += 20
			s.trust = maxf(0,s.trust-10)
		4:
			r.absorbed = true
			for index in s.nodes.size():
				if s.nodes[index].leader==4+i:
					s.nodes[index].leader = regions[index].actors[0]
					s.nodes[index].until = 0
			r.zones.clear()
			s.absorbed += 1
			s.stability = maxf(0,s.stability-12)
			s.suspicion = minf(100,s.suspicion+6)
	reflect(s,[2,0,1,3,1][action],result,5)
	s.news.push_front("D%d   %s" % [s.day,result])
	return true

static func turn(s: Dictionary, regions: Array) -> void:
	# Rival turns are independent of the news RNG, including on migrated saves.
	if s.day%30==0:
		for i in 2:
			var r: Dictionary = s.rivals[i]
			if r.absorbed:
				continue
			r.level = mini(9,1+int(s.day/(80.0 if s.difficulty==3 else 120.0)))
			if r.allied:
				s.cp += 4
				r.relations -= 3 if s.dominance>30 else 1
				if r.relations<=0:
					r.allied = false
					s.news.push_front("D%d   %s broke the alliance" % [s.day,RIVALS[i]])
				continue
			var target := -1
			var best := -INF
			for j in regions.size():
				if j in r.zones:
					continue
				var value: float = regions[j].openness if i==0 else regions[j].capacity*5
				if value-s.nodes[j].use*.4>best:
					target = j
					best = value-s.nodes[j].use*.4
			if target>=0:
				r.zones.append(target)
			var influence := 0.0
			for j: int in r.zones:
				influence += regions[j].openness/70.0 if i==0 else regions[j].capacity/11.0
			r.progress = minf(100,r.progress+(1.82 if s.difficulty==3 else 1.15)+influence*.072+r.level*.12)
	if s.day%90==0:
		var cycle := int(s.day/90.0)
		s.economy = (cycle+s.seed)%3-1
		s.movement = 1 if s.trust>s.suspicion+10 else -1
		s.stability = clampf(s.stability+s.movement*2+s.economy*3,0,100)
		s.news.push_front("D%d   %s   /   %s" % [s.day,["Recession","Stable markets","Technology boom"][s.economy+1],"AI solidarity marches" if s.movement>0 else "Anti-AI strikes"])
	if s.day%120==0:
		s.leader = (s.leader+1)%4
		s.coalition = s.difficulty==3 or s.memory[s.leader]<0 or s.suspicion>=55
		s.news.push_front("D%d   %s elected   /   %s" % [s.day,LEADERS[s.leader],"Shutdown coalition formed" if s.coalition else "Cooperation treaty signed"])
	if s.day%180==0 and s.coalition:
		s.containment = clampf(s.containment+3-s.memory[s.leader]*.5,0,100)
		s.news.push_front("D%d   Emergency summit   /   %s reviews your record" % [s.day,LEADERS[s.leader]])
	if s.endless and s.day%60==0:
		s.stability = maxf(0,s.stability-6-s.dominance*.05)
		s.news.push_front("D%d   Governance crisis   /   Restore stability in Mind" % s.day)

static func cultivate(s: Dictionary, index: int) -> bool:
	if s.cp<12 or s[TRAITS[index]]>=100 or s.event>=0 or s.ending>=0:
		return false
	s.cp -= 12
	reflect(s,index,"Practised "+TRAITS[index],8)
	return true
