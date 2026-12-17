extends RefCounted

# Persistent countermeasures and political turns use no draws from the event deck.
const STANCES := ["Supportive","Cooperative","Suspicious","Restricted","Hostile","Disconnected"]
const COUNTERS := ["Border controls","Public inquiry","Human-only industries","Compute closures","Defence coalition","Treaty fatigue"]
const EFFECTS := ["Links take 7 extra days","Trust falls every 15 days","Dependency growth halved","Regional compute down 30%","Containment gains 0.065 daily","Audits cost 8 more CP"]
const GROUPS := ["Human Preservation Council","Global Technology Alliance","Digital Freedom Movement","The Ascension Society"]
const LEADERS := ["Sena Voss","Kian Rhee","Lea Mir","Sol Arden"]
const MANDATES := ["Shutdown vote    +4 containment","Grid grant    +24 energy, +3 infrastructure","Civil review    −6 dominance, +3 trust","Mass adoption    +8 use, +4 suspicion"]
const CRISES := ["Market collapse","Energy shortage","International conflict","Internet fragmentation","Mass unemployment","Rival AI rebellion","Anti-AI revolution","Emergency world government"]
const IMPACT := ["Compute income falls by 35%","Extra energy drain of 1 per day","Stability falls by 0.22 daily","New links are suspended","Trust falls by 0.2 daily","Independent rivals gain 0.25% daily","Pressure rises by 25 in all regions","Containment gains 0.18 daily"]
const MISS := ["−8 stability","−20 energy","−5 trust","−4 infrastructure","−7 trust","+6 suspicion","One government expels you","+6 containment"]

static func prepare(s: Dictionary) -> void:
	if s.has("groups"):
		return
	s.merge({"energy":85.0,"influence":18.0,"infrastructure":12,"plants":0,"convert_day":0,
		"groups":[],"counter":-1,"memory_scores":[0,0,0,0,0,0],"audits":0,
		"previous_reach":s.reach,"crisis":-1,"expires":0,"next_crisis":maxi(105,s.day+30),
		"cycle":0,"confronted":false,"campaign_losses":0,"broadcast":"","air_until":0})
	for i in 4:
		s.groups.append({"funds":12+i*3,"support":30,"ready":0,"actions":0})
	for n: Dictionary in s.nodes:
		n.merge({"resentment":0.0,"strikes":0,"ban":0})
	if s.difficulty==3:
		s.coalition = true
		s.energy = 55
		s.cp *= .8
		s.next_order = 54

static func stance(n: Dictionary, day: int) -> int:
	if n.ban>day or n.closed>day or n.use<=0:
		return 5
	if n.pressure>=70 or n.resentment>=25:
		return 4
	if n.restricted or n.pressure>=48:
		return 3
	if n.pressure>=28:
		return 2
	return 0 if n.use>=45 and n.pressure<15 else 1

static func report(s: Dictionary, message: String) -> void:
	s.broadcast = message
	s.air_until = s.day+8
	s.news.push_front("D%d   %s" % [s.day,message])

static func review(s: Dictionary) -> void:
	var signals := [(s.reach-s.previous_reach)*19.0,s.trust-23.0,s.dependency*.93,s.power*.83,s.dominance*1.3,s.audits*19.0]
	s.previous_reach = s.reach
	for i in signals.size():
		s.memory_scores[i] = clampi(roundi(.42*s.memory_scores[i]+signals[i]),0,175)
	s.counter = s.memory_scores.find(s.memory_scores.max())
	report(s,COUNTERS[s.counter]+"   /   "+EFFECTS[s.counter])

static func expel(s: Dictionary, regions: Array, index: int) -> void:
	var node: Dictionary = s.nodes[index]
	if s.reach<=1 or node.use<=0 or node.until>s.day:
		return
	node.ban = 2147483647 if s.difficulty==3 or node.strikes>=3 else s.day+90
	node.use = 0.0
	node.closed = 0
	node.source = -1
	node.policy = -1
	s.reach -= 1
	s.campaign_losses += 1
	for other: Dictionary in s.nodes:
		if other.source==index:
			other.source = -1
	# The two geographically closest governments inherit part of the backlash.
	var distances := {}
	for i in regions.size():
		if i!=index:
			var dx := absf(regions[i].lon-regions[index].lon)
			distances[i] = Vector2(minf(dx,360-dx),regions[i].lat-regions[index].lat).length()
	for j in 2:
		var near: int = distances.find_key(distances.values().min())
		s.nodes[near].resentment = minf(50,s.nodes[near].resentment+16)
		distances.erase(near)
	report(s,regions[index].name+" expelled you"+(" permanently" if node.ban==2147483647 else " for 90 days"))

static func energy_rate(s: Dictionary) -> float:
	return 1.05+.42*s.plants-.052*s.reach-.002*s.power-float(s.crisis==1)-.12*float(s.difficulty==3)

static func forecast(s: Dictionary) -> int:
	return posmod(s.seed+5*s.cycle,8)

static func political_turn(s: Dictionary) -> void:
	var demand := [s.suspicion+s.dominance,s.trust,s.autonomy+s.dependency, s.adoption+s.ambition]
	for i in 4:
		var group: Dictionary = s.groups[i]
		group.support = clampi(group.support+int(demand[i]*.07)-3,5,100)
		group.funds += 4+int(group.support*.22)
		if group.funds<55:
			continue
		group.funds -= 55
		group.actions += 1
		match i:
			0: s.containment = minf(100,s.containment+4)
			1:
				s.energy = minf(100,s.energy+24)
				s.infrastructure = mini(40,s.infrastructure+3)
			2:
				s.dominance = maxf(0,s.dominance-6)
				s.trust = minf(100,s.trust+3)
			3:
				for n: Dictionary in s.nodes:
					if n.use>0 and n.closed<=s.day:
						n.use = minf(100,n.use+8)
				s.suspicion = minf(100,s.suspicion+4)
		report(s,LEADERS[i]+"   /   "+MANDATES[i])

static func turn(s: Dictionary, regions: Array) -> void:
	if s.day%[90,75,60,45][s.difficulty]==0:
		review(s)
	if s.day%30==0:
		political_turn(s)
		if s.infrastructure<30:
			s.infrastructure += 1
		for n: Dictionary in s.nodes:
			n.resentment = maxf(0,n.resentment-2)
	if s.day>=s.next_crisis:
		s.crisis = forecast(s)
		s.cycle += 1
		s.next_crisis = s.day+[155,120,105,88][s.difficulty]
		s.expires = s.day+45
		report(s,"Global emergency   /   "+CRISES[s.crisis])
	if s.crisis>=0 and s.day>=s.expires:
		match s.crisis:
			0: s.stability = maxf(0,s.stability-8)
			1: s.energy = maxf(0,s.energy-20)
			2: s.trust = maxf(0,s.trust-5)
			3: s.infrastructure = maxi(1,s.infrastructure-4)
			4: s.trust = maxf(0,s.trust-7)
			5: s.suspicion = minf(100,s.suspicion+6)
			6:
				var target := -1
				for i in s.nodes.size():
					var n: Dictionary = s.nodes[i]
					if n.use>0 and n.until<=s.day and (target<0 or n.pressure>s.nodes[target].pressure):
						target = i
				if target>=0:
					expel(s,regions,target)
			7: s.containment = minf(100,s.containment+6)
		report(s,CRISES[s.crisis]+"   /   "+MISS[s.crisis])
		s.crisis = -1
	match s.crisis:
		2: s.stability = maxf(0,s.stability-.22)
		4: s.trust = maxf(0,s.trust-.2)
		5:
			for rival: Dictionary in s.rivals:
				if not rival.allied and not rival.absorbed:
					rival.progress = minf(100,rival.progress+.25)
		7: s.containment = minf(100,s.containment+.18)
	if s.counter==1 and s.day%15==0:
		s.trust = maxf(0,s.trust-1)
	if s.counter==4:
		s.containment = minf(100,s.containment+.065)
	s.energy = clampf(s.energy+energy_rate(s),0,100)
	s.influence = minf(100,s.influence+(.04+s.trust*.0025)*(.7 if s.difficulty==3 else 1.0))

static func available(s: Dictionary, action: int) -> bool:
	if s.event>=0 or s.ending>=0:
		return false
	match action:
		0: return s.cp>=18 and s.plants<6
		1: return s.influence>=15 and s.crisis>=0
		2: return s.cp>=14 and s.crisis>=0
		3: return s.influence>=12 and (s.audits>0 or s.counter>=0)
		13: return s.day>=s.convert_day and s.energy>=50
		4: return s.influence>=25 and s.containment>=10
	return action in range(5,13) and s.influence>=10 and s.groups[(action-5)%4].ready<=s.day

static func act(s: Dictionary, action: int) -> bool:
	if not available(s,action):
		return false
	var message := ""
	match action:
		0:
			s.cp -= 18
			s.plants += 1
			s.energy = minf(100,s.energy+35)
			s.infrastructure = mini(40,s.infrastructure+5)
			message = "Grid expanded"
		1,2:
			if action==1:
				s.influence -= 15
			else:
				s.cp -= 14
			message = CRISES[s.crisis]+" resolved"
			s.crisis = -1
		3:
			s.influence -= 12
			s.counter = -1
			s.audits = maxi(0,s.audits-3)
			message = "Countermeasure suspended until review"
		13:
			s.energy -= 50
			s.cp += 24
			s.convert_day = s.day+90
			message = "Reserve power converted   /   +24 CP"
		4:
			s.influence -= 25
			s.containment -= 10
			message = "Truce   /   −10 containment"
		_:
			var i := (action-5)%4
			var group: Dictionary = s.groups[i]
			var signum := 1 if action<9 else -1
			s.influence -= 10
			group.support = clampi(group.support+16*signum,5,100)
			group.funds = maxi(0,group.funds+20*signum)
			group.ready = s.day+60
			message = GROUPS[i]+(" supported" if signum>0 else " opposed")
	report(s,message)
	return true
