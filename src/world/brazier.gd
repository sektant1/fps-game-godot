extends "res://src/render/geometry.gd"

const Air = preload("res://src/render/atmosphere.gd")
var light := OmniLight3D.new()
var age := 0.0


func _ready():
	var steel = Color("3d3330")
	var band = Color("1b2023")
	var body = put(self, StaticBody3D.new(), Vector3.UP * .39)
	solid(body, Vector3(.65, .78, .65))
	drum(self, Vector3.UP * .34, .333, .299, .66, steel, false, 32)
	for h in [.055, .283, .637, .827]:
		var radius = .31 + h * .056
		drum(self, Vector3.UP * h, radius, radius, .039, band, false, 32)
	for i in 24:
		var a = TAU * i / 24
		var post = box(
			self, Vector3(.33 * sin(a), .728, .33 * cos(a)), Vector3(.054, .183, .03), steel
		)
		post.rotation.y = a
	drum(self, Vector3.UP * .74, .294, .298, .169, Color("fd5e14"), true, 32)
	for i in 7:
		var log = box(
			self,
			Vector3(.14 * sin(i * 2.4), .845 + .01 * i, .14 * cos(i * 2.4)),
			Vector3(.115, .09, .324),
			Color("39251c")
		)
		log.rotation = Vector3(.14 * sin(i), i * 2.4, .07)
	for i in 3:
		Air.stream(
			self,
			Vector3((i - 1) * .122, .861, .07 * sin(3.8 * i)),
			Color(1, 1, 1, .79),
			.46,
			.64,
			13,
			false,
			true
		)
	Air.stream(self, Vector3.UP * 1.28, Color(.46, .48, .53, .26), 2.2, 3.2, 32)
	Air.coals(self, Vector3.UP * .91)
	put(self, light, Vector3.UP * 1.3)
	light.light_color = Color("ff8536")
	light.omni_range = 4.3
	light.omni_attenuation = 1.16


func _process(dt):
	age += dt
	light.light_energy = 3.1 + .31 * sin(age * 14) + .26 * sin(age * 27.8) + .18 * cos(age * 6.1)
	light.position.x = -.06 + .065 * cos(age * 8.5)
