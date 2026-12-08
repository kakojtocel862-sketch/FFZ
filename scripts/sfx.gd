extends RefCounted
class_name Sfx

static var _cache: Dictionary = {}

static func stream(sound: String) -> AudioStreamWAV:
	if _cache.has(sound):
		return _cache[sound]
	var s := _build(sound)
	_cache[sound] = s
	return s

static func play(parent: Node, sound: String, db: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream(sound)
	p.volume_db = db
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

static func play_at(parent: Node3D, sound: String, db: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(sound)
	p.volume_db = db
	p.unit_size = 12.0
	p.max_distance = 45.0
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

static func _build(sound: String) -> AudioStreamWAV:
	var rate := 22050
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sound)
	var buf := PackedFloat32Array()
	var dur := 0.15
	var gun := false
	var low := 120.0
	var decay := 30.0
	match sound:
		"pistol":
			gun = true; dur = 0.18; low = 130.0; decay = 30.0
		"smg":
			gun = true; dur = 0.1; low = 160.0; decay = 45.0
		"rifle":
			gun = true; dur = 0.24; low = 95.0; decay = 22.0
		"shotgun":
			gun = true; dur = 0.36; low = 70.0; decay = 14.0
		"sniper":
			gun = true; dur = 0.5; low = 60.0; decay = 10.0
		"explosion":
			dur = 0.8; low = 42.0; decay = 6.0
		"hit":
			dur = 0.05; low = 900.0; decay = 90.0
		"headshot":
			dur = 0.09; low = 1200.0; decay = 70.0
		"reload":
			dur = 0.16; low = 500.0; decay = 60.0
		"empty":
			dur = 0.05; low = 300.0; decay = 80.0
		"pickup":
			dur = 0.22; low = 600.0; decay = 18.0
		"hurt":
			dur = 0.25; low = 90.0; decay = 20.0
		"growl":
			dur = 0.6; low = 55.0; decay = 5.0
		"zdie":
			dur = 0.45; low = 70.0; decay = 8.0
		"wave":
			dur = 0.9; low = 85.0; decay = 4.0
		"buy":
			dur = 0.18; low = 700.0; decay = 25.0
		"swing":
			dur = 0.14; low = 400.0; decay = 40.0
	var count := int(dur * rate)
	buf.resize(count)
	for i in count:
		var t := float(i) / float(rate)
		var env := exp(-t * decay)
		var noise := rng.randf_range(-1.0, 1.0)
		var tone := sin(TAU * low * t) * 0.5
		var v := 0.0
		if gun:
			v = noise * env * 0.85 + tone * exp(-t * decay * 1.6) * 0.7
			if i < 20:
				v += noise * (1.0 - float(i) / 20.0) * 0.8
		elif sound == "explosion":
			v = noise * env * 0.9 + sin(TAU * low * t) * exp(-t * 3.0) * 0.8
		elif sound == "pickup" or sound == "buy":
			var f := low + t * 900.0
			v = sin(TAU * f * t) * env * 0.5
		elif sound == "growl":
			v = noise * env * 0.35 + sin(TAU * (low + sin(t * 18.0) * 12.0) * t) * env * 0.5
		elif sound == "wave":
			v = sin(TAU * low * t) * env * 0.4 + sin(TAU * 128.0 * t) * env * 0.3
		elif sound == "zdie":
			var f2 := low + t * 30.0
			v = sin(TAU * f2 * t) * env * 0.5 + noise * env * 0.25
		else:
			v = noise * env * 0.5 + tone * env * 0.5
		buf[i] = clampf(v, -1.0, 1.0)
	return _to_wav(buf, rate)

static func _to_wav(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(samples[i] * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w
