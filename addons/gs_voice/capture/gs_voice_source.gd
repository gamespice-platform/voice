@tool
class_name GSVoiceSource
extends RefCounted

## Where a frame of microphone samples comes from.
##
## An interface so the suite and bots can use [GSVoiceSourceBuffer] and run the same path a player does; [GSVoiceSourceMicrophone] opens an [AudioEffectCapture].

## Samples per second this source produces.
var sample_rate: int = 24000


## Opens the device. Returns a failure the host can show a player.
func start() -> GSResult:
	return GSResult.success(true)


func stop() -> void:
	pass


## Whether at least [param sample_count] samples are ready.
func has_frame(_sample_count: int) -> bool:
	return false


## Takes one frame of mono samples in -1..1. Returns fewer than asked only when closing.
func read_frame(_sample_count: int) -> PackedFloat32Array:
	return PackedFloat32Array()


func is_running() -> bool:
	return false


func describe() -> Dictionary:
	return {"source": "none"}
