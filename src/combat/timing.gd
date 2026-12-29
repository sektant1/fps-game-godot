extends RefCounted
const CYCLE = 0.78
const BOLT_LOCK = 0.59
const EJECT_AT = 0.322


static func envelope(t, start, peak, release, end):
	return smoothstep(start, peak, t) - smoothstep(release, end, t)
