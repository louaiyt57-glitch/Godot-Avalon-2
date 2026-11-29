extends RefCounted
## Skill tree: four branches that grow out of the three weapons and the hybrid
## play between them. Souls buy a node once; FOCUS is paid per use for the few
## skills that fire.
##
## A node is data only. Everything the fight code asks for goes through
## `effects()`, which merges the unlocked nodes:
##   *_mult / *_scale  multiply (default 1.0)
##   *_cost / *_bonus  add      (default 0.0)
## so a new node is a line of data, never a new branch in the combat code.

const BRANCHES := ["blade", "gun", "arcane", "hybrid"]

const BRANCH_NAMES := {
	"blade": "مسار السيف",
	"gun": "مسار المسدس",
	"arcane": "مسار السحر",
	"hybrid": "المسار الهجين",
}

## Order matters only for display. `req` is the node that must be bought first.
const DEFS := [
	# --- Blade mastery -------------------------------------------------------
	{"id": "edge", "branch": "blade", "ar": "انضباط الحد", "en": "Edge Discipline",
		"kind": "passive", "souls": 300, "focus": 0, "req": "",
		"effect": {"sword_mult": 1.08},
		"desc": "+8% ضرر السيف"},
	{"id": "rolling_cut", "branch": "blade", "ar": "قطع التدحرج", "en": "Rolling Cut",
		"kind": "passive", "souls": 450, "focus": 0, "req": "edge",
		"effect": {"roll_attack": 0.30, "roll_window": 0.35},
		"desc": "+30% لضربة السيف خلال 0.35 ث بعد ROLL"},
	{"id": "heavy_momentum", "branch": "blade", "ar": "زخم ثقيل", "en": "Heavy Momentum",
		"kind": "mechanical", "souls": 400, "focus": 0, "req": "edge",
		"effect": {"heavy_cost_bonus": -2.0},
		"desc": "HVY تكلف 2 تحمل أقل"},
	{"id": "guard_break", "branch": "blade", "ar": "كاسر الدفاع", "en": "Guard Break",
		"kind": "passive", "souls": 650, "focus": 0, "req": "heavy_momentum",
		"effect": {"heavy_mult": 1.20},
		"desc": "+20% ضرر HVY"},
	{"id": "combo_flow", "branch": "blade", "ar": "انسيابية الكومبو", "en": "Combo Flow",
		"kind": "passive", "souls": 700, "focus": 0, "req": "rolling_cut",
		"effect": {"combo_bonus": 0.12},
		"desc": "+12% ضرر لكل ضربة متتالية في السلسلة (حتى 3)"},
	{"id": "blood_recall", "branch": "blade", "ar": "استدعاء الروح", "en": "Blood Recall",
		"kind": "mechanical", "souls": 900, "focus": 0, "req": "combo_flow",
		"effect": {"melee_focus_bonus": 6.0},
		"desc": "ضربة سيف تُصيب تعيد 6 FOCUS"},

	# --- Gunplay ------------------------------------------------------------
	{"id": "steady_aim", "branch": "gun", "ar": "تصويب ثابت", "en": "Steady Aim",
		"kind": "passive", "souls": 300, "focus": 0, "req": "",
		"effect": {"gun_mult": 1.10},
		"desc": "+10% ضرر الطلقات"},
	{"id": "quick_hands", "branch": "gun", "ar": "يدان سريعتان", "en": "Quick Hands",
		"kind": "mechanical", "souls": 400, "focus": 0, "req": "steady_aim",
		"effect": {"shoot_scale": 0.85},
		"desc": "زمن الإطلاق −15% (إعادة تلقيم أسرع)"},
	{"id": "lock_crit", "branch": "gun", "ar": "حرج التثبيت", "en": "Lock Critical",
		"kind": "passive", "souls": 600, "focus": 0, "req": "steady_aim",
		"effect": {"lock_bonus_bonus": 0.25},
		"desc": "+25% ضرر عند التصويب على هدف مثبّت بـLOCK"},
	{"id": "piercing_round", "branch": "gun", "ar": "رصاصة خارقة", "en": "Piercing Round",
		"kind": "mechanical", "souls": 800, "focus": 0, "req": "lock_crit",
		"effect": {"bolt_pierce_bonus": 1.0},
		"desc": "الطلقة تخترق عدوًا إضافيًا"},
	{"id": "focus_chamber", "branch": "gun", "ar": "غرفة التركيز", "en": "Focus Chamber",
		"kind": "mechanical", "souls": 850, "focus": 0, "req": "quick_hands",
		"effect": {"bolt_focus_bonus": 4.0},
		"desc": "كل إصابة بالطلقة تعيد 4 FOCUS"},
	{"id": "magic_round", "branch": "gun", "ar": "رصاصة سحرية", "en": "Magic Round",
		"kind": "active", "souls": 1100, "focus": 5, "req": "focus_chamber",
		"effect": {"magic_round_mult": 1.40, "magic_round_cost": 5.0},
		"desc": "طلقة مشحونة: +40% ضرر مقابل 5 FOCUS لكل طلقة"},

	# --- Arcane -------------------------------------------------------------
	{"id": "arcane_focus", "branch": "arcane", "ar": "تركيز سحري", "en": "Arcane Focus",
		"kind": "passive", "souls": 350, "focus": 0, "req": "",
		"effect": {"focus_cost_scale": 0.85},
		"desc": "كلفة التعاويذ −15% FOCUS"},
	{"id": "swift_cast", "branch": "arcane", "ar": "شحن سريع", "en": "Swift Cast",
		"kind": "mechanical", "souls": 500, "focus": 0, "req": "arcane_focus",
		"effect": {"cast_scale": 0.80},
		"desc": "زمن شحن التعويذة −20%"},
	{"id": "ember_burst", "branch": "arcane", "ar": "انفجار الجمر", "en": "Ember Burst",
		"kind": "passive", "souls": 650, "focus": 0, "req": "arcane_focus",
		"effect": {"spell_mult": 1.20},
		"desc": "+20% ضرر التعاويذ"},
	{"id": "ward", "branch": "arcane", "ar": "درع سحري", "en": "Ward",
		"kind": "active", "souls": 900, "focus": 12, "req": "swift_cast",
		"effect": {"ward_reduction_bonus": 0.25, "ward_time_bonus": 4.0},
		"desc": "التعويذة تمنح درعًا: −25% ضرر لـ4 ث"},
	{"id": "soul_siphon", "branch": "arcane", "ar": "امتصاص", "en": "Soul Siphon",
		"kind": "mechanical", "souls": 1000, "focus": 0, "req": "ember_burst",
		"effect": {"spell_focus_bonus": 5.0},
		"desc": "إصابة التعويذة تعيد 5 FOCUS"},
	{"id": "overcharge", "branch": "arcane", "ar": "شحنة زائدة", "en": "Overcharge",
		"kind": "active", "souls": 1400, "focus": 18, "req": "soul_siphon",
		"effect": {"overcharge_mult": 1.60, "overcharge_cost": 18.0},
		"desc": "HVY أثناء حمل السحر: انفجار أكبر بـ+60% مقابل 18 FOCUS"},

	# --- Hybrid -------------------------------------------------------------
	{"id": "meditation", "branch": "hybrid", "ar": "تأمل قتالي", "en": "Battle Meditation",
		"kind": "passive", "souls": 400, "focus": 0, "req": "",
		"effect": {"roll_focus_bonus": 3.0},
		"desc": "ROLL يعيد 3 FOCUS"},
	{"id": "charged_blade", "branch": "hybrid", "ar": "نصل مشحون", "en": "Charged Blade",
		"kind": "active", "souls": 900, "focus": 10, "req": "meditation",
		"effect": {"charged_blade_mult": 1.35, "charged_blade_cost": 10.0},
		"desc": "HVY بالسيف مع FOCUS ≥10: +35% ضرر مقابل 10 FOCUS"},
	{"id": "spellsteel", "branch": "hybrid", "ar": "فولاذ مسحور", "en": "Spellsteel",
		"kind": "passive", "souls": 1000, "focus": 0, "req": "charged_blade",
		"effect": {"after_spell_bonus": 0.20, "after_spell_window": 2.0},
		"desc": "+20% لضربة السيف خلال ثانيتين من تعويذة"},
	{"id": "gunslinger_grace", "branch": "hybrid", "ar": "رشاقة الرامي", "en": "Gunslinger's Grace",
		"kind": "passive", "souls": 1000, "focus": 0, "req": "meditation",
		"effect": {"roll_gun_bonus": 0.25},
		"desc": "+25% لطلقة خلال 0.35 ث بعد ROLL"},
	{"id": "trinity", "branch": "hybrid", "ar": "الثالوث", "en": "Trinity",
		"kind": "mechanical", "souls": 1600, "focus": 0, "req": "spellsteel",
		"effect": {"trinity_bonus": 0.50, "trinity_window": 4.0},
		"desc": "سيف + طلقة + تعويذة خلال 4 ث ← الضربة التالية +50%"},
	{"id": "focus_furnace", "branch": "hybrid", "ar": "فرن التركيز", "en": "Focus Furnace",
		"kind": "passive", "souls": 1200, "focus": 0, "req": "trinity",
		"effect": {"max_focus_bonus": 30.0},
		"desc": "+30 سعة FOCUS"},
]

var unlocked := {}

func defs_for(branch: String) -> Array:
	var out := []
	for d in DEFS:
		if d["branch"] == branch:
			out.append(d)
	return out

func by_id(id: String) -> Dictionary:
	for d in DEFS:
		if d["id"] == id:
			return d
	return {}

func has(id: String) -> bool:
	return unlocked.get(id, false)

func is_available(d: Dictionary) -> bool:
	if has(d["id"]):
		return false
	return d["req"] == "" or has(d["req"])

## Returns the node bought, or an empty dict when the souls/cost/prereq fail.
func buy(id: String, souls: int) -> Dictionary:
	var d := by_id(id)
	if d.is_empty() or not is_available(d):
		return {}
	if souls < int(d["souls"]):
		return {}
	unlocked[id] = true
	return d

func count() -> int:
	return unlocked.size()

func total_spent() -> int:
	var n := 0
	for id in unlocked:
		if unlocked[id]:
			n += int(by_id(id).get("souls", 0))
	return n

func respec_refund() -> int:
	return int(round(total_spent() * 0.5))

func respec() -> void:
	unlocked.clear()

## Merged effects of everything unlocked. Suffix decides the rule, so the combat
## code only ever asks "what is my sword multiplier" and never which node it came
## from.
func effects() -> Dictionary:
	var out := {}
	for id in unlocked:
		if not unlocked[id]:
			continue
		for k in by_id(id).get("effect", {}):
			var v: float = float(by_id(id)["effect"][k])
			var name := String(k)
			if name.ends_with("_mult") or name.ends_with("_scale"):
				out[name] = float(out.get(name, 1.0)) * v
			else:
				out[name] = float(out.get(name, 0.0)) + v
	return out

func to_dict() -> Dictionary:
	var out := {}
	for id in unlocked:
		if unlocked[id]:
			out[id] = true
	return out

func from_dict(data: Dictionary) -> void:
	unlocked.clear()
	for id in data:
		if data[id] and not by_id(String(id)).is_empty():
			unlocked[String(id)] = true
