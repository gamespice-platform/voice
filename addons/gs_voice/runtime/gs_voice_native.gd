@tool
class_name GSVoiceNative
extends RefCounted

## GameSpice Sim's [code]GSSimVoice[/code] when that addon is installed: the per-sample loops of a voice frame in Rust, to the same bytes as the scripts here.
##
## Each codec, gate, jitter buffer, microphone and sink makes its own, because an instance owns its stream's ADPCM state. Without the library, or with [member native] off, [method make] is null and the script loops run.

const CLASS := &"GSSimVoice"

## Switches the Rust loops. Read when a stream is made, so a change reaches the next one.
static var native := true


static func make() -> RefCounted:
	if not native or not ClassDB.class_exists(CLASS):
		return null
	return ClassDB.instantiate(CLASS) as RefCounted
