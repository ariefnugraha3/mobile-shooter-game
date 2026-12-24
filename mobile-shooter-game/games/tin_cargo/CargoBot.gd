class_name CargoBot
extends RefCounted

# finds a spot for the crate on the hook, one idea per call so that it never holds up a frame.
# plays behind the title screen and in tests

const IDEAS := 45

# how careless it is: luck added to every idea, how far it misses, how long it hesitates,
# how much the ship may rock when it lets go
var slip := 0.0
var miss := 0.0
var pause := 0.5
var hurry := 0.04
# how well it holds the ship level at sea
var care := 5.0
# where it wants the crate
var spot := 0.0

var _idea := 0
var _best := -INF


func forget() -> void:
	_idea = 0
	_best = -INF


func lever(game: TinCargo) -> float:
	if game.phase != TinCargo.Phase.LOADING:
		return clampf(-(game.tilt + game.tilt_speed * 0.3) * care, -1.0, 1.0)
	if game.crate == null or not game.deck.is_settled() or not think(game.deck, game.crate, game.next_stop()):
		return game.trolley / TinCargo.REACH
	return clampf((spot - game.landing().x + game.trolley) / TinCargo.REACH, -1.0, 1.0)


# waits for a moment when the ship lies quiet, as long as there is time
func is_ready(game: TinCargo) -> bool:
	if game.crate == null or not game.deck.is_settled() or _idea < IDEAS or game._age < pause:
		return false
	if game.patience() < 0.25:
		return true
	return absf(game.tilt_speed) < hurry and absf(game.landing().x - spot) < 0.15 and absf(game.swing) < 0.03


# true once it has made up its mind
func think(deck: CargoDeck, crate: CargoDeck.Crate, next_stop: int) -> bool:
	if _idea < IDEAS:
		var x := (_idea / (IDEAS - 1.0) * 2.0 - 1.0) * (CargoDeck.HALF - 0.4)
		_idea += 1
		var worth := _rate(deck, crate, x, next_stop) + randf() * slip
		if worth > _best:
			_best = worth
			spot = x
		if _idea == IDEAS:
			spot += randf_range(-miss, miss)
	return _idea >= IDEAS


func _rate(deck: CargoDeck, crate: CargoDeck.Crate, x: float, next_stop: int) -> float:
	var under := deck.support(x, crate.width, 99.0)
	if x < under.y + 0.12 or x > under.z - 0.12:
		return -20.0
	var probe := CargoDeck.Crate.new()
	probe.stamp = crate.stamp
	probe.width = crate.width
	probe.x = x
	probe.y = under.x
	var friends := deck.group_of(probe).size() - 1
	var lean := rad_to_deg(TinCargo.LEAN) * (deck.pull() + crate.mass() * x) / (TinCargo.BALLAST + deck.mass() + crate.mass())
	return minf(friends, 4) * (1.6 if crate.stamp == next_stop else 1.2) - lean * lean * 0.08 - under.x * 0.6 - under.x * under.x * 0.12 - absf(x) * 0.05
