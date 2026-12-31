extends Node

const RATE := 24000
var foot := AudioStreamPlayer.new()
var casing: AudioStreamWAV
var last_step := 0


func _ready():
	add_child(foot)
	foot.stream = _contact(false)
	casing = _contact(true)


func walk(stride: float, player):
	var step := floori(stride / PI)
	if step == last_step:
		return
	last_step = step
	if not player.is_on_floor() or player.sliding:
		return
	foot.volume_db = (-15 if player.sprinting else -20) - 5 * player.stance
	foot.pitch_scale = (1.03 if step % 2 else 0.94) - 0.07 * player.stance
	foot.play()


func track_case(body: RigidBody3D):
	body.contact_monitor = true
	body.max_contacts_reported = 1
	body.body_entered.connect(_clink.bind(body), CONNECT_ONE_SHOT)


func _clink(_other: Node, body: RigidBody3D):
	var sound := AudioStreamPlayer3D.new()
	add_child(sound)
	sound.global_position = body.global_position
	sound.stream = casing
	sound.pitch_scale = 1.0 + 0.05 * sin(body.position.z * 9.0)
	sound.volume_db = -16
	sound.unit_size = 2
	sound.finished.connect(sound.queue_free)
	sound.play()


static func _wav(data: PackedByteArray, stereo := false) -> AudioStreamWAV:
	var sample := AudioStreamWAV.new()
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = RATE
	sample.stereo = stereo
	sample.data = data
	return sample


static func _contact(metal: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 147
	var pcm := PackedByteArray()
	pcm.resize(14400)
	var low := 0.0
	for i in 7200:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		low += 0.09 * (noise - low)
		var value := 0.0
		if metal:
			var ring := sin(t * TAU * 3517) + 0.55 * sin(t * TAU * 5249)
			value = (ring * 0.47 + noise * 0.3) * exp(-28 * t)
			if t > 0.103:
				value += (ring + noise) * 0.18 * exp(-39 * (t - 0.103))
		else:
			value = (2.3 * low + 0.44 * sin(TAU * 88 * t)) * exp(-29 * t)
			value += (low + noise * 0.14) * exp(-32 * absf(t - 0.064))
		pcm.encode_s16(2 * i, int(29000 * tanh(value)))
	return _wav(pcm)


# Shared direct pressure wave, then separate left/right room and facade reflections.
static func report() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 881
	var dry := PackedFloat32Array()
	dry.resize(31200)
	var low := 0.0
	var mid := 0.0
	var phase := 0.0
	for i in dry.size():
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		low += 0.071 * (noise - low)
		mid += 0.42 * (noise - mid)
		phase += TAU * (57 + 164 * exp(-48 * t)) / RATE
		var crack := (noise - mid) * 1.65 * exp(-93 * t) + mid * 1.7 * exp(-27 * t)
		dry[i] = crack + (sin(phase) * 0.86 + low * 2.9) * exp(-18 * t)
	var pcm := PackedByteArray()
	pcm.resize(4 * dry.size())
	for channel in 2:
		var taps := [217, 527, 3900, 7320, 12411] if channel == 0 else [321, 676, 4351, 6779, 11610]
		var gains := [0.36, 0.23, 0.21, 0.15, 0.09]
		var air := 0.0
		var rumble := 0.0
		for i in dry.size():
			var t := float(i) / RATE
			var reflected := 0.0
			for j in taps.size():
				if i >= taps[j]:
					reflected += dry[i - taps[j]] * gains[j]
			air += 0.26 * (reflected - air)
			rumble += 0.05 * (rng.randf_range(-1, 1) - rumble)
			var tail := rumble * 1.8 * exp(-3.7 * t) * smoothstep(0.02, 0.09, t)
			var wave := tanh(dry[i] + air + tail) * (1.0 - smoothstep(1.0, 1.3, t))
			pcm.encode_s16(i * 4 + channel * 2, int(29600 * wave))
	return _wav(pcm, true)
