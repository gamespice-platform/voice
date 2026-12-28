@tool
class_name GSVoiceCodecAdpcm
extends GSVoiceCodec

## IMA ADPCM: four bits a sample, a quarter of PCM's bandwidth, and the default codec.
##
## At 24 kHz, 4 talkers relayed to 19 listeners is 3.6 MB/s on PCM and 900 kB/s here. It is stateful, so each speaker needs their own instance ([method GSVoiceCodec.instance_for]), and each packet carries a 4-byte starting state so one lost packet recovers on the next. Costs slight hiss on quiet passages.

## The Rust loops, which own the predictor and step index, null without GameSpice Sim. See [GSVoiceNative].
var _native: RefCounted = GSVoiceNative.make()


func id() -> StringName:
	return &"adpcm"


func is_stateful() -> bool:
	return true


func reset() -> void:
	if _native != null:
		_native.call(&"reset")  # perf-lint: allow dynamic_call optional native class, once a talk spurt


func duplicate_codec() -> GSVoiceCodec:
	# A real copy every time: speakers sharing an instance interleave predictors into noise.
	# Not this class's own name: a script naming itself, loaded after its base, cuts 4.7.2's exit
	# teardown short (docs/gdscript-hazards.md, "A script that names itself").
	return new()


func bytes_for(sample_count: int) -> int:
	# Four bytes of state, then one nibble a sample rounded up to whole bytes.
	return 4 + int((sample_count + 1) / 2)


func encode(samples: PackedFloat32Array) -> PackedByteArray:
	if _native == null:
		return PackedByteArray()
	return _native.call(&"adpcm_encode", samples)  # perf-lint: allow dynamic_call optional native class, one call a frame


func decode(bytes: PackedByteArray, sample_count: int) -> PackedFloat32Array:
	if _native == null:
		return silence(sample_count)
	return _native.call(&"adpcm_decode", bytes, sample_count)  # perf-lint: allow dynamic_call optional native class, one call a frame
