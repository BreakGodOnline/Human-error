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
	for screen: String in ["menu","settings","archive","ai","difficulty","origin","confirm","play","powers","policy","pause","goals","news"]:
		panel.show_screen(screen)
		await process_frame
	for i in 5:
		panel.select_branch(i)
		await process_frame
	for i in panel.game.events.size():
		panel.game.s.event = i
		panel.game.s.story_region = 1 if panel.game.events[i].has("parent") else -1
		panel.show_screen("decision")
		await process_frame
		panel.game.choose(1)
	panel.open_news(7)
	await process_frame
	for i in 4:
		panel.game.s.ending = i
		panel.show_screen("ending")
		await process_frame
	print("Screen smoke test complete")
	quit()
