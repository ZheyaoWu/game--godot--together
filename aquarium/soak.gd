extends RefCounted
# Art direction in simulated days. Untagged old wood is fully seasoned.
const MONTH=30.*preload("res://climate.gd").DAY
const FULL=3.*MONTH

static func duration(piece,now):
	return minf(FULL,piece.get("soaked",FULL)+maxf(0.,now-piece.get("wet_since",now)))

static func tone(piece,now):
	var t=duration(piece,now)/FULL
	return (1.-exp(-3.8*t))/(1.-exp(-3.8))

static func pause(piece,now):
	if piece.has("wet_since"):
		piece.soaked=duration(piece,now)
		piece.erase("wet_since")

static func resume(piece,now):
	if piece.has("soaked") and not piece.has("wet_since"): piece.wet_since=now
