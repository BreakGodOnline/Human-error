extends RefCounted

# Uses only public player actions. Keep an influence reserve for council votes.
static func defend(game: RefCounted) -> void:
	var s: Dictionary = game.s
	if s.crisis>=0:
		game.manage(1)
	if s.audits>=3 or s.counter in [2,4,5]:
		game.manage(3)
	if s.energy<28 or s.infrastructure<s.reach-2:
		game.manage(0)
	if s.containment>=50:
		game.manage(4)
	if not s.orders.is_empty() and not game.respond(true) and s.day==s.deadline-1:
		game.respond(false)
