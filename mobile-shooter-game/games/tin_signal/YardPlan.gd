class_name YardPlan
extends RefCounted

# the tracks of one yard: a line in at the top, 1 to 4 switches, 2 to 5 sidings at the bottom.
# switches count from left to right whatever the tree looks like, just like those on the deck

const MIN_SIDINGS := 2
const SWITCHES := 4
const SIDINGS := 5
const PITCH := 2.3
const LEVELS := [-7.8, -4.9, -2.0]
const BEND := 2.7
# where the sidings begin and end
const GATE := 1.6
const END := 9.0
# from one yard to the next
const DISTANCE := 56.0
# the sidings of the yard above have joined into the line this far up
const JOINED := -34.0
const SIDING := 10
# for each switch: x, level, where left and right lead to. from SIDING on it is a siding
const TREES := [
	[[-3.4, 1, 10, 11], [-0.9, 0, 0, 2], [1.3, 1, 12, 3], [3.4, 2, 13, 14]],
	[[-3.4, 2, 10, 11], [-1.3, 1, 0, 12], [0.9, 0, 1, 3], [3.4, 1, 13, 14]],
	[[-3.2, 1, 10, 11], [-0.3, 0, 0, 3], [0.9, 2, 12, 13], [2.6, 1, 2, 14]],
	[[-2.6, 1, 10, 1], [-0.9, 2, 11, 12], [0.3, 0, 0, 3], [3.2, 1, 13, 14]],
	[[-2.2, 0, 10, 2], [-1.1, 2, 11, 12], [0.9, 1, 1, 3], [3.3, 2, 13, 14]],
	[[-3.3, 2, 10, 11], [-0.9, 1, 0, 2], [1.1, 2, 12, 13], [2.2, 0, 1, 14]],
]
const TIERS := {
	2: [
		[[0.0, 0, 10, 11]],
		[[-0.85, 0, 10, 11]],
	],
	3: [
		[[-1.15, 1, 10, 11], [0.85, 0, 0, 12]],
		[[-0.85, 0, 10, 1], [1.15, 1, 11, 12]],
	],
	4: [
		[[-2.3, 1, 10, 11], [0.0, 0, 0, 2], [2.3, 1, 12, 13]],
		[[-1.6, 0, 10, 1], [0.4, 1, 11, 2], [2.3, 2, 12, 13]],
	],
	5: TREES,
}

var siding_count := SIDINGS
var switch_count := SWITCHES
var index := 0
var cache_key := ""
var tree: Array
var root := 0
var siding_xs: Array[float] = []
# two for each switch, left one first
var tracks: Array[Track] = []
var entry: Track
# for each siding the way there: [switch, side] from the top
var routes: Array[Array] = []
# where the number of each switch stands
var posts: Array[Vector2] = []
var tower := Vector2.ZERO


func _init(number: int, sidings := SIDINGS) -> void:
	siding_count = clampi(sidings, MIN_SIDINGS, SIDINGS)
	switch_count = siding_count - 1
	var pool: Array = TIERS[siding_count]
	index = posmod(number, pool.size())
	cache_key = "%d_%d" % [siding_count, index]
	tree = pool[index]
	siding_xs = _siding_positions(siding_count)
	for i in switch_count:
		if tree[i][1] == 0:
			root = i
		for side in 2:
			var goal: int = tree[i][2 + side]
			var start: float = LEVELS[tree[i][1]]
			if goal >= SIDING:
				tracks.append(Track.new(tree[i][0], start, siding_xs[goal - SIDING], END, BEND))
			else:
				tracks.append(Track.new(tree[i][0], start, tree[goal][0], LEVELS[tree[goal][1]], BEND))
	entry = Track.new(tree[root][0], JOINED, tree[root][0], LEVELS[0], 1.0)
	routes.resize(siding_count)
	_walk(root, [])
	for i in switch_count:
		posts.append(_find_post(i))
	# over the side the line does not come in on
	var tower_side := -1.0 if tree[root][0] >= 0.0 else 1.0
	tower = Vector2(tower_side * 5.2, LEVELS[0] + 0.6)


static func siding_x(siding: int, count := SIDINGS) -> float:
	if count == 2:
		return -PITCH if siding == 0 else PITCH
	return (siding - (count - 1) * 0.5) * PITCH


static func _siding_positions(count: int) -> Array[float]:
	var xs: Array[float] = []
	for i in count:
		xs.append(siding_x(i, count))
	return xs


func siding_pos_x(siding: int) -> float:
	return siding_xs[siding]


func switch_at(i: int) -> Vector2:
	return Vector2(tree[i][0], LEVELS[tree[i][1]])


# the switch a track leads to, -1 for a siding
func next_switch(track: int) -> int:
	var goal: int = tree[track / 2][2 + track % 2]
	return goal if goal < SIDING else -1


func siding_of(track: int) -> int:
	return tree[track / 2][2 + track % 2] - SIDING


# distance from the first switch to the gate of a siding, and to each switch on the way
func milestones(siding: int) -> Array[float]:
	var marks: Array[float] = []
	var run := 0.0
	for turn: Array in routes[siding]:
		marks.append(run)
		var track := tracks[turn[0] * 2 + turn[1]]
		run += track.length if next_switch(turn[0] * 2 + turn[1]) >= 0 else track.run_at(GATE)
	marks.append(run)
	return marks


# how far a spot is from the nearest rails between two heights
func room(x: float, from: float, to: float) -> float:
	var nearest := INF
	for track: Track in tracks + [entry]:
		var z := maxf(from, track.from)
		while z <= minf(to, track.to):
			nearest = minf(nearest, absf(track.x_at(z) - x))
			z += 0.25
	return nearest


# next to its switch, where the rails leave the most room
func _find_post(i: int) -> Vector2:
	var at := switch_at(i)
	var best := Vector2.ZERO
	var most := -INF
	for side: float in [-1.0, 1.0]:
		for away: float in [1.2, 1.4, 1.6]:
			for down: float in [-1.2, -0.8, -0.4, 0.0]:
				var spot := at + Vector2(side * away, down)
				# from above, a wagon further down reaches up to it
				var free := minf(room(spot.x, spot.y - 0.9, spot.y + 1.1), 1.4) - away * 0.2 - absf(down + 0.4) * 0.1
				if free > most:
					most = free
					best = spot
	return best


func _walk(i: int, way: Array) -> void:
	for side in 2:
		var goal: int = tree[i][2 + side]
		var on := way + [[i, side]]
		if goal >= SIDING:
			routes[goal - SIDING] = on
		else:
			_walk(goal, on)
