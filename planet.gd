extends Control

signal selected(index: int)

var day := 0
var yaw := 0.0
var pitch := 0.0
var zoom := 1.0
var clock := 0.0
var motion := true
var dragging := false
var travel := 0.0
var current := 0
var regions: Array
var nodes: Array
var surface := ShaderMaterial.new()
var pins := Control.new()

func setup(data: Array, states: Array, focus: int, animate: bool) -> void:
	regions = data
	nodes = states
	motion = animate
	clip_contents = true
	var globe := ColorRect.new()
	globe.size = size
	globe.mouse_filter = MOUSE_FILTER_IGNORE
	surface.shader = preload("res://planet.gdshader")
	surface.set_shader_parameter("atlas",preload("res://assets/atlas.png"))
	globe.material = surface
	add_child(globe)
	pins.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pins)
	pins.draw.connect(draw_nodes)
	center_on(focus)
	mouse_default_cursor_shape = CURSOR_DRAG

func center_on(index: int) -> void:
	current = index
	yaw = deg_to_rad(regions[index].lon)
	pitch = deg_to_rad(regions[index].lat)
	refresh()

func magnify(delta: float) -> void:
	zoom = clampf(zoom+delta,1,3)
	refresh()

func refresh() -> void:
	surface.set_shader_parameter("axis",Vector3(yaw,pitch,zoom))
	surface.set_shader_parameter("clock",clock)
	pins.queue_redraw()

func _process(delta: float) -> void:
	if motion:
		clock += delta
		if not dragging and zoom==1 and travel==0:
			yaw += delta*.035
		refresh()

# Orthographic coordinates share the shader's longitude and tilt.
func project(index: int) -> Vector3:
	var lon := deg_to_rad(regions[index].lon)-yaw
	var lat := deg_to_rad(regions[index].lat)
	var p := Vector3(sin(lon)*cos(lat),-sin(lat),cos(lat)*cos(lon)).rotated(Vector3.RIGHT,-pitch)
	return Vector3(size.x*.5+p.x*240*zoom,size.y*.5+p.y*240*zoom,p.z)

func draw_nodes() -> void:
	for i in regions.size():
		var v := project(i)
		if v.z<=0:
			continue
		var point := Vector2(v.x,v.y)
		var color := Color("53f5ff") if nodes[i].use>0 else Color("7991bc")
		if nodes[i].closed>day:
			color = Color("ff577a")
			pins.draw_circle(point,11,color,false,2,true)
		elif nodes[i].use>0:
			for j in 15:
				var dot := point+Vector2.from_angle(j*2.4)*sqrt(j+1)*3*zoom
				pins.draw_circle(dot,1.4,Color(1,.8,.45,(.7+.3*sin(clock*3+j))*nodes[i].use*.01))
			var src: int = nodes[i].source
			if src>=0 and nodes[src].closed<=day:
				var other := project(src)
				if other.z>0:
					var end := Vector2(other.x,other.y)
					pins.draw_line(point,end,Color(color,.5),1.5,true)
					pins.draw_circle(point.lerp(end,fmod(clock*.35,1)),2,Color.WHITE)
		pins.draw_circle(point,7,Color("030a17"))
		pins.draw_circle(point,4.5,color)
		if current==i:
			pins.draw_circle(point,13,Color.WHITE,false,2,true)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and dragging:
		travel += event.relative.length()
		yaw -= event.relative.x/(240*zoom)
		pitch = clampf(pitch+event.relative.y/(240*zoom),-PI*.5,PI*.5)
		refresh()
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			magnify(.5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.5)
		if event.button_index!=MOUSE_BUTTON_LEFT:
			return
		dragging = event.pressed
		if dragging:
			travel = 0
		elif travel<9:
			var best := 32.0
			for i in regions.size():
				var p := project(i)
				var distance := Vector2(p.x,p.y).distance_to(event.position)
				if p.z>0 and distance<best:
					current = i
					best = distance
			travel = 1
			selected.emit(current)
			refresh()
