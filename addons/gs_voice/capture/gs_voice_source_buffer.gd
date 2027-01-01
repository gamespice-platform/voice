@tool
class_name GSVoiceSourceBuffer
extends GSVoiceSource

## A source fed by hand, for tests, bots and recording playback.
##
## The headless suite runs on this class: samples written here come out of a [GSVoiceSinkBuffer] with no audio device.

var _pending: PackedFloat32Array = PackedFloat32Array()
var _running: bool = false

## Set to loop [member _pending] for ever, so a bot can talk indefinitely off one second
## of samples.
var loop: bool = false
var _loop_source: PackedFloat32Array = PackedFloat32Array()


func start() -> GSResult:
	_running = true
	return GSResult.success(true)


func stop() -> void:
	_running = false


func is_running() -> bool:
	return _running


## Queues samples to be read out a frame at a time.
func write(samples: PackedFloat32Array) -> void:
	_pending.append_array(samples)
	if loop and _loop_source.is_empty():
		_loop_source = samples.duplicate()


func has_frame(sample_count: int) -> bool:
	return GSSimVoiceCapture.source_has(self, sample_count)


func read_frame(sample_count: int) -> PackedFloat32Array:
	return GSSimVoiceCapture.source_read(self, sample_count)


func available() -> int:
	return _pending.size()


func clear() -> void:
	_pending = PackedFloat32Array()


func describe() -> Dictionary:
	return {"source": "buffer", "pending": _pending.size(), "loop": loop}



## A sine wave, the one signal whose codec round-trip error can be measured.
# hot-script: rules runs when its definition is built or on an event. Per-tick work here: WRITE IT IN RUST.
static func tone(
	frequency: float, seconds: float, rate: int, amplitude: float = 0.5
) -> PackedFloat32Array:
	var count := int(float(rate) * seconds)
	var out := PackedFloat32Array()
	out.resize(count)

	for i in range(count):
		out[i] = sin(TAU * frequency * float(i) / float(rate)) * amplitude

	return out


## Deterministic noise for a codec's worst case.
##
## Seeded, so a codec test never fails one run in fifty.
# hot-script: rules runs when its definition is built or on an event. Per-tick work here: WRITE IT IN RUST.
static func noise(
	seconds: float, rate: int, amplitude: float = 0.5, seed_value: int = 12345
) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var count := int(float(rate) * seconds)
	var out := PackedFloat32Array()
	out.resize(count)

	for i in range(count):
		out[i] = rng.randf_range(-amplitude, amplitude)

	return out


## Silence, for testing that a gate stays shut.
static func silence(seconds: float, rate: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(float(rate) * seconds))
	out.fill(0.0)
	return out
