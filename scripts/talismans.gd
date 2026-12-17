extends RefCounted
## Talismans: four rings left around the world, one worn at a time. Pure data
## and multipliers, so the headless check can read every effect directly.

const ORDER := ["iron", "ember", "serpent", "wolf"]
const NAMES := {
	"iron": "خاتم الحديد",
	"ember": "خاتم الجمر",
	"serpent": "خاتم الأفعى",
	"wolf": "خاتم الذئب",
}
const DESCS := {
	"iron": "الضرر الواصل إليك −12%",
	"ember": "الإستوس يشفي +30%",
	"serpent": "الأرواح المكتسبة من القتل +15%",
	"wolf": "التدحرج يكلّف ستامينا −25%",
}
const COLORS := {
	"iron": Color(0.62, 0.70, 0.82),
	"ember": Color(1.0, 0.48, 0.16),
	"serpent": Color(0.42, 0.86, 0.40),
	"wolf": Color(0.80, 0.74, 0.60),
}
const IRON_SCALE := 0.88
const EMBER_HEAL := 1.30
const SERPENT_SOULS := 1.15
const WOLF_ROLL := 0.75

static func has(id: String) -> bool:
	return NAMES.has(id)

static func name_of(id: String) -> String:
	return str(NAMES.get(id, ""))

static func desc_of(id: String) -> String:
	return str(DESCS.get(id, ""))

static func color_of(id: String) -> Color:
	return COLORS.get(id, Color(0.85, 0.72, 0.35))

## Multiplier a worn ring applies to one derived value; 1.0 when nothing is worn.
static func scale(ring_id: String, key: String) -> float:
	if ring_id == "" or not has(ring_id):
		return 1.0
	match key:
		"damage_taken":
			return IRON_SCALE if ring_id == "iron" else 1.0
		"estus_heal":
			return EMBER_HEAL if ring_id == "ember" else 1.0
		"souls":
			return SERPENT_SOULS if ring_id == "serpent" else 1.0
		"roll_cost":
			return WOLF_ROLL if ring_id == "wolf" else 1.0
	return 1.0
