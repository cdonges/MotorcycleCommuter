extends RefCounted

const SAMPLE_RATE := 22050

static var engine_sound: AudioStreamWAV
static var brake_sound: AudioStreamWAV
static var crash_sound: AudioStreamWAV
static var siren_sound: AudioStreamWAV


static func engine() -> AudioStreamWAV:
	if engine_sound != null:
		return engine_sound
	var frames := SAMPLE_RATE / 4
	var data := PackedByteArray()
	data.resize(frames * 2)
	for i in frames:
		var phase := TAU * 48.0 * float(i) / SAMPLE_RATE
		var sample := 0.38 * sin(phase) + 0.20 * sin(phase * 2.0) + 0.12 * sin(phase * 4.0) + 0.06 * sin(phase * 6.0)
		data.encode_s16(i * 2, roundi(sample * 32767.0))
	engine_sound = _wave(data, true)
	return engine_sound


static func brake() -> AudioStreamWAV:
	if brake_sound != null:
		return brake_sound
	var frames := SAMPLE_RATE / 2
	var data := PackedByteArray()
	data.resize(frames * 2)
	var random := RandomNumberGenerator.new()
	random.seed = 117
	var filtered := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		filtered = 0.75 * filtered + 0.25 * random.randf_range(-1.0, 1.0)
		var edge := minf(1.0, minf(float(i), float(frames - 1 - i)) / (SAMPLE_RATE * 0.015))
		var sample := edge * (0.25 * filtered + 0.14 * sin(TAU * 740.0 * t) + 0.06 * sin(TAU * 1250.0 * t))
		data.encode_s16(i * 2, roundi(sample * 32767.0))
	brake_sound = _wave(data, true)
	return brake_sound


static func crash() -> AudioStreamWAV:
	if crash_sound != null:
		return crash_sound
	var frames := int(SAMPLE_RATE * 0.9)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var random := RandomNumberGenerator.new()
	random.seed = 731
	var filtered := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		filtered = 0.75 * filtered + 0.25 * random.randf_range(-1.0, 1.0)
		var envelope := (1.0 - exp(-t * 100.0)) * exp(-t * 5.0)
		var sample := envelope * (0.7 * filtered + 0.32 * sin(TAU * 65.0 * t) + 0.16 * sin(TAU * 137.0 * t))
		data.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	crash_sound = _wave(data, false)
	return crash_sound


## A rising and falling wail. It holds a whole number of cycles per sweep, so
## the loop has no click.
static func siren() -> AudioStreamWAV:
	if siren_sound != null:
		return siren_sound
	var sweep := 1.2
	var frames := int(SAMPLE_RATE * sweep)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	for i in frames:
		var t := float(i) / SAMPLE_RATE
		var frequency := 900.0 + 400.0 * sin(TAU * t / sweep)
		phase += TAU * frequency / SAMPLE_RATE
		var sample := 0.5 * sin(phase) + 0.2 * sin(phase * 2.0) + 0.08 * sin(phase * 3.0)
		data.encode_s16(i * 2, roundi(clampf(sample, -1.0, 1.0) * 32767.0))
	siren_sound = _wave(data, true)
	return siren_sound


static func _wave(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = data.size() / 2
	return stream
