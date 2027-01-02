@tool
class_name GSVoicePacket
extends RefCounted

## One frame of encoded speech. Header layout in docs/design.md (wire format); offsets are the [code]OFFSET_*[/code] constants.
##
## Fields: version (first, so a new format is refused), flags, 32-bit speaker (a relayed packet's transport sender is the server), sequence, sample count, channel, codec index.

## Version 2 widened the speaker from 16 to 32 bits: Godot peer ids are 31-bit, so two players differing above bit 16 became one speaker and decoded to noise.
const VERSION := 2

## Where each header field sits, named once so tests do not hand-write offsets.
const OFFSET_VERSION := 0
const OFFSET_FLAGS := 1
const OFFSET_SPEAKER := 2
const OFFSET_SEQUENCE := 6
const OFFSET_SAMPLE_COUNT := 8
const OFFSET_CHANNEL := 10
const OFFSET_CODEC := 11

const HEADER_BYTES := 12

## Codec ids that fit in one byte. Anything else goes in the extended form, so a project
## that registers its own codec still works, just with a few more bytes of header.
const CODEC_IDS := ["pcm16", "adpcm"]
const CODEC_EXTENDED := 255

## Who is talking. Set by the server on relay, never trusted from a client.
var speaker: int = 0

## Frame counter, per speaker, wrapping at 65536.
var sequence: int = 0

## Samples in the decoded frame.
var sample_count: int = 0

## Which channel this was spoken on. See [GSVoiceRouter].
var channel: int = 0

var codec_id: StringName = &"adpcm"

var payload: PackedByteArray = PackedByteArray()

## Set on the first packet after a gate opens.
##
## Without it a resumed speaker lands in a jitter buffer holding old sequence numbers and is discarded until the wrap.
var starts_talk_spurt: bool = false

const FLAG_START := 1 << 0

## Bits 1..7 of the flags byte carry the listener's gain, 0..127; 0 means unattenuated.
## Not a new field, so the version stays 2: older builds mask with FLAG_START and play at full volume.
const GAIN_SHIFT := 1
const GAIN_STEPS := 127

## Loudness the server wants this listener to hear this frame at, 0..1. 1.0 is full.
var gain: float = 1.0


## The flags byte value for a gain, to patch into a copy of an encoded packet per listener.
static func gain_bits(g: float) -> int:
	if g >= 1.0:
		return 0
	return clampi(roundi(g * GAIN_STEPS), 1, GAIN_STEPS) << GAIN_SHIFT


func to_bytes() -> PackedByteArray:
	var out := PackedByteArray()

	var index := CODEC_IDS.find(String(codec_id))
	var extended := index < 0

	var name_bytes := String(codec_id).to_utf8_buffer() if extended else PackedByteArray()
	out.resize(HEADER_BYTES)

	out.encode_u8(OFFSET_VERSION, VERSION)
	out.encode_u8(OFFSET_FLAGS, (FLAG_START if starts_talk_spurt else 0) | gain_bits(gain))
	# 32 bits (see [constant VERSION]); masked so a larger host id (occupant, database row)
	# truncates predictably.
	out.encode_u32(OFFSET_SPEAKER, speaker & 0xFFFFFFFF)
	out.encode_u16(OFFSET_SEQUENCE, sequence & 0xFFFF)
	out.encode_u16(OFFSET_SAMPLE_COUNT, sample_count & 0xFFFF)
	out.encode_u8(OFFSET_CHANNEL, channel & 0xFF)
	out.encode_u8(OFFSET_CODEC, CODEC_EXTENDED if extended else index)

	if extended:
		out.append(name_bytes.size())
		out.append_array(name_bytes)
	out.append_array(payload)

	return out


## Parses bytes off the wire.
##
## Every field is bounds-checked: this is attacker-controlled input and a declared sample count must not drive an allocation.
static func from_bytes(bytes: PackedByteArray, max_samples: int = 4096) -> GSResult:
	var packet := GSVoicePacket.new()
	var refused: PackedStringArray = GSSimVoiceCapture.parse(packet, bytes, max_samples)
	if refused.is_empty():
		return GSResult.success(packet)
	return GSResult.fail(refused[0], refused[1], refused[2])


## Distance from [param earlier] to this packet's sequence, accounting for the 16-bit wrap.
##
## Frame 0 after 65535 is one later; naive subtraction discards a speaker for minutes. Signed, half the range either way.
static func sequence_delta(later: int, earlier: int) -> int:
	var d := (later - earlier) & 0xFFFF
	return d - 65536 if d > 32767 else d


func size_bytes() -> int:
	return HEADER_BYTES + payload.size()


func describe() -> Dictionary:
	return {
		"speaker": speaker,
		"sequence": sequence,
		"samples": sample_count,
		"channel": channel,
		"codec": String(codec_id),
		"bytes": size_bytes(),
		"start": starts_talk_spurt,
	}
