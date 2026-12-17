extends RefCounted

const MODES := ["Network","Adoption","Pressure"]
const SIZE := Vector2i(224,108)
var image := Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_R8)
var texture := ImageTexture.create_from_image(image)
var samples: Array[PackedVector3Array] = []

# Cache local footprints. Only nearby pixels change when a region's reading changes.
func build(points: PackedVector2Array) -> void:
	for uv in points:
		var center := uv*Vector2(SIZE)
		var footprint := PackedVector3Array()
		for y in range(maxi(0,int(center.y)-16),mini(SIZE.y,int(center.y)+17)):
			for x in range(maxi(0,int(center.x)-16),mini(SIZE.x,int(center.x)+17)):
				var d := center.distance_to(Vector2(x+.5,y+.5))
				if d < 16:
					footprint.append(Vector3(x,y,1-smoothstep(2,16,d)))
		samples.append(footprint)

func update(nodes: Array, mode: int) -> void:
	image.fill(Color.BLACK)
	for i in nodes.size():
		var value: float = nodes[i].use if mode==1 else nodes[i].pressure
		if value <= 0:
			continue
		for sample_point in samples[i]:
			var x := int(sample_point.x)
			var y := int(sample_point.y)
			var weight := sample_point.z*value*.01
			if image.get_pixel(x,y).r < weight:
				image.set_pixel(x,y,Color(weight,0,0))
	texture.update(image)
