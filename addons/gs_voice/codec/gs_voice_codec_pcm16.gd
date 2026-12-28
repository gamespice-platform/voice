@tool
class_name GSVoiceCodecPcm16
extends GSVoiceCodec

## Linear 16-bit PCM: exact, stateless, twice the bandwidth.
##
## The reference every codec is checked against (round trip within one quantisation step); fine on a LAN.

## The Rust loops, null without GameSpice Sim. See [GSVoiceNative].
var _native: RefCounted = GSVoiceNative.make()


func id() -> StringName:
	return &"pcm16"


func encode(samples: PackedFloat32Array) -> PackedByteArray:
	if _native == null:
		return PackedByteArray()
	return _native.call(&"pcm_encode", samples)  # perf-lint: allow dynamic_call optional native class, one call a frame


func decode(bytes: PackedByteArray, sample_count: int) -> PackedFloat32Array:
	if _native == null:
		return silence(sample_count)
	return _native.call(&"pcm_decode", bytes, sample_count)  # perf-lint: allow dynamic_call optional native class, one call a frame


func bytes_for(sample_count: int) -> int:
	return sample_count * 2


func duplicate_codec() -> GSVoiceCodec:
	# Stateless, so one instance can serve every stream. Returned as itself rather than as
	# a copy to keep the allocation out of the per-speaker path.
	return self
