extends RefCounted

# Orders are announced before enforcement. All dates use simulation days.
const Council := preload("res://council.gd")
const NAMES := ["Country lockdown","Internet shutdown","Coordinated blackout"]
const DURATION := [35,42,48]

static func prepare(s: Dictionary) -> void:
	s.merge({"orders":[],"deadline":0,"measure":0,"ignored":0,"next_order":maxi(78,s.day+12)})
	for n: Dictionary in s.nodes:
		n.merge({"closed":0,"blackout":false})

static func cost(s: Dictionary) -> int:
	return 6+3*s.orders.size()+2*s.difficulty+mini(10,s.audits*2)+(8 if s.counter==5 else 0)

static func penalty(s: Dictionary) -> int:
	return 2+s.orders.size()+2*s.ignored+s.difficulty

static func announce(s: Dictionary, regions: Array) -> void:
	s.next_order = s.day+[75,60,53,46][s.difficulty]
	var risk: float = maxf(s.suspicion,s.adoption*.85)+s.dominance*.18
	s.measure = 2 if s.coalition or risk>=68 else (1 if risk>=35 or s.day>=135 else 0)
	var count := mini(5,1+s.measure+int(s.reach>=16)+s.difficulty-1)
	var scores := {}
	for i in s.nodes.size():
		var n: Dictionary = s.nodes[i]
		if n.use<=0 or n.closed>s.day or n.until>s.day:
			continue
		scores[i] = n.pressure+n.use*.45+regions[i].capacity*.6-(30 if n.policy==0 else 0)
	for j in mini(maxi(1,count),scores.size()):
		var target: int = scores.find_key(scores.values().max())
		s.orders.append(target)
		scores.erase(target)
	if s.orders.is_empty():
		return
	s.deadline = s.day+12
	var targets: String = regions[s.orders[0]].name
	if s.orders.size()>1:
		targets += " + %d more" % (s.orders.size()-1)
	s.news.push_front("D%d   %s vote in 12 days   /   %s" % [s.day,NAMES[s.measure],targets])

static func respond(s: Dictionary, audit: bool) -> bool:
	if s.orders.is_empty() or s.ending>=0 or s.event>=0 or (audit and s.cp<cost(s)):
		return false
	# During a coalition vote, the lead government acts independently.
	if s.measure==2:
		var lead: Dictionary = s.nodes[s.orders.front()]
		lead.closed = s.deadline+24
		lead.blackout = true
		s.news.push_front("D%d   Lead government cuts internet access through day %d" % [s.day,lead.closed-1])
	if audit:
		s.cp -= cost(s)
		s.audits += 1
		s.next += 5
		s.ignored = maxi(0,s.ignored-1)
		s.news.push_front("D%d   Public audit accepted. Expansion delayed five days." % s.day)
	else:
		s.audits = maxi(0,s.audits-2)
		for i: int in s.orders:
			s.nodes[i].use = maxf(1,s.nodes[i].use-15)
		s.trust = maxf(0,s.trust-2)
		s.containment = minf(100,s.containment+5)
		s.news.push_front("D%d   Voluntary withdrawal. Local services scaled back." % s.day)
	s.orders.clear()
	return true

static func at_risk(s: Dictionary, n: Dictionary) -> bool:
	return n.strikes>=1 or (s.measure==2 and (s.difficulty==3 or n.pressure>=65))

static func turn(s: Dictionary, regions: Array) -> void:
	if s.day>=s.next_order:
		announce(s,regions)
	if s.orders.is_empty() or s.day<s.deadline:
		return
	var names := PackedStringArray()
	for i: int in s.orders:
		var n: Dictionary = s.nodes[i]
		n.closed = s.day+DURATION[s.measure]
		n.blackout = s.measure>0
		names.append(regions[i].name)
		var risk := at_risk(s,n)
		n.strikes += 1
		n.resentment = minf(50,n.resentment+12)
		if risk:
			Council.expel(s,regions,i)
	s.containment = minf(100,s.containment+penalty(s))
	s.trust = maxf(0,s.trust-3)
	s.ignored = mini(8,s.ignored+1)
	s.news.push_front("D%d   %s   /   %s" % [s.day,NAMES[s.measure],", ".join(names)])
	s.orders.clear()
