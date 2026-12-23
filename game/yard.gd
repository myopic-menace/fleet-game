class_name Yard
extends RefCounted
## A fleet of your own: frigates to pay for with spare parts, and what the carrier can be fitted with.
## What is bought is kept in Campaign.state: fleet, along and carrier.

const TOGETHER := 2 # how many can come along to a battle; against a giant, everybody does
const MENDING := 2 # missions in the yard after going down
const MOST := 4 # frigates in one battle, counting those the story brings
## guns: how fast they fire. tough: hull and shields. mends: shield given back per second to whoever is near.
const SHIPS := {
	"plain": {name = "Plain Sailing", price = 150, what = "A steady frigate with no surprises. She has never been late", guns = 1.0, tough = 1.0, mends = 0.0},
	"kettle": {name = "Kettle On", price = 220, what = "Mends the shields of anybody who flies close to her. There is always tea", guns = 0.8, tough = 1.0, mends = 9.0},
	"sorry": {name = "So Sorry", price = 300, what = "Her guns fire almost twice as fast. She apologises to everyone she hits", guns = 1.8, tough = 0.9, mends = 0.0},
	"night": {name = "Night Light", price = 380, what = "Very thick plating, and every lamp lit, so that they shoot at her and not at you", guns = 0.9, tough = 2.0, mends = 0.0},
}
const CARRIER := {
	"plating": {name = "Carrier plating", what = "The carrier takes less from every hit", adds = -0.15},
	"gunners": {name = "Carrier gunners", what = "The carrier's own guns fire faster", adds = 0.3},
}
const PRICES := [60, 120, 200]
const NEAR := 420.0 # how close the mending reaches

static func open(c: Campaign) -> bool:
	return c.chapter() >= 2

static func price(c: Campaign, id: String) -> int:
	if SHIPS.has(id):
		return -1 if c.state.fleet.has(id) else SHIPS[id].price
	var n := int(c.state.carrier.get(id, 0))
	return PRICES[n] if n < PRICES.size() else -1

static func buy(c: Campaign, id: String) -> bool:
	var cost := price(c, id)
	if cost < 0 or cost > int(c.state.parts):
		return false
	c.state.parts -= cost
	if SHIPS.has(id):
		take(c, id)
	else:
		c.state.carrier[id] = int(c.state.carrier.get(id, 0)) + 1
	return true

static func take(c: Campaign, id: String) -> void:
	c.state.fleet[id] = 0
	c.state.flags.append("fleet_" + id)
	if c.state.along.size() < TOGETHER:
		c.state.along.append(id)

## Sends one along, or leaves her at home. The one who has been along the longest makes room.
static func ask_along(c: Campaign, id: String) -> void:
	if id in c.state.along:
		c.state.along.erase(id)
	else:
		c.state.along.append(id)
		if c.state.along.size() > TOGETHER:
			c.state.along.pop_front()

static func fit(c: Campaign, id: String) -> bool:
	return c.state.fleet.has(id) and int(c.state.fleet[id]) <= 0

## Who turns up for a battle.
static func coming(c: Campaign, giant: bool) -> Array:
	return (SHIPS.keys() if giant else c.state.along).filter(func(id: String) -> bool: return fit(c, id))

## After a mission: those in the yard are a little further, and those who went down are towed there.
static func after(c: Campaign, sunk: Array) -> void:
	for id: String in c.state.fleet:
		c.state.fleet[id] = MENDING if id in sunk else maxi(int(c.state.fleet[id]) - 1, 0)

static func rest(c: Campaign, id: String) -> String:
	var n := int(c.state.fleet.get(id, 0))
	return "" if n <= 0 else "In the yard for %d more %s" % [n, "mission" if n == 1 else "missions"]
