[![Voice - GameSpice addon](https://raw.githubusercontent.com/gamespice-platform/voice/main/docs/banner.png)](https://moddingcommunity.com/a/8-gs-voice)

Voice chat for Godot 4: microphone capture with push-to-talk or voice activation, a pluggable codec, one jitter buffer per speaker, and routing to everybody, to a team, or to whoever is close enough. The server decides who is heard.

A GameSpice addon under the MIT licence, built with Claude Code, with a headless suite in `examples/voice_selftest.tscn`. The games in [Zee's Games](https://zeesgames.com) are built on GameSpice addons and run on live servers, so voice routing here has carried real matches. Bug reports go to the [issue tracker](https://github.com/gamespice-platform/voice/issues).

## Install

1. Get [Godot 4.7](https://godotengine.org/download).
2. Either use [GameSpice Bootstrap](https://github.com/gamespice-platform/bootstrap), which clones every project and links the addons, or copy `addons/gs_voice/` and [GameSpice Core](https://github.com/gamespice-platform/core)'s `addons/gs_core/` into your project and enable gs-voice in *Project > Project Settings > Plugins*.
3. Set `audio/driver/enable_input=true` in your project settings.

GameSpice Core is the only dependency. [GameSpice Moderation](https://github.com/gamespice-platform/moderation) and [GameSpice Server](https://github.com/gamespice-platform/server) work with it and neither is imported.

## What you get

| Part | What it does |
| --- | --- |
| Capture | Push-to-talk, or voice activation with hysteresis and a hangover so words are not clipped. |
| Codecs | `pcm16` (exact) and `adpcm` (a quarter of the bandwidth). Register your own, such as an Opus GDExtension. |
| Wire | A ten-byte header carrying speaker, sequence, frame length, channel and codec. Every field is bounds-checked. |
| Playback | A jitter buffer per speaker that reorders, drops duplicates and fades over a lost frame. |
| Routing | All, team, proximity, or a filter you write, decided on the server. |
| On and off | `sv_voice_enable` and `sv_voice_mode` server cvars (`GSVoiceRouter.bind_cvars`), enforced on the relay. |
| Browser | Works in a web export. The microphone is asked for on the first press of the talk key. |
| Muting | A moderator's mute is enforced on the server; a player's own mute list is applied on their machine. |

## Things worth knowing

- **Nothing opens a microphone on its own.** Call `update_talk(held)` every frame. The first press of the talk key opens the microphone, which is the player agreeing, and in a browser is when the permission prompt appears.
- **Both ends must agree on the format**: sample rate, frame length and codec. `GSVoiceConfig.format_fingerprint()` is one number to exchange at handshake.
- **Devices sit behind an interface.** `GSVoiceSource` and `GSVoiceSink` have a real and a buffer implementation, so the tests run the whole path without an audio device.

## Settings

`GSVoiceConfig` holds them. Defaults:

| Setting | Default | Meaning |
| --- | --- | --- |
| `frame_ms` | 20 | Frame length. |
| `codec_id` | `adpcm` | Codec. |
| `capture_enabled` | false | Capture is off until you turn it on. |
| `push_to_talk` | true | Otherwise voice activation. |
| `activation_rms` | 0.02 | Level that opens the gate in voice activation. |
| `hangover_ms` | 250 | How long the gate stays open after speech. |
| `input_gain`, `output_gain` | 1.0 | Volume. |
| `jitter_ms` | 60 | Playback delay used to smooth out network jitter. |
| `jitter_max_ms` | 400 | Most the jitter buffer may grow. |
| `proximity_range` | 40 | Metres, in proximity mode. |
| `max_bytes_per_second` | 4096 | Per speaker, on the relay. 0 = unlimited. |

## Where a game plugs in

| To change | Where |
| --- | --- |
| Where bytes go | `GSVoiceManager.send_fn`, `GSVoiceRouter.send_fn` |
| Where audio comes from | A `GSVoiceSource` subclass |
| Where audio goes | A `GSVoiceSink` subclass, or `GSVoiceManager.sink_factory` |
| The codec | A `GSVoiceCodec` subclass plus `GSVoiceCodec.register` |
| Who hears whom | `GSVoiceRouter.team_fn`, `position_fn`, `can_hear_fn`, `listener_filter` |
| Who may be heard at all | Anything with `is_voice_muted(peer)` registered as `gs_mute_source` |

## Not included

- Opus: Godot exposes no Opus encoder to GDScript, so the codec interface is there for a GDExtension.
- Echo cancellation and noise suppression.
- A voice UI. `talking_changed`, `speaker_changed` and `input_level()` are what a HUD needs; see [GameSpice UI](https://github.com/gamespice-platform/ui).
- A transport. `send_fn` takes bytes; putting them on a wire is the host's job, as in [GameSpice Net](https://github.com/gamespice-platform/net).
- A Linux microphone without PulseAudio: Godot's ALSA driver has no input.

## Testing

Link GameSpice Core into `addons/`, import the project once, then run `examples/voice_selftest.tscn` headless with Godot. `tools/voice_device_probe.sh` tests a real audio device under Xvfb, and `tools/web_voice_check.mjs` runs a real browser with a fake microphone.

## Used by

### Zee's Games

Zee's Games is a collection of games I made on GameSpice, for demonstration and for fun. They show what the platform can do, and they run on live servers you can join. Anybody can create games on GameSpice, and each addon is its own repository and can be used separately from the games and from the rest of GameSpice.

These games vendor this addon:

- [Fatal Contact](https://zeesgames.com/fatal-contact)
- [Airdrift](https://zeesgames.com/airdrift)
- [Playlot](https://zeesgames.com/playlot)
- [Hungario](https://zeesgames.com/hungario)
- [Buses From Hell](https://zeesgames.com/buses-from-hell)
- [Smash Copter](https://zeesgames.com/smash-copter)
- [Zombie Zone](https://zeesgames.com/zombie-zone)
- [Hide n Seek](https://zeesgames.com/hide-n-seek)
- [Prop Hunt](https://zeesgames.com/prop-hunt)
- [Murder Mystery](https://zeesgames.com/murder-mystery)
- [Deathrun](https://zeesgames.com/deathrun)
- [Wipeout](https://zeesgames.com/wipeout)
- [Dangerous Delivery](https://zeesgames.com/dangerous-delivery)
- [Look At Me](https://zeesgames.com/look-at-me)

The whole collection is at [zeesgames.com](https://zeesgames.com).

## Licence

MIT licence, see [LICENSE](LICENSE). The only closed part of the [**GameSpice**](https://gamespice.net) platform is the web back end; you can use your own instead of GameSpice's.

## Status: work in progress

GameSpice is large and still a big work in progress, in active development. A lot of it works, but it is not ready for general use yet. APIs, addon versions and layouts can change, so expect rough edges and breaking changes. No dates are promised.

It is also a very large codebase: 94 public repositories in this organisation, many addons and many games built on them, and about 5,600 lines of code in this repo. That size is a big part of why things take time to finish and polish.

- Works today: Voice chat for Godot 4: microphone capture with push-to-talk or voice activation, a pluggable codec, one jitter buffer per speaker, and routing to everybody, to a team, or to whoever is close enough.
- Tested: headless suite `voice_selftest.tscn`.
- In use: games in Zee's Games run it on live servers.
- Not ready: the API is still moving; the latest tag is `v0.1.15` and any tag can still bring breaking changes.
- Problems and plans: [issue tracker](https://github.com/gamespice-platform/voice/issues).
