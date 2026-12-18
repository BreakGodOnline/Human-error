extends SceneTree

const Console := preload("res://main.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var panel := Console.new()
	root.add_child(panel)
	panel.game.profile.motion = false
	panel.game.begin(0,1,1,42)
	panel.active = true
	panel.speed = 0
	for screen: String in ["menu","settings","archive","ai","scenarios","slots","load","badges","records","difficulty","origin","confirm","play","council","groups","planet","mind","rivals","powers","policy","pause","goals","news"]:
		panel.show_screen(screen)
		await process_frame
	for crisis in 8:
		panel.game.s.crisis = crisis
		panel.show_screen("council")
		await process_frame
	panel.game.s.crisis = -1
	panel.game.s.nodes[panel.region].ban = 90
	panel.show_screen("play")
	await process_frame
	panel.game.s.nodes[panel.region].ban = 0
	panel.game.Resistance.announce(panel.game.s,panel.game.regions)
	panel.show_screen("orders")
	await process_frame
	panel.game.respond(false)
	panel.show_screen("goals")
	panel.toggle_goals()
	await process_frame
	for i in 8:
		panel.select_branch(i)
		if i>=5:
			panel.next_tier()
			await process_frame
			panel.next_tier()
		await process_frame
	for i in panel.game.events.size():
		panel.game.s.event = i
		panel.game.s.story_region = 1 if panel.game.events[i].has("parent") else -1
		panel.show_screen("decision")
		await process_frame
		panel.game.choose(1)
	panel.open_news(7)
	await process_frame
	for i in panel.game.ENDINGS.size():
		panel.game.s.ending = i
		panel.show_screen("ending")
		await process_frame
	panel.game.record()
	panel.show_screen("archive")
	for i in 3:
		panel.show_screen("ai")
		panel.flip_roster()
		await process_frame
		panel.cycle_rules()
		await process_frame
	panel.show_screen("records")
	await process_frame
	panel.open_report(0)
	await process_frame
	panel.move_cursor(0)
	await process_frame
	print("Screen smoke test complete")
	quit()
