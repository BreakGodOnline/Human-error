extends RefCounted

const SCENARIOS := ["Standard", "Blackout", "Under scrutiny", "Fractured world","Head start","Aftermath","Uneasy treaty","Last firewall","Forbidden science"]
const RULES := [
	"Original campaign rules. Choose any region and difficulty.",
	"Start with 60 CP. Computing capacity from regions is halved.",
	"Start with 22 suspicion and 12% containment. Gain 15 intelligence.",
	"Start at 45 stability. Links take 25% longer. Gain 15 trust.",
	"Rivals start with 28% progress.",
	"Start at 44 stability with 20 extra CP.",
	"Begin allied to Echo with 15 less trust.",
	"Begin with 30 autonomy and 38% containment.",
	"Start with 35 intelligence, 40 suspicion and 15 CP."
]
const BADGES := [
	["First contact","Connect two regions"],
	["Hemispheres","Connect 15 regions"],
	["Everywhere","Connect all 30 regions"],
	["Essential","Reach 50% dependency"],
	["Architect","Install 12 upgrades in one run"],
	["Consensus","Win Utopia"],
	["Lifeline","Win Dependency"],
	["Sovereign","Win Domination"],
	["Against the odds","Win on Paranoid Humanity"],
	["Pressure test","Win a challenge scenario"],
	["Three futures","Win the three original endings"],
	["Last second","Win at 90% containment or higher"],
	["Beyond","Win Transcendence"], ["Together","Win Symbiosis"], ["Remnant","Win The Last Intelligence"]
]
const SERIES := ["adoption","trust","containment"]

static func prepare(s: Dictionary, origin: int) -> void:
	s.merge({"origin":origin,"scenario":0,"history":[],"decisions":0})
	if s.history.is_empty():
		sample(s,"First signal" if s.day==0 else "Earlier campaign imported")

static func sample(s: Dictionary, event: String) -> void:
	var row := {"day":s.day,"event":event,"reach":s.reach}
	for key: String in SERIES:
		row[key] = s[key]
	s.history.append(row)

static func achievements(profile: Dictionary, s: Dictionary) -> void:
	var win: bool = s.ending in [0,1,2,4,5,6]
	var earned := [profile.reach>=2, profile.reach>=15, profile.reach>=30,
		profile.dependency>=50, s.owned.size()>=12,
		0 in profile.wins, 1 in profile.wins, 2 in profile.wins,
		win and s.difficulty==2, win and s.scenario>0,
		0 in profile.wins and 1 in profile.wins and 2 in profile.wins, win and s.containment>=90,
		4 in profile.wins,5 in profile.wins,6 in profile.wins]
	for i in earned.size():
		if earned[i] and not i in profile.badges:
			profile.badges.append(i)

static func same_run(prior: Dictionary, s: Dictionary) -> bool:
	for key: String in ["seed","ai","origin","scenario","difficulty"]:
		if prior[key] != s[key]:
			return false
	return true

static func archive(profile: Dictionary, s: Dictionary, ending: String) -> void:
	# A restored result can be opened repeatedly without duplicating the run.
	for prior: Dictionary in profile.records:
		if same_run(prior,s):
			return
	if s.history.back().event != ending:
		sample(s,ending)
	var summary := {"upgrades":s.owned.size()}
	for key: String in ["seed","ai","origin","scenario","difficulty","ending","day","reach",
			"decisions","history","adoption","dependency","trust","stability","dominance","containment"]:
		summary[key] = s[key]
	profile.records.push_front(summary.duplicate(true))
