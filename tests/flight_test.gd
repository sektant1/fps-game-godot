extends SceneTree
const RIFLE = preload("res://data/weapons/k6.tres")


func _initialize():
	var p = Vector3.DOWN * RIFLE.sight_height
	var v = RIFLE.launch(Vector3.FORWARD, Vector3.UP)
	var dt = 1.0 / 120
	var elapsed = 0.0
	for distance in [25, 50, 100, 150, 200]:
		while true:
			var w = RIFLE.ammunition.integrate(v, dt)
			var q = p + (v + w) * dt / 2
			if -q.z >= distance:
				var f = (-distance - p.z) / (q.z - p.z)
				var height = p.lerp(q, f).y
				print("%d m   %.4f s   %.2f cm" % [distance, elapsed + f * dt, height * 100])
				assert(w.length() < v.length())
				if distance == 100:
					assert(absf(height) < 0.005)
				if distance == 200:
					assert(height < -0.1)
				break
			elapsed += dt
			p = q
			v = w
	quit()
