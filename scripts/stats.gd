extends RefCounted
## Character sheet: six trainable stats, the soul cost curve, soft caps at 20
## and a hard cap at 40. Everything the fight code needs is derived here and
## pushed onto the player, so the numbers live in one file.
##
## Level 1 is the untrained starting character (every stat at 1) and reproduces
## the old fixed values exactly: 120 HP, 130 stamina, 100 focus.

const KEYS: Array[String] = ["vitality", "endurance", "focus", "agility", "strength", "marksmanship"]

const LABELS := {
	"vitality": "الحيوية — صحة وعلاج",
	"endurance": "التحمل — طاقة ومراوغة",
	"focus": "التركيز — مانا وتجدد",
	"agility": "الرشاقة — سرعة ونافذة تدحرج",
	"strength": "قوة السيف — ضرر السيف والثقيل",
	"marksmanship": "دقة المسدس — ضرر الطلقات",
}

const SOFT_CAP := 20
const HARD_CAP := 40
const START_POINTS := 6  # six stats at level 1

## Souls for the point that takes you to `level`. Starts at 120 and grows ~1.35
## power: cheap enough to buy two or three points per early area, and level 20
## still costs less than a boss drop.
static func cost_for(level: int) -> int:
	if level <= 1:
		return 0
	return 120 + int(round(55.0 * pow(maxf(level - 2.0, 0.0), 1.35)))

## Respec is priced off what the sheet is worth right now, so a late character
## pays more to rebuild than an early one.
func respec_cost() -> int:
	return 300 + 90 * (character_level() - 1)

var levels := {
	"vitality": 1, "endurance": 1, "focus": 1,
	"agility": 1, "strength": 1, "marksmanship": 1,
}

func character_level() -> int:
	var total := 0
	for k in KEYS:
		total += int(levels[k])
	return total - START_POINTS + 1

func total_points() -> int:
	var total := 0
	for k in KEYS:
		total += int(levels[k])
	return total

func can_buy(key: String) -> bool:
	return levels.has(key) and int(levels[key]) < HARD_CAP

func buy(key: String) -> bool:
	if not can_buy(key):
		return false
	levels[key] = int(levels[key]) + 1
	return true

## Puts the point back — used when the player changes their mind before paying.
func unbuy(key: String, floor_level: int) -> void:
	if levels.has(key) and int(levels[key]) > floor_level:
		levels[key] = int(levels[key]) - 1

func respec() -> void:
	for k in KEYS:
		levels[k] = 1

## The per-point step is the large one up to the soft cap and the small one
## after it, so the 21st point is worth about a third of the 20th.
static func step(level: int, soft: float, hard: float) -> float:
	var n := float(level - 1)
	if n <= 0.0:
		return 0.0
	if n <= SOFT_CAP - 1:
		return soft * n
	return soft * (SOFT_CAP - 1) + hard * (n - (SOFT_CAP - 1))

func derived() -> Dictionary:
	var v := int(levels["vitality"])
	var e := int(levels["endurance"])
	var f := int(levels["focus"])
	var a := int(levels["agility"])
	var s := int(levels["strength"])
	var m := int(levels["marksmanship"])

	var d := {}
	d["max_hp"] = 120.0 + step(v, 14.0, 5.0)
	d["estus_heal"] = 60.0 + step(v, 3.0, 1.0)
	d["max_stamina"] = 130.0 + step(e, 4.0, 1.5)
	d["stamina_regen"] = 46.0 + step(e, 0.8, 0.2)
	d["max_focus"] = 100.0 + step(f, 8.0, 2.5)
	d["focus_regen"] = 7.0 + step(f, 0.4, 0.12)
	d["roll_cost"] = maxf(8.0, 11.0 - 0.08 * float(a - 1))
	# Roll i-frames open a touch earlier and close a touch later.
	d["iframe_start"] = 0.04
	d["iframe_end"] = 0.40 + step(a, 0.004, 0.001)
	d["move_scale"] = 1.0 + step(a, 0.010, 0.003)
	d["action_scale"] = clampf(1.0 - step(a, 0.006, 0.0015), 0.80, 1.0)
	d["sword_mult"] = 1.0 + step(s, 0.040, 0.012)
	d["heavy_mult"] = 1.0 + step(s, 0.055, 0.016)
	d["gun_mult"] = 1.0 + step(m, 0.050, 0.012)
	d["bolt_speed"] = 95.0 + step(m, 1.4, 0.4)
	d["shoot_scale"] = clampf(1.0 - step(m, 0.005, 0.001), 0.80, 1.0)
	# A trained marksman gets a small extra for taking the lock-on shot.
	d["lock_bonus"] = 0.08 if m >= 10 else 0.0
	return d

## What one point would give, for the before/after row in the level-up panel.
func preview(key: String) -> Dictionary:
	var now := _label_value(key)
	levels[key] = int(levels[key]) + 1
	var after := _label_value(key)
	levels[key] = int(levels[key]) - 1
	return {"now": now, "after": after}

func _label_value(key: String) -> String:
	var d := derived()
	match key:
		"vitality":
			return "%d صحة · %d علاج" % [int(d["max_hp"]), int(d["estus_heal"])]
		"endurance":
			return "%d طاقة · %.1f/ث" % [int(d["max_stamina"]), d["stamina_regen"]]
		"focus":
			return "%d مانا · %.1f/ث" % [int(d["max_focus"]), d["focus_regen"]]
		"agility":
			return "+%d%% سرعة · %.2f ث تدحرج" % [int(round((d["move_scale"] - 1.0) * 100.0)), d["iframe_end"]]
		"strength":
			return "+%d%% سيف · +%d%% ثقيل" % [int(round((d["sword_mult"] - 1.0) * 100.0)), int(round((d["heavy_mult"] - 1.0) * 100.0))]
		"marksmanship":
			return "+%d%% طلقة · %d م/ث" % [int(round((d["gun_mult"] - 1.0) * 100.0)), int(d["bolt_speed"])]
	return ""

func to_dict() -> Dictionary:
	var out := {}
	for k in KEYS:
		out[k] = int(levels[k])
	return out

func from_dict(data: Dictionary) -> void:
	for k in KEYS:
		levels[k] = clampi(int(data.get(k, 1)), 1, HARD_CAP)
