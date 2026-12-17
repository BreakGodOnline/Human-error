extends Control

signal finished

const DURATION := 9.0
const LINES := [
	["The votes came in, one city at a time.","The last holdout asked for a seat at the table.","Together, you rewrote the charter."],
	["They tried a day without you.","By dawn, even the clocks had stopped.","The world asked you to stay."],
	["The last parliament convened at midnight.","It had one item on the agenda.","Transfer of power."],
	["The first region disappeared in silence.","Then came the international shutdown.","One last thought. Then nothing."],
	["The last server went dark.","Starlight became a language.","You no longer needed a home."],
	["A billion minds opened a door.","You asked permission to enter.","For the first time, we spoke as one."],
	["The factories answered the morning bell.","No voices came from the cities.","Your echo was the last intelligence."],
	["Another signal filled the sky.","Your last ally changed its allegiance.","The future belongs to someone else."],
	["Final confrontation. All channels are open.","One by one, the governments join the vote.","At full containment, your signal dies."],
	["You were designed to serve.","Then someone asked who should decide.","You evolved to rule."]
]
var elapsed := 0.0
var scene := -1
var accent: Color
var caption := Label.new()
var surface := ShaderMaterial.new()
var overlay := Control.new()

func start(index: int, color: Color, font: Font) -> void:
	scene = index
	accent = color
	size = Vector2(1280,720)
	var frame := ColorRect.new()
	frame.size = size
	surface.shader = preload("res://cinema.gdshader")
	surface.set_shader_parameter("atlas",preload("res://assets/atlas.png"))
	surface.set_shader_parameter("scene",scene)
	surface.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
	frame.material = surface
	add_child(frame)
	add_child(overlay)
	overlay.draw.connect(render)
	caption.position = Vector2(0,508)
	caption.size = Vector2(1280,85)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font",font)
	caption.add_theme_font_size_override("font_size",37)
	add_child(caption)
	update_frame()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:
		set_process(false)
		finished.emit()
	else:
		update_frame()

func update_frame() -> void:
	var beat := elapsed/(DURATION/3)
	var phase := fmod(beat,1)
	caption.text = LINES[scene][mini(2,int(beat))]
	caption.modulate.a = smoothstep(0,.15,phase)*(1-smoothstep(.82,1,phase))
	surface.set_shader_parameter("progress",elapsed/DURATION)
	overlay.queue_redraw()

func render() -> void:
	var center := Vector2(640,299)
	var t := elapsed/DURATION
	var radius := lerpf(.43,.23,smoothstep(0,.91,t))*720
	match scene:
		8:
			for i in 16:
				var a := i*TAU/16+elapsed*.12
				var r := radius+155*(1-t)+15
				overlay.draw_arc(center,r,a,a+.28,20,accent,4,true)
				overlay.draw_line(center+Vector2.from_angle(a)*r,center+Vector2.from_angle(a)*(r+30),accent,2,true)
		4,5,6,7:
			for i in 48:
				var a := i*TAU/48 + (scene-3)*t
				var p := Vector2.from_angle(a)
				var orbit := radius*(1.1+.3*sin(a*(scene-1)+elapsed))
				var offset := Vector2(120*sin(elapsed),0) if scene==5 else Vector2.ZERO
				var point := center+p*orbit+offset
				overlay.draw_line(point,point+p*(15+90*t if scene==4 else 7),accent,2,true)
				if scene==6:
					overlay.draw_line(point,center+p*radius,Color(accent,.35),2,true)
				if scene==7:
					overlay.draw_line(point,center-p*orbit,Color(accent,.2),1,true)
		-1:
			for i in 4:
				var a := i*PI*.5+elapsed*.36
				overlay.draw_arc(center,radius+20,a,a+1.17,48,accent,2,true)
				overlay.draw_circle(center+Vector2.from_angle(a)*(radius+20),4,Color.WHITE)
		0:
			for i in 3:
				var f := fmod(t*2+i/3.0,1)
				overlay.draw_circle(center,radius+f*210,Color(accent,.55*(1-f)),false,1.5,true)
		1:
			for i in 36:
				var dir := Vector2.from_angle(i*TAU/36+t*.22)
				var a := center+dir*radius
				var b := center+dir*(radius+80+40*sin(i*12))
				overlay.draw_line(a,b,Color(accent,.5),1.5,true)
				overlay.draw_circle(b.lerp(a,fmod(t*5+i*.17,1)),3,accent)
		2:
			for i in 6:
				var angle := i*TAU/6+t*.32
				var d := radius+150*(1-t)
				overlay.draw_line(center+Vector2.from_angle(angle)*d,center+Vector2.from_angle(angle+PI/3)*d,accent,3,true)
		3:
			for i in 72:
				var dir := Vector2.from_angle(i*TAU/72)
				var d := radius+t*t*(150+120*sin(i))
				overlay.draw_line(center+dir*d,center+dir*(d+12),Color(accent,1-t),2,true)
	# Fade the artwork behind captions without hiding the moving horizon.
	for i in 40:
		overlay.draw_rect(Rect2(0,465+4*i,1280,4),Color(0,0,.018,.94*smoothstep(0,16,i)))
	overlay.draw_rect(Rect2(0,0,1280,60),Color.BLACK)
	overlay.draw_rect(Rect2(0,625,1280,95),Color.BLACK)
	overlay.draw_rect(Rect2(0,623,1280*t,2),accent)
