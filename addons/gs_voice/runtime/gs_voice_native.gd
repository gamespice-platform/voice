@tool
class_name GSVoiceNative
extends RefCounted

## GameSpice Sim's [code]GSSimVoice[/code]: every per-sample loop of a voice frame, in Rust.
##
## Each codec, gate, jitter buffer, microphone and sink makes its own, because an instance owns its stream's ADPCM state. There is no script version: without the library [method make] is null, no loudness opens a voice-activated gate, and what is sent or played is silence.

const CHANNEL := "voice.native"
const CLASS := &"GSSimVoice"

static var _warned := false


# native-twin: GSSimVoice.instantiate
static func make() -> RefCounted:
	if ClassDB.class_exists(CLASS):
		return ClassDB.instantiate(CLASS) as RefCounted
	if not _warned:
		_warned = true
		GSLog.warn(CHANNEL, "voice chat is silent: GameSpice Sim is not installed")
	return null
