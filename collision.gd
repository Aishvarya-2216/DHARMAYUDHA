extends RefCounted


# Every attack is evaluated before any damage is committed. Contacts refer to
# bone capsules sampled from this tick's final displayed skeletal pose.
static func segment_distance(a: Vector3, b: Vector3, c: Vector3, d: Vector3):
	var points = Geometry3D.get_closest_points_between_segments(a, b, c, d)
	return points[0].distance_to(points[1])


static func sweep(previous: Array, current: Array, hurt: Array, radius: float):
	var extent = maxf(previous[0].distance_to(current[0]), previous[1].distance_to(current[1]))
	var steps = clampi(ceili(extent / 0.055), 1, 48)
	for i in range(steps + 1):
		var t = float(i) / steps
		var a = previous[0].lerp(current[0], t)
		var b = previous[1].lerp(current[1], t)
		for capsule in hurt:
			if segment_distance(a, b, capsule[0], capsule[1]) <= radius + capsule[2]:
				var pts = Geometry3D.get_closest_points_between_segments(
					a, b, capsule[0], capsule[1]
				)
				return {"at": (pts[0] + pts[1]) * 0.5, "part": capsule[3]}
	return {}


static func gather(fighters: Array):
	var contacts = []
	for a in fighters:
		if not a.active():
			continue
		var b = fighters[1 - a.id]
		var m = a.data()
		if m.kind == "arrow":
			continue
		var contact = sweep(a.previous_strike, a.strike_segment(), b.hurtboxes(), m.radius)
		if not contact.is_empty():
			contacts.append(
				{
					"a": a,
					"b": b,
					"move": a.move,
					"at": contact.at,
					"part": contact.part,
					"state": b.defense_snapshot()
				}
			)
	return contacts
