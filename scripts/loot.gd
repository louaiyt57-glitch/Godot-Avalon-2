extends RefCounted
## Treasure loot table. Every chest used to pay a flat 150 souls; opening one
## now rolls a weighted reward so a chest is worth the detour (TODO item 15).
## Pure data + pure functions, so the headless check can roll it directly.

const REWARDS := [
	{"id": "souls_small", "souls": 120, "weight": 28},
	{"id": "souls_large", "souls": 340, "weight": 15},
	{"id": "estus", "souls": 70, "estus": 1, "weight": 20},
	{"id": "upgrade", "souls": 90, "upgrade": 1, "weight": 19},
	{"id": "resin", "souls": 80, "resin": 2, "weight": 12},
	{"id": "jackpot", "souls": 650, "estus": 1, "upgrade": 1, "weight": 6},
]

## Sum of the weights: randi_range works on [0, total - 1].
static func total_weight() -> int:
	var total := 0
	for r in REWARDS:
		total += int(r["weight"])
	return total

## One weighted pick. Returns a fresh copy so callers cannot mutate the table.
static func roll(rng: RandomNumberGenerator) -> Dictionary:
	var pick := rng.randi_range(0, total_weight() - 1)
	var seen := 0
	for r in REWARDS:
		seen += int(r["weight"])
		if pick < seen:
			return (r as Dictionary).duplicate()
	return (REWARDS[-1] as Dictionary).duplicate()

static func describe(reward: Dictionary) -> String:
	var parts := ["+%d روح" % int(reward.get("souls", 0))]
	if int(reward.get("estus", 0)) > 0:
		parts.append("+%d استوس" % int(reward["estus"]))
	if int(reward.get("upgrade", 0)) > 0:
		parts.append("+%d ترقية" % int(reward["upgrade"]))
	if int(reward.get("resin", 0)) > 0:
		parts.append("+%d راتنج" % int(reward["resin"]))
	return "كنز: " + "، ".join(parts)
