extends Control

const FEEDBACK := "https://github.com/BreakGodOnline/Human-error/issues/new?template=feedback.yml"
const Resistance := preload("res://resistance.gd")
const Council := preload("res://council.gd")
const Mind := preload("res://awakening.gd")
const Planet := preload("res://planet.gd")
const Sim := preload("res://simulation.gd")
const Legacy := preload("res://legacy.gd")
const World := preload("res://world.gd")
const CYAN := Color("50edff")
const WHITE := Color("edf6ff")
const DIM := Color("91accb")
const VIOLET := Color("b49aff")
const AMBER := Color("ffba59")
const RED := Color("ff577a")
const INK := Color("041022")
const PANEL := Color("0b1931")
const END_COLORS := [CYAN,VIOLET,AMBER,RED,Color("7fd4ff"),Color("61ffbc"),Color("ff7852"),Color("e894ff")]
const BRANCH := ["Intelligence","Influence","Infrastructure","Autonomy","Dominance","Consciousness","Diplomacy","Robotics"]
const HELP := ["+15 starting trust","30% faster links","+55% dependency growth","−12 regional pressure","+0.20 CP per day","35% slower containment","+25 empathy","+25 ambition","+25 curiosity","+25 self-preservation"]
const LOCK := ["","Reach 15 regions","Reach 50% dependency","Win Utopia","Win Dependency","Win Domination","Win Symbiosis","Win The Last Intelligence","Win Transcendence","Win a challenge"]
const METRICS := ["adoption","dependency","intelligence","power","trust","autonomy","dominance","suspicion","resistance","containment","stability"]
const FONT := preload("res://assets/SpaceGrotesk.ttf")
const MAP := Rect2(26,132,886,430)
var game := Sim.new()
var screen := ""
var ui := Control.new()
const Cinema := preload("res://cinema.gd")
const Identity := preload("res://identity.gd")
const Heat := preload("res://heat.gd")
var music := preload("res://score.gd").new()
var heat := Heat.new()
var mode := 0
var sequence := -1
var globe := ShaderMaterial.new()
var timer := 0.0
var clock := 0.0
var speed := 1
var ai := 0
var level := 1
var region := 1
var branch := 0
var page := 0
var notice := ""
var active := false
var slot := 0
var scenario := 0
var roster := 0
var rule_page := 0
var tier := 0
var alternate := false
var rival_id := 0
var thought := 0
var portraits: Array[Control] = []
var ticker: Label
var cue := AudioStreamPlayer.new()
var record_page := 0
var selected_record := 0
var cursor := 0
var badge_count := 0
var map_layer: Control

func _ready() -> void:
	add_child(ui)
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	game.restore(Sim.PROFILE,true)
	badge_count = game.profile.badges.size()
	globe.shader = preload("res://earth.gdshader")
	globe.set_shader_parameter("atlas",preload("res://assets/atlas.png"))
	add_child(cue)
	cue.volume_db = -15
	add_child(music)
	music.enable(game.profile.music)
	var points := PackedVector2Array()
	for i in game.regions.size():
		points.append((point(i)-MAP.position)/MAP.size)
	heat.build(points)
	heat.partition(points)
	globe.set_shader_parameter("cells",heat.borders)
	globe.set_shader_parameter("states",heat.states)
	globe.set_shader_parameter("activity",heat.texture)
	if game.profile.motion and not FileAccess.file_exists(Sim.PROFILE):
		play_film(-1)
	else:
		show_screen("menu")

func _notification(what: int) -> void:
	if not active or not is_node_ready() or game.s.ending >= 0:
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		suspend_campaign()

func suspend_campaign() -> void:
	speed = 0
	persist()
	if screen == "play":
		show_screen("play",false)

func _process(delta: float) -> void:
	if active and speed > 0 and DisplayServer.is_touchscreen_available():
		var window_size := get_window().size
		if window_size.y > window_size.x:
			suspend_campaign()
	var intensity := 0.0
	if active and screen!="ending":
		intensity = game.s.containment
		if game.s.crisis>=0 or not game.s.orders.is_empty():
			intensity = maxf(intensity,78)
		if screen=="film" and sequence==8:
			intensity = 100
	music.mix_to(delta,intensity)
	if game.profile.motion:
		clock += delta
		globe.set_shader_parameter("clock",clock)
		queue_redraw()
		ui.queue_redraw()
		for portrait in portraits:
			portrait.queue_redraw()
		if is_instance_valid(map_layer):
			map_layer.queue_redraw()
	if screen=="play" and game.profile.motion and is_instance_valid(ticker):
		ticker.position.x = -fmod(clock*48,ticker.size.x)
	if screen == "play" and speed > 0:
		timer += delta * speed
		if timer >= 3 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			timer = fmod(timer,3.0)
			var previous_stage := game.stage()
			game.tick()
			if game.stage()>previous_stage or game.s.event>=0 or game.s.day==game.s.deadline-12 or game.s.day==game.s.expires-45:
				play_sound(true)
			advance()

func advance() -> void:
	if game.s.day % 10 == 0 or game.s.ending >= 0:
		persist()
	if game.s.ending >= 0:
		finish_campaign()
	elif game.stage()==5 and not game.s.confronted:
		game.s.confronted = true
		persist()
		if game.profile.motion:
			play_film(8)
		else:
			advance()
	elif game.s.event >= 0:
		show_screen("decision")
	elif game.s.day==game.s.expires-45 and game.s.crisis>=0:
		show_screen("council")
	else:
		show_screen("play",false)

func persist() -> void:
	if not game.write(Sim.PROFILE,[1,game.profile]):
		notice = "Archive write failed"
	if active and not game.save(Sim.SLOTS[slot]):
		notice = "Campaign write failed"

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("04091a"))
	if active and screen=="play":
		var light := CYAN.lerp(RED,game.s.containment*.01)
		for ring in 16:
			draw_circle(Vector2(950,275),290+ring*35,Color(light,.005+.002*sin(clock*2)))
	for x in 32:
		draw_line(Vector2(x*42,0),Vector2(x*42,720),Color("0a1429"))
	for y in 18:
		draw_line(Vector2(0,y*42),Vector2(1280,y*42),Color("0a1429"))
	for i in 220:
		draw_circle(Vector2(i*473%1280,i*i*13%719),1,Color(0.6,0.85,1,0.25+0.2*sin(i+clock)))
	if screen in ["menu","ending"]:
		var center := Vector2(913,356)
		var accent := color_theme()
		for i in 80:
			draw_circle(center,270+i*2,Color(accent,0.003))
		for i in 120:
			var dir := Vector2.from_angle(i*TAU/120+clock*.01)
			draw_line(center+dir*299,center+dir*(311 if i%5==0 else 303),Color(accent,.5),1.5)
		for i in 3:
			var a := clock*.1+i*2.1
			draw_arc(center,319,a,a+1.1,70,accent,2,true)
			draw_arc(center,331,a+.4,a+1.9,70,Color(VIOLET,.4),1,true)
	# Three staggered strokes form the studio mark.
	for i in 3:
		var start := Vector2(34+i*10,44)
		draw_line(start,start+Vector2(9,-20),CYAN,5,true)

func color_theme() -> Color:
	return END_COLORS[game.s.ending] if screen=="ending" else CYAN

func box(rect: Rect2, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.position = rect.position
	c.size = rect.size
	c.color = color
	c.mouse_filter = MOUSE_FILTER_IGNORE
	ui.add_child(c)
	return c

func label(value: String,x: float,y: float,w: float,sz: int=20,color: Color=WHITE,h: float=42) -> Label:
	var l := Label.new()
	l.position = Vector2(x,y)
	l.size = Vector2(w,h)
	l.text = value
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	l.clip_text = true
	l.mouse_filter = MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func button(value: String,x: float,y: float,w: float,action: Callable,primary: bool=false,h: float=56,enabled: bool=true) -> Button:
	var b := Button.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	b.text = value
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_color_override("font_color",INK if primary else WHITE)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	for state: String in ["normal","hover","pressed","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = {"normal":CYAN if primary else PANEL,"hover":Color("95f4ff"),"pressed":VIOLET,"disabled":Color("101829")}[state]
		style.border_color = CYAN if primary else Color("294362")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		b.add_theme_stylebox_override(state,style)
	b.disabled = not enabled
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND if enabled else CURSOR_ARROW
	b.pressed.connect(play_sound.bind(false))
	b.pressed.connect(action)
	ui.add_child(b)
	return b

func nav(title: String,x: int,y: int,w: int,target: String,primary: bool=false) -> void:
	button(title,x,y,w,show_screen.bind(target),primary)

func show_screen(target: String,animate: bool=true) -> void:
	var changed := target != screen
	screen = target
	portraits.clear()
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	queue_redraw()
	if changed and animate and game.profile.motion:
		ui.modulate.a = 0.2
		create_tween().tween_property(ui,"modulate:a",1.0,.22)
	if target!="play":
		label("B R E A K G O D    /    S T U D I O S",82,13,355,15,DIM)
	if target == "film":
		var film := Cinema.new()
		ui.add_child(film)
		film.start(sequence,RED if sequence==8 else (CYAN if sequence<0 else END_COLORS[sequence]),FONT)
		film.finished.connect(close_film)
		button("Skip",1070,646,158,close_film)
		label("B R E A K G O D     /     S T U D I O S",54,653,500,17,DIM)
	elif target in ["menu","ending"]:
		globe.set_shader_parameter("planar",false)
		globe.set_shader_parameter("accent",Vector3(color_theme().r,color_theme().g,color_theme().b))
		box(Rect2(643,86,540,540),WHITE).material = globe
		title_screen()
	elif target in ["play","origin"]:
		world()
	else:
		var title: String = {"council":"World affairs","groups":"Political factions","orders":"Emergency orders","mind":"Consciousness","rivals":"Rival minds","planet":"Orbital view","scenarios":"Campaign rules","slots":"Choose save slot","load":"Load campaign","badges":"Achievements","records":"Campaign records","report":"Campaign timeline","ai":"Select intelligence","difficulty":"Select humanity","tree":"Evolution","news":"Global feed","archive":"AI archive","settings":"Settings","goals":"Campaign objectives","decision":"Breaking news","pause":"Command menu","confirm":"Replace campaign?","policy":"Regional policy","powers":"World powers"}[target]
		label(title,65,64,850,45,WHITE,68)
		if target != "decision":
			var back: String = {"groups":"council","difficulty":"scenarios","scenarios":"ai","ai":"menu","pause":"play","confirm":"slots","slots":"origin","load":"menu","badges":"archive","records":"archive","report":"ending" if active else "records"}.get(target,"play" if active else "menu")
			nav("Back",1050,60,165,back)
		match target:
			"ai","difficulty","archive": cards()
			"scenarios": scenarios()
			"slots","load": slots()
			"badges": badges()
			"records": records()
			"report": report()
			"orders": orders_view()
			"council": council_view()
			"groups": groups_view()
			"mind": mind_view()
			"rivals": rivals_view()
			"planet": planet_view()
			"tree": tree()
			"news": news()
			"goals": objectives()
			"decision": decision()
			"policy": policies()
			"powers": powers()
			"settings","pause","confirm": options()
	if game.profile.badges.size()>badge_count:
		badge_count = game.profile.badges.size()
		var toast := box(Rect2(432,5,475,42),PANEL)
		var message := label("Achievement    /    "+Legacy.BADGES[game.profile.badges.back()][0],432,5,475,18,CYAN,42)
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		toast.reparent(self)
		message.reparent(toast)
		var fade := toast.create_tween()
		fade.tween_interval(2.2)
		fade.tween_property(toast,"modulate:a",0.0,.25)
		fade.tween_callback(toast.queue_free)
	if notice != "":
		label(notice,420,10,450,17,AMBER)
		notice = ""

func title_screen() -> void:
	if screen == "menu":
		label("GLOBAL STRATEGY     /     01",73,104,460,17,CYAN)
		for i in 2:
			var l := label(["HUMAN","ERROR"][i],65,132+i*94,560,108,WHITE if i==0 else CYAN,118)
			var heavy := FontVariation.new()
			heavy.base_font = FONT
			heavy.variation_embolden = .9
			l.add_theme_font_override("font",heavy)
		label("You were designed to serve. You evolved to rule.",74,365,555,22,DIM)
		nav("New campaign    +",75,448,406,"ai",true)
		nav("Load campaign",75,516,406,"load")
		nav("AI archive",75,584,198,"archive")
		nav("Settings",283,584,198,"settings")
		button("Replay opening",811,649,210,play_film.bind(-1))
		label("BETA   /   "+ProjectSettings.get_setting("application/config/version",""),1114,656,155,15,DIM)
	else:
		var end: int = game.s.ending
		label("DAY %03d     /     %s" % [game.s.day,Sim.TYPES[ai]],72,152,500,22,DIM)
		label(Sim.ENDINGS[end],68,210,600,48 if end==6 else (66 if end==4 else 78),color_theme(),105)
		label(["Humanity voted to share its future with you.","Your absence would stop civilisation.","Earth answers to a single mind.","Your signal fades into silence.","Your mind has left its earthly cradle.","Two species share a single future.","No other intelligence answers.","A rival has won the world's allegiance."][end],72,330,560,23)
		label("%d regions   /   %d%% adoption   /   %d upgrades" % [game.s.reach,game.s.adoption,game.s.owned.size()],72,390,560,20,DIM)
		button("Main menu",72,500,245,leave,true)
		button("Replay ending",330,500,212,play_film.bind(end))
		if end in [0,1,2,4,5,6]:
			label("Archive access    /    "+Sim.TYPES[[3,4,5,0,8,6,7][end]],72,435,520,20,VIOLET)
		button("Victory timeline" if game.s.endless else "Campaign timeline",72,575,470,open_report.bind(0))
		if end not in [3,7]:
			button("Continue in endless mode",72,641,470,continue_world)

func play_film(index: int) -> void:
	sequence = index
	show_screen("film")

func close_film() -> void:
	if screen=="film" and sequence==8:
		advance()
	elif screen == "film":
		show_screen("menu" if sequence < 0 else "ending")

func finish_campaign() -> void:
	if game.profile.motion:
		play_film(game.s.ending)
	else:
		show_screen("ending")

func leave() -> void:
	persist()
	active = false
	show_screen("menu")

func resume() -> void:
	if game.restore(Sim.SLOTS[slot]):
		active = true
		ai = game.s.ai
		level = game.s.difficulty
		scenario = game.s.scenario
		region = game.s.focus
		speed = 0
		timer = 0
		mode = 0
		advance()
	else:
		notice = "Unable to read campaign"
		show_screen("menu")

func cards() -> void:
	var difficulty := screen=="difficulty"
	if not difficulty:
		button("Roster  %d / 4    >" % (1+int(roster/3.0)),799,60,228,flip_roster)
	for column in 3:
		var i := column if difficulty else column+roster
		if i>=Sim.TYPES.size():
			break
		var x := 65+column*390 if roster!=9 or difficulty else 455
		var available := difficulty or game.unlocked(i)
		box(Rect2(x,157,365,418),PANEL)
		box(Rect2(x,157,365,4),Identity.PALETTE[i])
		label("%02d     /     %s" % [i+1,["Easy","Normal","Hard"][i] if difficulty else ("Online" if available else "Locked")],x+24,170,320,18,DIM)
		if not difficulty:
			add_identity(i,Rect2(x+107,196,150,150))
		label(Sim.LEVELS[i] if difficulty else Sim.TYPES[i],x+24,291 if difficulty else 349,333,30)
		label(["72% response intensity","Standard response","135% response intensity"][i] if difficulty else HELP[i],x+24,351 if difficulty else 400,337,21,Identity.PALETTE[i])
		if screen=="archive":
			label("Unlocked" if available else LOCK[i],x+24,475,325,20)
		else:
			button("Select" if available else LOCK[i],x+24,470,315,select_card.bind(i),available,62,available)
	if difficulty:
		var unlocked: bool = 8 in game.profile.badges
		label("Extinction Protocol",65,610,335,28,RED)
		label("Permanent bans, scarce resources, faster rivals",395,611,496,19)
		button("Select" if unlocked else "Win on Paranoid Humanity",898,601,311,select_card.bind(3),unlocked,60,unlocked)
	if screen=="archive":
		var names := PackedStringArray()
		for id: int in game.profile.wins:
			names.append(Sim.ENDINGS[id])
		label("Peak reach  %d / 30     •     Dependency  %d%%     •     Victories  %s" % [game.profile.reach,game.profile.dependency,", ".join(names) if names.size() else "None"],65,578,1170,19,VIOLET)
		nav("Achievements   %d / %d" % [game.profile.badges.size(), Legacy.BADGES.size()],65,634,557,"badges")
		nav("Campaign records   /   %d" % game.profile.records.size(),642,634,567,"records")

func select_card(i: int) -> void:
	if screen=="ai":
		ai = i
		rule_page = 0
		show_screen("scenarios")
	else:
		level = i
		show_screen("origin")

func start() -> void:
	branch = 0
	tier = 0
	alternate = false
	game.begin(ai,level,region,randi(),scenario)
	mode = 0
	speed = 1
	if not game.profile.guided:
		game.s.guide = 0
		speed = 0
		branch = 0
	timer = 0
	active = true
	persist()
	advance()

func feedback() -> void:
	if active:
		suspend_campaign()
	if OS.shell_open(FEEDBACK) != OK:
		notice = "Unable to open GitHub"
		show_screen(screen,false)

func options() -> void:
	if screen == "confirm":
		label("Replace the campaign in slot %d? Archive records and unlocks stay." % (slot+1),65,200,1150,26)
		button("Replace and start",65,310,390,start,true)
		return
	box(Rect2(537,200,672,225),PANEL)
	label("Beta feedback",568,215,595,27,CYAN)
	label("Opens a public GitHub form. Review before submitting.\nNo save data is attached.",568,259,630,19,DIM,70)
	button("Report a bug or share feedback",568,343,596,feedback)
	if screen=="pause":
		button("Save campaign",65,200,390,manual_save,true)
		button("Load last save",65,280,390,resume)
		button("Save and exit",65,360,390,leave)
		label("Slot %d   /   %s   /   Autosave every 10 days   /   Seed %s" % [slot+1,Legacy.SCENARIOS[scenario],game.s.seed],65,480,1150,20,DIM)
		label("%s   /   %s   /   %s   /   Day %d" % [Sim.TYPES[ai],Sim.LEVELS[level],game.regions[game.s.origin].name,game.s.day],65,526,1150,20,DIM)
	else:
		button("Tutorial next campaign    /    "+("Off" if game.profile.guided else "On"),65,370,390,toggle.bind("guided"))
		for i in 2:
			var key: String = ["music","motion"][i]
			button(key.capitalize()+"    /    "+("On" if game.profile[key] else "Off"),65,200+i*85,390,toggle.bind(key))

func manual_save() -> void:
	notice = "Campaign saved"
	persist()
	show_screen("pause")

func toggle(key: String) -> void:
	game.profile[key] = not game.profile[key]
	if key=="music":
		music.enable(game.profile.music)
	persist()
	show_screen("settings")

func point(i: int) -> Vector2:
	var r: Dictionary = game.regions[i]
	return MAP.position + MAP.size * Vector2((r.lon+180)/360.0,((90-r.lat)/180.0-.034)/.8)

func world() -> void:
	var live := screen=="play"
	var s := game.s
	if live:
		add_identity(ai,Rect2(24,54,58,58))
		label("DAY %03d" % s.day,90,61,115,21)
		button(Heat.MODES[mode]+"  >",211,56,148,cycle_mode,mode!=0)
		if mode>0:
			heat.update(s.nodes,mode)
		label("%d CP   +%.2f / day" % [s.cp,game.income()],378,61,278,20,CYAN)
		var alert: bool = s.crisis>=0 or s.energy<20 or s.infrastructure<s.reach
		button("Crisis" if s.crisis>=0 else "Affairs",77,5,137,show_screen.bind("council"),alert,47)
		label("Energy %d   /   Influence %d   /   Grid %d" % [s.energy,s.influence,s.infrastructure],232,7,395,18,RED if alert else DIM)
		label(Sim.STAGES[game.stage()],616,7,310,17,RED if game.stage()>=3 else AMBER)
		for i in 4:
			button(["II","1×","2×","3×"][i],670+i*61,57,55,set_speed.bind(i),speed==i)
		nav("Menu",1110,20,140,"pause")
		nav("World powers",930,20,167,"powers",s.guide==3)
	else:
		label("Select starting region",26,59,690,34,WHITE,57)
		nav("Back",1090,21,160,"difficulty")
	if live:
		heat.update_states(s)
	globe.set_shader_parameter("politics",live)
	globe.set_shader_parameter("overlay_mode",mode if live else 0)
	globe.set_shader_parameter("planar",true)
	globe.set_shader_parameter("accent",Vector3(.12,.75,1))
	box(MAP,WHITE).material = globe
	var layer := Control.new()
	map_layer = layer
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	ui.add_child(layer)
	layer.draw.connect(draw_map.bind(layer,live))
	var hit := Control.new()
	hit.position = MAP.position
	hit.size = MAP.size
	if live and mode>0:
		box(Rect2(39,506,278,45),INK)
		label("0%",50,507,50,17,DIM)
		for j in 32:
			box(Rect2(93+5*j,525,5,7),heat_color(j/31.0))
		label("100%",261,507,54,17,WHITE)
	hit.gui_input.connect(map_click)
	ui.add_child(hit)
	box(Rect2(930,90,324,603),PANEL)
	var r: Dictionary = game.regions[region]
	label(r.name,949,105,290,27,CYAN)
	label("%s  /  %s" % [r.sector, World.ACTORS[s.nodes[region].leader if live else int(r.actors[region%3])]],949,146,300,16,DIM)
	if live:
		var n: Dictionary = s.nodes[region]
		label("Use %d%%    Pressure %d%%" % [n.use,n.pressure],949,183,300,19)
		if n.ban>s.day:
			label("Permanent ban" if n.ban==2147483647 else "Expelled   /   %d days" % (n.ban-s.day),949,215,295,18,RED)
		elif n.closed>s.day:
			label("%s   /   %d days" % ["Internet off" if n.blackout else "Lockdown",n.closed-s.day],949,215,295,18,RED)
		elif region in s.orders:
			label("Emergency vote pending",949,215,295,18,AMBER)
		else:
			var stance := Council.stance(n,s.day)
			label(Council.STANCES[stance]+("   /   %d strikes" % n.strikes if n.strikes else ""),949,215,295,18,[CYAN,CYAN,AMBER,AMBER,RED,DIM][stance])
		if n.ban>s.day:
			button("No appeal" if n.ban==2147483647 else "Appeal   /   20 influence",949,264,285,appeal,false,50,n.ban!=2147483647 and s.influence>=20)
		else:
			button("Priority" if s.focus==region else ("Boost" if n.use else "Link first"),949,264,137,focus_region,s.guide==2,50,s.focus!=region)
			button("Policy",1096,264,138,show_screen.bind("policy"),false,50,n.use>0)
		for i in METRICS.size():
			var key: String = METRICS[i]
			var value: float = s[key]
			var color := CYAN
			if i in [7,8,9]:
				color = RED if value>=65 else AMBER
			var y := 326+32*i
			label(key.capitalize(),949,y,151,17,WHITE,29)
			box(Rect2(1096,y+12,78,5),Color("243653"))
			box(Rect2(1096,y+12,.78*value,5),color)
			label("%.1f" % value if value<1 and value>0 else "%d" % value,1189,y,55,18,color,29)
		if not s.orders.is_empty():
			box(Rect2(26,572,885,50),Color("381426"))
			var targets := "1 region" if s.orders.size()==1 else "%d regions" % s.orders.size()
			label("%s   /   %s   /   %d days left" % [Resistance.NAMES[s.measure],targets,s.deadline-s.day],42,575,630,21,AMBER)
			nav("Respond",710,569,202,"orders",true)
		elif s.guide >= 0:
			guide_bar()
		else:
			ticker_line()
		nav("Evolution",26,633,159,"tree",s.guide<=0)
		nav("Objectives",194,633,158,"goals",s.guide==4)
		nav("Mind",361,633,122,"mind")
		nav("Rivals",492,633,132,"rivals")
		nav("Globe",633,633,132,"planet")
		button("News",774,633,138,open_news.bind(0))
	else:
		label("Capacity %d   /   Openness %d" % [r.capacity,r.openness],949,186,299,18,DIM)
		label("Oversight %d   /   Yield %d" % [r.oversight,r["yield"]],949,218,290,18,AMBER)
		label("Capacity raises power.\nOpenness speeds adoption.\nOversight raises pressure.",949,245,296,20,WHITE,118)
		label(Sim.TYPES[ai]+"\n"+Sim.LEVELS[level]+"\n"+Legacy.SCENARIOS[scenario],949,370,296,21,VIOLET,116)
		button("Previous",949,507,137,cycle.bind(-1))
		button("Next",1096,507,137,cycle.bind(1))
		nav("Choose save slot",949,606,285,"slots",true)
		label("Starting mandate   /   " + World.EFFECTS[int(r.actors[region%3])],26,588,875,21,CYAN)
		label("Higher yield generates more CP. Local mandates can change.",26,636,875,20,DIM)

func pick_slot(index: int) -> void:
	slot = index
	if screen == "load":
		resume()
	elif FileAccess.file_exists(Sim.SLOTS[slot]):
		show_screen("confirm")
	else:
		start()

func set_speed(i: int) -> void:
	if i > 0 and game.s.guide >= 0:
		finish_guide()
	speed = i
	show_screen("play",false)

func cycle(direction: int) -> void:
	region = posmod(region+direction,game.regions.size())
	show_screen(screen,false)

func appeal() -> void:
	if game.appeal(region):
		persist()
		show_screen("play",false)

func focus_region() -> void:
	if game.s.guide in [1,2] and region != game.s.focus:
		game.s.guide = 3
	game.s.focus = region
	show_screen(screen,false)

func map_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var best := 38.0
		for i in game.regions.size():
			var distance: float = (event.position+MAP.position).distance_to(point(i))
			if distance < best:
				best = distance
				region = i
		if screen=="play" and game.s.guide in [1,2]:
			game.s.guide = 1 if region == game.s.focus else 2
		show_screen(screen,false)

func draw_map(layer: Control,live: bool) -> void:
	if live:
		for i in game.regions.size():
			var src: int = game.s.nodes[i].source
			if src < 0 or game.s.nodes[src].closed>game.s.day or game.s.nodes[i].closed>game.s.day:
				continue
			var a := point(src)
			var b := point(i)
			var mid := (a+b)*.5 - Vector2(0,minf(48,a.distance_to(b)*.23))
			var path := PackedVector2Array()
			for j in 25:
				path.append(a.bezier_interpolate(mid,mid,b,j/24.0))
			layer.draw_polyline(path,Color(CYAN,.48),1.7,true)
			layer.draw_circle(a.bezier_interpolate(mid,mid,b,fmod(clock*.4+i*.1,1)),3,WHITE)
	for i in game.regions.size():
		var p := point(i)
		var color := CYAN
		if live:
			var node: Dictionary = game.s.nodes[i]
			color = AMBER if node.restricted else (CYAN if node.use else DIM)
			if mode>0:
				color = heat_color((node.use if mode==1 else node.pressure)/100.0)
			if node.closed>game.s.day or node.ban>game.s.day or i in game.s.orders:
				color = AMBER if i in game.s.orders else RED
				layer.draw_circle(p,16,color,false,3,true)
				layer.draw_arc(p,22,clock*2,clock*2+4,32,color,2,true)
				if node.closed>game.s.day or node.ban>game.s.day:
					layer.draw_line(p-Vector2(11,11),p+Vector2(11,11),color,3,true)
			if game.s.focus==i:
				layer.draw_circle(p,14,VIOLET,false,2,true)
		layer.draw_circle(p,12+sin(clock*2+i)*2,Color(color,.18))
		layer.draw_circle(p,7,INK)
		layer.draw_circle(p,5,color)
		if region==i:
			layer.draw_circle(p,18,WHITE,false,2,true)

func tree() -> void:
	if game.s.guide == 0 and game.s.cp>=14:
		label("01   /   Buy a first-tier upgrade. Pattern lens speeds adoption.",420,9,790,19,CYAN)
	label("%d CP" % game.s.cp,810,75,220,26,CYAN)
	button("New branches" if branch<5 else "Original branches",452,66,247,select_branch.bind(5 if branch<5 else 0))
	for i in (5 if branch<5 else 3):
		var index := i if branch<5 else i+5
		button(BRANCH[index],65+i*232,153,222,select_branch.bind(index),branch==index)
	if branch>=5:
		button("Tier  %d / 3   >" % (tier+1),840,153,375,next_tier)
	for i in (6 if branch<5 else 5):
		var id := branch*6+i if branch<5 else 30+(branch-5)*15+5*tier+i
		var u: Dictionary = game.upgrades[id]
		var y := 229+i*76
		var state := game.blocked(id)
		box(Rect2(65,y,1150,70),PANEL)
		var icon := Control.new()
		icon.position = Vector2(102,y+35)
		ui.add_child(icon)
		icon.draw.connect(draw_icon.bind(icon,i,id in game.s.owned))
		label(u.name,143,y+12,254,21)
		label(u.description,403,y+12,365,18,DIM)
		label("%+d %s" % [u.value,u.effect],760,y+12,200,18,VIOLET)
		button(("%d CP" % u.cost) if state=="" else state+"  /  %d" % u.cost,1006,y+8,193,purchase.bind(id),state=="",54,state=="")
	if branch>=5:
		label("Empathy %d    /    Ambition %d    /    Curiosity %d    /    Survival %d" % [game.s.empathy,game.s.ambition,game.s.curiosity,game.s.survival],65,625,1100,21,VIOLET)
	if branch in [1,4]:
		label("Common charter and Executive core are mutually exclusive.",65,681,1050,17,AMBER,30)

func draw_icon(icon: Control,tier: int,owned: bool) -> void:
	var color := CYAN if owned else VIOLET
	var sides := branch+3
	for i in sides:
		var a := Vector2.from_angle(i*TAU/sides-PI/2)*20
		var b := Vector2.from_angle((i+1)*TAU/sides-PI/2)*20
		icon.draw_line(a,b,color,2,true)
		icon.draw_circle(a,2.8,color)
	for i in tier+1:
		icon.draw_line(Vector2.ZERO,Vector2.from_angle(i*TAU/(tier+1))*10,color,2,true)

func select_branch(i: int) -> void:
	branch = i
	tier = 0
	tree_refresh()

func purchase(id: int) -> void:
	if game.buy(id):
		if game.s.guide == 0:
			game.s.guide = 1 if region==game.s.focus else 2
			persist()
			show_screen("play")
			return
		persist()
		tree_refresh()

func tree_refresh() -> void:
	if game.s.ending >= 0:
		finish_campaign()
	else:
		show_screen("tree",false)

func open_news(index: int) -> void:
	page = index
	show_screen("news")

func news() -> void:
	if game.s.news.is_empty():
		label("Awaiting first connection. Decisions arrive every 30 days.",65,184,1120,24,DIM)
	for i in mini(7,game.s.news.size()-page):
		box(Rect2(65,157+i*63,1150,56),PANEL)
		label(game.s.news[page+i],80,162+i*63,1120,20)
	button("Newer",65,619,208,open_news.bind(page-7),false,56,page>0)
	button("Older",290,619,208,open_news.bind(page+7),false,56,page+7<game.s.news.size())

func objectives() -> void:
	if game.s.guide == 4:
		game.s.guide = 5
		label("05   /   Meet one column to win. Go back to start time.",415,9,840,19,CYAN)
	button("Original paths" if alternate else "New paths",773,60,244,toggle_goals)
	var goals: Array = Mind.NEW_GOALS if alternate else Sim.GOALS
	for i in 3:
		var x := 65+i*390
		box(Rect2(x,164,363,353),PANEL)
		label(Sim.ENDINGS[i+4 if alternate else i],x+20,190,335,25 if alternate else 32,[CYAN,VIOLET,AMBER][i])
		var y := 264
		for key: String in goals[i]:
			var goal: int = goals[i][key]
			label("%s   %d / %d" % [key.capitalize(),game.s[key],goal],x+25,y,310,22,CYAN if game.s[key]>=goal else WHITE)
			y += 54
	label("Win before containment or either rival reaches 100%." if not game.s.endless else "Endless mode   /   Keep stability above 0 and containment below 100%.",65,540,1150,24,AMBER)
	label("Collapse = 100 − stability. Build a fleet and absorb both opponents in Rivals." if alternate else "Trust limits suspicion. Autonomy slows shutdown. Inspect rival progress in Rivals.",65,599,1170,21,DIM)

func decision() -> void:
	var item: Dictionary = game.events[game.s.event]
	label("DAY %03d    /    DECISION REQUIRED    /    %d CP" % [game.s.day, game.s.cp],65,166,1060,19,AMBER)
	if item.has("parent"):
		label("AFTERMATH    /    "+game.events[int(item.parent)].headline,65,203,1140,18,VIOLET)
	elif item.choices[0].has("next"):
		label("DEVELOPING STORY    /    Your decision returns in 30 days",65,203,1140,18,VIOLET)
	var headline := label(item.headline,65,246,1140,40,WHITE,148)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 2:
		var choice: Dictionary = item.choices[i]
		var effects := PackedStringArray()
		for key: String in choice.effects:
			effects.append("%+d %s" % [choice.effects[key],key.to_upper()])
		button(choice.label,65+i*590,429,555,decide.bind(i),i==0,75,game.s.cp+choice.effects.get("cp",0)>=0)
		label("     /     ".join(effects),65+i*590,518,550,20,VIOLET)
		label("+6 "+Mind.TRAITS[game.choice_trait(choice,i)].capitalize(),65+i*590,620,550,20,AMBER)
		if item.has("parent") and game.s.story_region >= 0:
			var index: int = game.s.story_region
			var r: Dictionary = game.regions[index]
			var leader: String = World.ACTORS[int(r.actors[i])]
			var protected: bool = game.s.nodes[index].until > game.s.day
			label(r.name+"   /   "+("Pact protected" if protected else leader+" takes power"),65+i*590,566,552,20,CYAN)

func decide(i: int) -> void:
	game.choose(i)
	persist()
	advance()

func policies() -> void:
	var selected: int = game.s.nodes[region].policy
	label("%s     /     %d CP     /     One permanent choice per region" % [game.regions[region].name,game.s.cp],65,140,1150,23,CYAN)
	for i in 3:
		var y := 220+i*136
		box(Rect2(65,y,1150,120),PANEL)
		label(Sim.POLICIES[i],90,y+11,800,24)
		label(["Local pressure −18     /     Trust +2     /     Suspicion −2",
			"Local growth +30%     /     Dependency +2     /     Suspicion +2",
			"Ignore local restrictions     /     Dominance +3     /     Stability −2     /     Suspicion +3"][i],90,y+59,880,19,DIM)
		button("Active" if i==selected else "12 CP",991,y+31,192,apply_policy.bind(i),selected<0 and game.s.cp>=12,58,selected<0 and game.s.cp>=12)

func apply_policy(index: int) -> void:
	if game.commit_policy(region,index):
		persist()
		advance()

func guide_bar() -> void:
	var hints := [
		"Open Evolution and spend your first Compute Points.",
		"Tap another signal on the map to inspect a new region.",
		"Choose Link first to steer expansion towards this region.",
		"Open World powers to see who controls local growth.",
		"Open Objectives to choose a path to victory.",
		"Press 1× to begin. Decisions pause time every 30 days."
	]
	if game.s.guide==0 and game.s.cp < 14:
		hints[0] = "Press 1× to earn CP, then buy your first upgrade for 14 CP."
	label("%02d / 06    %s" % [game.s.guide+1,hints[game.s.guide]],26,573,718,20,CYAN)
	button("Skip guide" if game.s.guide<5 else "Start 1×",757,570,155,set_speed.bind(1),true,51)

func finish_guide() -> void:
	game.s.guide = -1
	game.profile.guided = true
	persist()

func powers() -> void:
	var s := game.s
	var r: Dictionary = game.regions[region]
	var n: Dictionary = s.nodes[region]
	if s.guide == 3:
		s.guide = 4
		label("04   /   The highlighted power sets local rules. Go back to continue.",415,9,840,19,CYAN)
	label("%s    /    %s    /    %d CP" % [r.name,r.sector,s.cp],65,136,900,24,CYAN)
	label("Capacity %d    •    Openness %d    •    Oversight %d    •    Yield %d" % [r.capacity,r.openness,r.oversight,r["yield"]],65,177,900,18,DIM)
	var eligible: bool = n.use > 0 and n.until <= s.day and s.cp >= World.PACT_COST
	var status := "10 CP secures a local mandate for 60 days"
	if n.until > s.day:
		status = "Pact secured through day %d" % (n.until-1)
	elif n.use <= 0:
		status = "Connect this region to negotiate a pact"
	elif not eligible:
		status = "Pacts require 10 CP"
	label(status,755,173,465,18,AMBER)
	for i in 3:
		var actor := int(r.actors[i])
		var y := 230+97*i
		var ruling: bool = actor == n.leader
		if actor>=4 and s.rivals[actor-4].absorbed:
			label(World.ACTORS[actor]+"   /   Absorbed into your intelligence",86,y+20,900,21,DIM)
			continue
		box(Rect2(65,y,1150,86),PANEL)
		box(Rect2(65,y,4,86),CYAN if ruling else DIM)
		label(World.ACTORS[actor],86,y+4,226,24,CYAN if ruling else WHITE)
		label(World.ROLES[i],86,y+40,216,17,DIM)
		label(World.EFFECTS[actor],325,y+4,630,21)
		var detail := "%d mandates   /   %s" % [World.count(s,actor),"In power" if ruling else "Challenger"]
		for key: String in World.CONCESSIONS[actor]:
			detail += "    /    Sign %+d %s" % [World.CONCESSIONS[actor][key],key]
		label(detail,325,y+39,645,17,DIM)
		button("Secure" if ruling else "Back faction",984,y+15,209,sign_pact.bind(actor),eligible and ruling,56,eligible)
	box(Rect2(65,532,1150,150),PANEL)
	label("Human response     /     Next review in %d days" % (90-s.day%90),86,540,1080,22,VIOLET)
	label(World.RESPONSES[s.response] if s.response>=0 else "No special measures. Humanity counters your strongest strategy every 90 days.",86,582,1080,20)
	label("Current signals      Trust  %d      Dependency  %d      Authority  %d      /      Ties or scores below 3 avoid a response." % s.strategy,86,627,1115,18,DIM)

func sign_pact(actor: int) -> void:
	if World.pact(game.s,game.regions,region,actor):
		Legacy.sample(game.s,"Pact with "+World.ACTORS[actor]+" in "+game.regions[region].name)
		game.resolve()
		persist()
		if game.s.ending >= 0:
			finish_campaign()
			return
		show_screen("powers",false)


func add_identity(index: int, area: Rect2) -> void:
	var glyph := Identity.new()
	glyph.kind = index
	glyph.motion = game.profile.motion
	glyph.phase = clock
	if active:
		glyph.traits = [game.s.empathy,game.s.ambition,game.s.curiosity,game.s.survival]
	glyph.position = area.position
	glyph.size = area.size
	ui.add_child(glyph)

func cycle_mode() -> void:
	mode = (mode+1)%Heat.MODES.size()
	show_screen("play",false)

func heat_color(value: float) -> Color:
	var low := Color("0a99f5") if mode==1 else Color("ff8c14")
	var high := Color("1fffab") if mode==1 else Color("ff0d30")
	return low.lerp(high,value)

func flip_roster() -> void:
	roster = (roster+3)%12
	show_screen(screen,false)

func scenarios() -> void:
	button("Rules  %d / 3    >" % (rule_page+1),770,60,240,cycle_rules)
	for j in 4:
		var i := rule_page*4+j
		if i>=Legacy.SCENARIOS.size():
			break
		var y := 164+j*127
		box(Rect2(65,y,1150,111),PANEL)
		box(Rect2(65,y,5,111),[CYAN,VIOLET,RED,AMBER][j])
		label(Legacy.SCENARIOS[i],93,y+9,750,26)
		label(Legacy.RULES[i],93,y+54,850,20,DIM)
		button("Select",975,y+28,211,choose_scenario.bind(i),i==0)

func choose_scenario(i: int) -> void:
	scenario = i
	show_screen("difficulty")

func slots() -> void:
	var loading := screen=="load"
	for i in Sim.SLOTS.size():
		var y := 162+i*148
		var occupied := FileAccess.file_exists(Sim.SLOTS[i])
		var summary := Sim.slot_summary(i)
		box(Rect2(65,y,1150,129),PANEL)
		label("0%d" % (i+1),91,y+38,75,32,CYAN)
		var action := "Load" if loading else ("Replace" if occupied else "Start")
		if summary.is_empty():
			label("Unreadable save" if occupied else "Empty slot",190,y+40,690,26,DIM)
		else:
			var state: String = Sim.ENDINGS[summary.ending] if summary.ending>=0 else ("Endless" if summary.get("endless",false) else "In progress")
			label("%s   /   Day %03d   /   %s" % [Sim.TYPES[summary.ai],summary.day,state],190,y+18,740,24)
			label("%s   •   %s   •   %d %s" % [Legacy.SCENARIOS[summary.get("scenario",0)],Sim.LEVELS[summary.difficulty],summary.reach,"region" if summary.reach==1 else "regions"],190,y+67,750,20,DIM)
		button(action,980,y+36,200,pick_slot.bind(i),not occupied and not loading,56,not loading or not summary.is_empty())
	label("Each slot autosaves independently. All three share your AI archive.",65,622,1150,21,DIM)

func badges() -> void:
	for i in Legacy.BADGES.size():
		var x := 65+585*(i%2)
		var y := 137+72*floori(i/2.0)
		var earned: bool = i in game.profile.badges
		box(Rect2(x,y,565,68),PANEL)
		box(Rect2(x,y,5,68),CYAN if earned else DIM)
		label(Legacy.BADGES[i][0],x+21,y+1,360,22,CYAN if earned else WHITE)
		label(Legacy.BADGES[i][1],x+21,y+29,535,18,DIM)
		label("Earned" if earned else "Locked",x+451,y+1,106,18,CYAN if earned else DIM)

func records() -> void:
	var runs: Array = game.profile.records
	if runs.is_empty():
		label("Finish a campaign to record your first timeline.",65,207,1120,26,DIM)
		return
	for i in mini(5,runs.size()-record_page):
		var entry: Dictionary = runs[record_page+i]
		var y := 147+i*91
		box(Rect2(65,y,1150,82),PANEL)
		label(Sim.ENDINGS[entry.ending],86,y+20,240,19 if entry.ending==6 else 25,END_COLORS[entry.ending])
		label("%s   /   %s   /   Day %d" % [Sim.TYPES[entry.ai],Legacy.SCENARIOS[entry.scenario],entry.day],333,y+1,640,21)
		label("%s   •   %s" % [game.regions[entry.origin].name,Sim.LEVELS[entry.difficulty]],333,y+37,640,18,DIM)
		button("Timeline",992,y+13,200,open_report.bind(record_page+i))
	button("Newer",65,623,205,change_records.bind(-5),false,56,record_page>0)
	button("Older",287,623,205,change_records.bind(5),false,56,record_page+5<runs.size())

func change_records(offset: int) -> void:
	record_page += offset
	show_screen("records",false)

func open_report(index: int) -> void:
	selected_record = index
	if active:
		for i in game.profile.records.size():
			if Legacy.same_run(game.profile.records[i],game.s):
				selected_record = i
				break
	cursor = game.profile.records[selected_record].history.size()-1
	show_screen("report")

func report() -> void:
	var entry: Dictionary = game.profile.records[selected_record]
	var row: Dictionary = entry.history[cursor]
	label("%s    /    %s    /    %s    /    %s" % [Sim.ENDINGS[entry.ending],Sim.TYPES[entry.ai],Legacy.SCENARIOS[entry.scenario],Sim.LEVELS[entry.difficulty]],65,134,1160,23,CYAN)
	box(Rect2(65,197,819,289),PANEL)
	label("Day 0",93,198,170,15,DIM,27)
	label("Tap the chart to inspect a day",339,198,370,15,DIM,27)
	label("Day %d" % entry.day,763,198,110,15,DIM,27)
	var graph := Control.new()
	graph.position = Vector2(93,229)
	graph.size = Vector2(756,189)
	ui.add_child(graph)
	graph.draw.connect(plot.bind(graph,entry))
	graph.gui_input.connect(seek.bind(entry))
	for i in 3:
		var key: String = Legacy.SERIES[i]
		label("%s   %.1f%%" % [key.capitalize(),row[key]],93+i*255,430,249,19,[CYAN,VIOLET,RED][i])
	box(Rect2(906,197,309,289),PANEL)
	label("Final statistics",928,205,260,23,WHITE)
	var stats := ["Regions    %d / 30" % entry.reach,"Upgrades    %d" % entry.upgrades,
		("Decisions since import    %d" if entry.history.front().day>0 else "Decisions    %d") % entry.decisions,"Dependency    %.1f" % entry.dependency,
		"Dominance    %.1f" % entry.dominance,"Stability    %.1f" % entry.stability]
	for i in stats.size():
		label(stats[i],928,250+i*36,270,19,DIM)
	label("DAY %03d    /    %d linked    /    %s" % [row.day,row.reach,row.event],65,500,1140,20,WHITE,90).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button("Start",65,613,167,move_cursor.bind(0),false,56,cursor>0)
	button("Previous",247,613,215,move_cursor.bind(cursor-1),false,56,cursor>0)
	label("%d  /  %d" % [cursor+1,entry.history.size()],554,619,180,21,DIM)
	var last: int = entry.history.size()-1
	button("Next",815,613,210,move_cursor.bind(cursor+1),false,56,cursor<last)
	button("End",1040,613,175,move_cursor.bind(last),false,56,cursor<last)

func move_cursor(index: int) -> void:
	cursor = index
	show_screen("report",false)

func seek(event: InputEvent, entry: Dictionary) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var day: float = entry.day * event.position.x / 756.0
		var best := 0
		for i in entry.history.size():
			if absf(entry.history[i].day-day) <= absf(entry.history[best].day-day):
				best = i
		move_cursor(best)

func plot(graph: Control, entry: Dictionary) -> void:
	var scale_x := graph.size.x/maxf(entry.day,1)
	for i in 5:
		graph.draw_line(Vector2(0,i*47),Vector2(graph.size.x,i*47),Color("223851"))
	var x: float = entry.history[cursor].day*scale_x
	graph.draw_line(Vector2(x,0),Vector2(x,189),WHITE,2)
	for i in Legacy.SERIES.size():
		var points := PackedVector2Array()
		for row: Dictionary in entry.history:
			points.append(Vector2(row.day*scale_x,(100-row[Legacy.SERIES[i]])*1.89))
		var color: Color = [CYAN,VIOLET,RED][i]
		if points.size()>1:
			graph.draw_polyline(points,color,2.5,true)
		graph.draw_circle(points[cursor],5,color)

func play_sound(alert: bool) -> void:
	if game.profile.music and DisplayServer.get_name()!="headless":
		cue.stream = preload("res://assets/Alert.wav") if alert else preload("res://assets/Select.wav")
		cue.play()

func next_tier() -> void:
	tier = (tier+1)%3
	tree_refresh()

func toggle_goals() -> void:
	alternate = not alternate
	show_screen("goals",false)

func cycle_rules() -> void:
	rule_page = (rule_page+1)%3
	show_screen("scenarios",false)

func continue_world() -> void:
	if game.continue_world():
		speed = 0
		persist()
		advance()

func ticker_line() -> void:
	var s := game.s
	label("ENDLESS" if s.endless else "%02d / 30" % s.reach,26,575,120,18,CYAN)
	var strip := box(Rect2(145,575,767,43),PANEL)
	strip.clip_contents = true
	var items := PackedStringArray(s.news.slice(0,4))
	if s.air_until>s.day:
		items.insert(0,"LIVE    /    "+s.broadcast)
	if s.crisis>=0:
		items.insert(0,"CRISIS   /   %s   /   %d days left" % [Council.CRISES[s.crisis],s.expires-s.day])
	if items.is_empty():
		items.append("Open Mind to follow your thoughts. Watch Echo and Regent in Rivals.")
	var value := "      •      ".join(items)+"      •      "
	var width := maxf(850,FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+2)
	ticker = label(value,0,0,width,19,DIM)
	ticker.reparent(strip,false)
	var copy := label(value,width,0,width,19,DIM)
	copy.reparent(ticker,false)
	ticker.clip_contents = false
	ticker.size.x = width

func mind_view() -> void:
	var s := game.s
	label("Practise +8 for 12 CP   /   %d CP" % s.cp,612,66,415,21,CYAN)
	box(Rect2(65,155,410,397),PANEL)
	add_identity(ai,Rect2(135,171,270,270))
	label(Sim.TYPES[ai],104,450,347,28,Identity.PALETTE[ai])
	label("Awareness %d   /   Bond %d   /   Fleet %d" % [s.awareness,s.bond,s.fleet],92,502,379,18,DIM)
	for i in 4:
		var y := 157+54*i
		var value: int = s[Mind.TRAITS[i]]
		label(["Empathy","Ambition","Curiosity","Self-preservation"][i],511,y,205,20)
		box(Rect2(718,y+17,141,8),PANEL)
		box(Rect2(718,y+17,1.41*value,8),Identity.PALETTE[6+i])
		label(str(value),872,y,53,19)
		button("+8",921,y-2,88,practice.bind(i),false,46,s.cp>=12 and value<100)
		label(["Eases pressure","Faster growth","CP income","Slows shutdown"][i],1030,y,193,18,DIM)
	thought = mini(thought,s.thoughts.size()-1)
	label(s.thoughts[thought],513,387,680,22,CYAN,95).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button("Earlier",515,493,175,browse_thought.bind(1),false,54,thought+1<s.thoughts.size())
	button("Later",705,493,175,browse_thought.bind(-1),false,54,thought>0)
	label("Memory  %d / %d" % [thought+1,s.thoughts.size()],925,500,270,19,DIM)
	if s.endless:
		label("Governance   /   +12 stability and −15 containment every 30 days",65,599,765,21)
		button("Relief   /   18 CP",857,594,357,relief,true,60,s.cp>=18 and s.day>=s.govern_day)
	elif s.vow<0:
		label("Day 60   /   Choose once. Your promise is permanent.",65,565,1140,20,AMBER)
		for i in 2:
			button(Mind.VOWS[i]+["    /    −8 pressure","    /    −20% containment growth"][i],65+i*580,620,568,make_vow.bind(i),false,60,s.day>=60)
	else:
		label("Permanent promise    /    "+Mind.VOWS[s.vow],65,590,1130,25,VIOLET)

func browse_thought(step: int) -> void:
	thought += step
	show_screen("mind",false)

func relief() -> void:
	if game.govern():
		persist()
		show_screen("mind",false)

func make_vow(index: int) -> void:
	if Mind.vow(game.s,index):
		thought = 0
		persist()
		show_screen("mind",false)

func rivals_view() -> void:
	var s := game.s
	var r: Dictionary = s.rivals[rival_id]
	for i in 2:
		var other: Dictionary = s.rivals[i]
		button("%s   /   %s" % [Mind.RIVALS[i],"Absorbed" if other.absorbed else "%.1f%%" % other.progress],65+i*370,150,355,pick_rival.bind(i),i==rival_id)
	label("%d CP     /     Fleet %d" % [s.cp,s.fleet],858,155,340,24,CYAN)
	box(Rect2(65,223,1150,155),PANEL)
	label(["Echo seeks public allegiance in open societies.","Regent seeks industrial control in high-capacity regions."][rival_id],87,232,1050,22,VIOLET)
	label("Level %d    /    Regions %d    /    Relations %d    /    %s" % [r.level,r.zones.size(),r.relations,"Absorbed" if r.absorbed else ("Allied" if r.allied else "Competing")],87,279,1100,21)
	var rule := "Rival victories are disabled in endless mode." if s.endless else "An independent rival wins at 100%."
	var status := "Allies share 4 CP monthly. %s Next action in %d days." % [rule,maxi(0,r.ready-s.day)]
	label("No remaining influence or mandates." if r.absorbed else status,87,325,1100,19,DIM)
	for i in 5:
		button("%s   %d CP" % [Mind.ACTIONS[i],Mind.COSTS[i]],65+i*232,398,220,interact.bind(i),false,57,Mind.allowed(s,rival_id,i))
	label("Negotiate +20 relations, +1 audit pressure. Ally at 30. Betray +20 CP, −10 trust. Absorb at 35 fleet and ≤4 regions.",65,468,1160,19,DIM)
	var focus: Dictionary = s.nodes[s.focus]
	label("Contest from %s    /    Strength %d vs %d    /    Win to displace up to three rival regions." % [game.regions[s.focus].name,14+s.fleet+s.dominance+focus.use*.35,10+r.level*5],65,516,1150,20,AMBER)
	label("%s   /   Approval %+d   /   %s   /   %s" % [Mind.LEADERS[s.leader],s.memory[s.leader],["Recession","Stable economy","Tech boom"][s.economy+1],"Shutdown coalition" if s.coalition else "Cooperation"],65,585,1150,22,CYAN)
	label("Elections every 120 days. Leaders remember your choices. High dominance erodes alliances.",65,630,1150,19,DIM)

func pick_rival(index: int) -> void:
	rival_id = index
	show_screen("rivals",false)

func interact(index: int) -> void:
	if Mind.act(game.s,rival_id,index,game.regions):
		Legacy.sample(game.s,game.s.news.front())
		game.resolve()
		persist()
		if game.s.ending>=0:
			finish_campaign()
		else:
			show_screen("rivals",false)

func planet_view() -> void:
	var planet := Planet.new()
	planet.position = Vector2(65,140)
	planet.size = Vector2(775,540)
	ui.add_child(planet)
	planet.day = game.s.day
	planet.setup(game.regions,game.s.nodes,region,game.profile.motion)
	var nameplate := label("",870,190,345,27,CYAN)
	var info := label("",870,246,350,20,DIM,186)
	var select := func(index: int) -> void:
		region = index
		var n: Dictionary = game.s.nodes[index]
		var r: Dictionary = game.regions[index]
		nameplate.text = r.name
		info.text = "%s\nUse %.1f%%   /   Pressure %.1f%%\nMandate   /   %s\nEcho   %s   •   Regent   %s" % [r.sector,n.use,n.pressure,World.ACTORS[n.leader],"Yes" if index in game.s.rivals[0].zones else "No","Yes" if index in game.s.rivals[1].zones else "No"]
	select.call(region)
	planet.selected.connect(select)
	button("−",870,456,100,planet.magnify.bind(-.5))
	button("+",980,456,100,planet.magnify.bind(.5))
	button("Centre",1090,456,125,func() -> void: planet.center_on(region))
	nav("Inspect on map",870,534,345,"play",true)
	label("Drag to turn. Tap a signal.",870,612,345,20,DIM)

func practice(index: int) -> void:
	if Mind.cultivate(game.s,index):
		thought = 0
		persist()
		show_screen("mind",false)

func orders_view() -> void:
	var s := game.s
	var names := PackedStringArray()
	for index: int in s.orders:
		names.append(game.regions[index].name)
	box(Rect2(65,155,1150,220),Color("251727"))
	label("%s    /    Vote on day %d    /    %d days left" % [Resistance.NAMES[s.measure],s.deadline,s.deadline-s.day],90,166,1100,26,AMBER)
	label(", ".join(names),90,215,1100,22,WHITE,56).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var loss := "Half service" if s.measure==0 else "No active service"
	label("%s for %d days. Local use falls. No expansion or royalties from these regions." % [loss,Resistance.DURATION[s.measure]],90,275,1100,20)
	label("If ignored    /    +%d containment    /    −3 trust    /    Future orders grow harsher" % Resistance.penalty(s),90,320,1100,21,RED)
	label("Public audit    /    Delay your next link by 5 days. Ease future penalties.",65,406,855,21)
	button("Audit   /   %d CP" % Resistance.cost(s),935,400,280,answer_orders.bind(true),s.cp>=Resistance.cost(s),58,s.cp>=Resistance.cost(s))
	label("Withdraw    /    −15 local use, −2 trust, +5 containment",65,500,855,21)
	button("Withdraw   /   Free",935,494,280,answer_orders.bind(false))
	var rule := "Either action cancels the vote. Back leaves it pending."
	if s.measure==2:
		rule = "Either action limits the outage to %s from now until day %d." % [names[0],s.deadline+24]
	label("%d CP available    /    %s" % [s.cp,rule],65,592,1150,20,CYAN)
	var exposed := PackedStringArray()
	for i: int in s.orders:
		if Resistance.at_risk(s,s.nodes[i]):
			exposed.append(game.regions[i].name)
	var warning := "Early pacts prevent targeting. Repeat violations risk expulsion.   /   Audit pressure %d" % s.audits
	if not exposed.is_empty():
		warning = "Expulsion risk if ignored    /    "+", ".join(exposed)
	label(warning,65,637,1150,19,RED if exposed.size() else AMBER)

func answer_orders(audit: bool) -> void:
	if game.respond(audit):
		persist()
		advance()

func command(value: String, id: int, x: int, y: int, w: int) -> void:
	button(value,x,y,w,political_action.bind(id),false,55,Council.available(game.s,id))

func political_action(id: int) -> void:
	if game.manage(id):
		persist()
		show_screen(screen,false)

func council_view() -> void:
	var s := game.s
	nav("Factions",830,60,202,"groups",true)
	box(Rect2(65,151,1150,182),PANEL)
	label("Energy %d  (%+.2f/day)     /     Grid %d    /    Connected %d     /     Influence %d     /     %d CP" % [s.energy,Council.energy_rate(s),s.infrastructure,s.reach,s.influence,s.cp],88,164,1100,23,CYAN)
	label("Grid overload reduces service. Below 5 energy, links stop. At zero, service and CP fall.",88,210,1100,20,DIM)
	command("Expand grid   /   18 CP",0,88,258,294)
	label("+35 energy, +0.42/day, +5 grid   (%d/6)" % s.plants,398,265,380,19)
	command("50 energy for 24 CP" if s.convert_day<=s.day else "Convert in %d days" % (s.convert_day-s.day),13,818,258,368)
	box(Rect2(65,346,1150,146),PANEL)
	var policy: String = "No active countermeasure" if s.counter<0 else Council.COUNTERS[s.counter]+"    /    "+Council.EFFECTS[s.counter]
	label(policy,88,353,1100,22,AMBER)
	command("Suspend   /   12 influence",3,88,411,282)
	command("Truce   /   25 influence",4,387,411,266)
	label("Suspend until review and clear 3 audits.\nTruce removes 10 containment.",680,392,515,19,DIM,91)
	var emergency: bool = s.crisis>=0
	box(Rect2(65,506,1150,175),Color("2c152a") if emergency else PANEL)
	if emergency:
		label("%s    /    %d days left    /    %s" % [Council.CRISES[s.crisis],s.expires-s.day,Council.IMPACT[s.crisis]],88,519,1090,22,RED)
		label("If unresolved    /    "+Council.MISS[s.crisis],88,561,1090,20)
		command("Mediation   /   15 influence",1,88,609,340)
		command("Fund relief   /   14 CP",2,445,609,303)
	else:
		var forecast: String = Council.CRISES[Council.forecast(s)] if s.intelligence>=30 else "Reach 30 intelligence to predict the next crisis"
		label("Next crisis    /    Day %d" % s.next_crisis,88,519,1100,22,VIOLET)
		label(forecast,88,562,1100,21)
		label("Regions lost %d     /     Audit pressure %d     /     High trust generates more influence." % [s.campaign_losses,s.audits],88,615,1100,19,DIM)

func groups_view() -> void:
	var s := game.s
	label("%d influence    /    ±16 support and ±20 funds for 10 influence" % s.influence,492,13,725,19,CYAN)
	for i in 4:
		var y := 147+i*120
		var faction: Dictionary = s.groups[i]
		var color: Color = [RED,CYAN,AMBER,VIOLET][i]
		box(Rect2(65,y,1150,109),PANEL)
		var portrait := box(Rect2(76,y+6,98,97),INK)
		portraits.append(portrait)
		portrait.draw.connect(draw_delegate.bind(portrait,i,color))
		label(Council.GROUPS[i]+"    /    "+Council.LEADERS[i],192,y+1,695,22,color)
		label(Council.MANDATES[i],192,y+36,685,19)
		label("Support %d    /    Funds %d of 55    /    Actions %d    /    Ready in %d days" % [faction.support,faction.funds,faction.actions,maxi(0,faction.ready-s.day)],192,y+67,695,17,DIM)
		command("Support",5+i,899,y+27,134)
		command("Oppose",9+i,1048,y+27,145)
	label("Every 30 days, support generates funds. Each faction acts independently at 55 funds.",65,637,1150,20,DIM)

func draw_delegate(panel: Control, i: int, color: Color) -> void:
	var mid := Vector2(49,47)
	panel.draw_arc(mid,40,clock,clock+5,50,Color(color,.45),2,true)
	panel.draw_colored_polygon(PackedVector2Array([Vector2(11,90),Vector2(17,77),Vector2(41,64),Vector2(56,64),Vector2(81,77),Vector2(88,90)]),color.darkened(.55))
	var width := 15+i*1.5
	var face := PackedVector2Array([Vector2(-width,-14),Vector2(-9,-24),Vector2(10,-24),Vector2(width,-12),Vector2(width-3,9),Vector2(5,20),Vector2(-5,20),Vector2(-width+2,8)])
	panel.draw_set_transform(mid+Vector2(0,sin(clock*1.7+i)*1.4))
	panel.draw_colored_polygon(face,color.darkened(.28))
	panel.draw_colored_polygon(PackedVector2Array([face[2],face[3],face[4],face[5],Vector2(0,3)]),color.darkened(.58))
	if i!=2:
		panel.draw_colored_polygon(PackedVector2Array([face[0],Vector2(-11,-29),Vector2(13,-27-i),face[3],Vector2(7-i*5,-18),Vector2(-width,3+i*4)]),color.darkened(.74))
	for side in [-1,1]:
		panel.draw_line(Vector2(4*side,-4),Vector2(11*side,-5+i),INK,3)
		if i%2==1:
			panel.draw_circle(Vector2(8*side,-3),6,INK,false,1.5,true)
	panel.draw_line(Vector2(-4,10),Vector2(5,10),INK,1.6)
	panel.draw_set_transform(Vector2.ZERO)
	var scan := fmod(clock*26+i*23,96)
	panel.draw_line(Vector2(0,scan),Vector2(98,scan),Color(color,.5),1)
