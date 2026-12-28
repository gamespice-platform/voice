@tool
class_name GSVoiceJitter
extends RefCounted

## One speaker's incoming frames, put back in order and handed out at a steady rate.
##
## Packets arrive reordered, late and missing, so frames are sorted by sequence ([method GSVoicePacket.sequence_delta] owns the 16-bit wrap), the oldest dropped past [member max_frames], and a gap is filled by fading the last frame out (silence clicks).

const CHANNEL := "voice.jitter"

## Frames buffered before playback starts, from [member GSVoiceConfig.jitter_ms].
var target_frames: int = 3:
	set(value):
		target_frames = value
		_tell(&"target_frames", value)

## Hard ceiling. Past this the oldest frame is dropped.
var max_frames: int = 20:
	set(value):
		max_frames = value
		_tell(&"max_frames", value)

## Samples in one frame. Frames of another length are refused.
var frame_samples: int = 480:
	set(value):
		frame_samples = value
		_tell(&"frame_samples", value)

## This speaker's own codec instance, never shared. See [GSVoiceCodecAdpcm].
var codec: GSVoiceCodec = null:
	set(value):
		codec = value
		_tell_codec()

## Diagnostics, all counted rather than logged, because at 50 frames a second a log line
## per event is the bug.
var received: int:
	get:
		return _stat(0)
var played: int:
	get:
		return _stat(1)
var dropped_late: int:
	get:
		return _stat(2)
var dropped_duplicate: int:
	get:
		return _stat(3)
var dropped_overflow: int:
	get:
		return _stat(4)
var concealed: int:
	get:
		return _stat(5)
var reorders: int:
	get:
		return _stat(6)

## The buffer itself, GameSpice Sim's [code]GSSimVoiceJitter[/code]; null without the library, and nothing plays.
var native: RefCounted = ClassDB.instantiate(&"GSSimVoiceJitter") if ClassDB.class_exists(&"GSSimVoiceJitter") else null


func _init(p_frame_samples: int = 480, p_codec: GSVoiceCodec = null) -> void:
	frame_samples = p_frame_samples
	codec = p_codec


## Takes one packet in. Returns whether it was kept.
func push(packet: GSVoicePacket) -> bool:
	if packet == null or native == null:
		return false

	if packet.sample_count != frame_samples:
		# A different frame length means the ends disagree about the format. Refused, not
		# resampled: playing it would be speech at the wrong speed, which reads as a broken
		# microphone.
		GSLog.debug(CHANNEL, "refusing a frame of the wrong length", {
			"got": packet.sample_count, "want": frame_samples
		})
		return false

	if packet.starts_talk_spurt and codec != null:
		codec.reset()
	return native.call(&"push", packet.sequence, packet.sample_count, packet.starts_talk_spurt, packet.payload)  # perf-lint: allow dynamic_call optional native class, once a packet


## Whether enough is buffered to start, or to keep going.
##
## Asymmetric: starting takes [member target_frames], continuing takes one, or a single late packet would stall for the whole target.
# native-twin: GSSimVoiceJitter.is_ready
func is_ready() -> bool:
	return native != null and bool(native.is_ready())


## Hands out the next frame of samples, or an empty array when there is nothing to play.
##
## Call once per output period; a sequence gap is concealed, not skipped, so the timeline never stalls.
func pop() -> PackedFloat32Array:
	if native == null:
		return PackedFloat32Array()
	return native.call(&"pop")  # perf-lint: allow dynamic_call optional native class, one call a frame


func reset() -> void:
	if native != null:
		native.call(&"reset")
	if codec != null:
		codec.reset()


# native-twin: GSSimVoiceJitter.buffered_frames
func buffered_frames() -> int:
	return int(native.buffered_frames()) if native != null else 0


# native-twin: GSSimVoiceJitter.is_playing
func is_playing() -> bool:
	return native != null and bool(native.is_playing())


# native-twin: GSSimVoiceJitter.stat
func _stat(index: int) -> int:
	return int(native.stat(index)) if native != null else 0


# native-twin: GSSimVoiceJitter.set
func _tell(property: StringName, value: int) -> void:
	if native != null:
		native.set(property, value)


## A stock codec is decoded inside the buffer; a registered one is asked for each frame.
# native-twin: GSSimVoiceJitter.set_codec
func _tell_codec() -> void:
	if native != null:
		native.set_codec(codec)


func describe() -> Dictionary:
	return {
		"buffered": buffered_frames(),
		"playing": is_playing(),
		"received": received,
		"played": played,
		"late": dropped_late,
		"duplicate": dropped_duplicate,
		"overflow": dropped_overflow,
		"concealed": concealed,
		"reorders": reorders,
	}
