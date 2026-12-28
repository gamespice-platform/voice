@tool
class_name GSVoiceProximity
extends RefCounted

## The arithmetic of proximity voice, shared by the router and the tests.
##
## A gain curve, not a hard radius; the server computes it ([member GSVoicePacket.gain]) because it has both positions and the wall test, and a modified client cannot argue with it.

## How loudness falls from [param min_distance] to the radius. Every curve is 1.0 at the
## minimum distance and exactly 0.0 at the radius, so the range is where the server stops
## sending and nothing audible is cut off by it.
enum Falloff {
	## Straight line down.
	LINEAR = 0,
	## Like distance in air (1/d), rescaled to reach zero at the radius.
	INVERSE = 1,
	## Gentle near the speaker, steep at the edge; the quietest curve.
	QUADRATIC = 2,
}


## Gain 0..1 for a listener [param distance] metres from a speaker; GameSpice Sim's curve, 0 without the library.
static func gain(distance: float, radius: float, min_distance: float, falloff: int) -> float:
	if not ClassDB.class_exists(&"GSSimVoiceRouter"):
		return 0.0
	return ClassDB.class_call_static(&"GSSimVoiceRouter", &"proximity_gain", distance, radius, min_distance, falloff)


## A cheap occluder for [member GSVoiceRouter.occlusion_fn]: one ray between the two heads.
##
## [param space_fn] returns the [PhysicsDirectSpaceState3D] (null: no occlusion). One ray per in-radius listener, lifted to head height so floors do not occlude.
static func ray_occluder(space_fn: Callable, mask: int = 1, head_height: float = 1.6) -> Callable:
	return func(listener_at: Vector3, speaker_at: Vector3) -> bool:
		var space: Variant = space_fn.call()
		if not (space is PhysicsDirectSpaceState3D):
			return false
		var lift := Vector3.UP * head_height
		var query := PhysicsRayQueryParameters3D.create(listener_at + lift, speaker_at + lift, mask)
		return not (space as PhysicsDirectSpaceState3D).intersect_ray(query).is_empty()
