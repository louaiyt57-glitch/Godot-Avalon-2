#include "player_combat.h"

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

void PlayerCombat::_bind_methods() {
	ClassDB::bind_method(D_METHOD("tick", "delta"), &PlayerCombat::tick);
	ClassDB::bind_method(D_METHOD("try_spend_stamina", "cost"), &PlayerCombat::try_spend_stamina);
	ClassDB::bind_method(D_METHOD("drain_stamina", "amount"), &PlayerCombat::drain_stamina);
	ClassDB::bind_method(D_METHOD("try_spend_focus", "focus_cost", "stamina_cost"), &PlayerCombat::try_spend_focus);
	ClassDB::bind_method(D_METHOD("start_roll"), &PlayerCombat::start_roll);
	ClassDB::bind_method(D_METHOD("end_roll"), &PlayerCombat::end_roll);
	ClassDB::bind_method(D_METHOD("is_invulnerable"), &PlayerCombat::is_invulnerable);
	ClassDB::bind_method(D_METHOD("refill"), &PlayerCombat::refill);
	ClassDB::bind_method(D_METHOD("is_exhausted"), &PlayerCombat::is_exhausted);

	ClassDB::bind_method(D_METHOD("get_stamina"), &PlayerCombat::get_stamina);
	ClassDB::bind_method(D_METHOD("set_stamina", "value"), &PlayerCombat::set_stamina);
	ClassDB::bind_method(D_METHOD("get_max_stamina"), &PlayerCombat::get_max_stamina);
	ClassDB::bind_method(D_METHOD("set_max_stamina", "value"), &PlayerCombat::set_max_stamina);
	ClassDB::bind_method(D_METHOD("get_focus"), &PlayerCombat::get_focus);
	ClassDB::bind_method(D_METHOD("set_focus", "value"), &PlayerCombat::set_focus);
	ClassDB::bind_method(D_METHOD("get_max_focus"), &PlayerCombat::get_max_focus);
	ClassDB::bind_method(D_METHOD("set_max_focus", "value"), &PlayerCombat::set_max_focus);
	ClassDB::bind_method(D_METHOD("set_stamina_regen", "value"), &PlayerCombat::set_stamina_regen);
	ClassDB::bind_method(D_METHOD("get_stamina_regen"), &PlayerCombat::get_stamina_regen);
	ClassDB::bind_method(D_METHOD("set_focus_regen", "value"), &PlayerCombat::set_focus_regen);
	ClassDB::bind_method(D_METHOD("get_focus_regen"), &PlayerCombat::get_focus_regen);
	ClassDB::bind_method(D_METHOD("set_iframes", "start", "end"), &PlayerCombat::set_iframes);

	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "stamina"), "set_stamina", "get_stamina");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "max_stamina"), "set_max_stamina", "get_max_stamina");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "focus"), "set_focus", "get_focus");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "max_focus"), "set_max_focus", "get_max_focus");
}

void PlayerCombat::tick(double delta) {
	since_spend += delta;
	if (since_spend >= stamina_delay) {
		stamina = MIN(max_stamina, stamina + stamina_regen * delta);
	}
	focus = MIN(max_focus, focus + focus_regen * delta);
	if (roll_elapsed >= 0.0) {
		roll_elapsed += delta;
	}
}

bool PlayerCombat::try_spend_stamina(double cost) {
	if (stamina < cost) {
		return false;
	}
	stamina -= cost;
	since_spend = 0.0;
	return true;
}

void PlayerCombat::drain_stamina(double amount) {
	stamina = MAX(0.0, stamina - amount);
	since_spend = 0.0;
}

bool PlayerCombat::try_spend_focus(double focus_cost, double stamina_cost) {
	if (focus < focus_cost || stamina < stamina_cost) {
		return false;
	}
	focus -= focus_cost;
	stamina -= stamina_cost;
	since_spend = 0.0;
	return true;
}

void PlayerCombat::start_roll() {
	roll_elapsed = 0.0;
}

void PlayerCombat::end_roll() {
	roll_elapsed = -1.0;
}

bool PlayerCombat::is_invulnerable() const {
	return roll_elapsed >= iframe_start && roll_elapsed <= iframe_end;
}

void PlayerCombat::refill() {
	stamina = max_stamina;
	focus = max_focus;
	since_spend = stamina_delay;
}

double PlayerCombat::get_stamina() const {
	return stamina;
}

void PlayerCombat::set_stamina(double value) {
	stamina = CLAMP(value, 0.0, max_stamina);
}

double PlayerCombat::get_max_stamina() const {
	return max_stamina;
}

void PlayerCombat::set_max_stamina(double value) {
	max_stamina = MAX(1.0, value);
	stamina = MIN(stamina, max_stamina);
}

double PlayerCombat::get_focus() const {
	return focus;
}

void PlayerCombat::set_focus(double value) {
	focus = CLAMP(value, 0.0, max_focus);
}

double PlayerCombat::get_max_focus() const {
	return max_focus;
}

void PlayerCombat::set_max_focus(double value) {
	max_focus = MAX(1.0, value);
	focus = MIN(focus, max_focus);
}

void PlayerCombat::set_stamina_regen(double value) {
	stamina_regen = MAX(0.0, value);
}

double PlayerCombat::get_stamina_regen() const {
	return stamina_regen;
}

void PlayerCombat::set_focus_regen(double value) {
	focus_regen = MAX(0.0, value);
}

double PlayerCombat::get_focus_regen() const {
	return focus_regen;
}

void PlayerCombat::set_iframes(double start, double end) {
	iframe_start = MAX(0.0, start);
	iframe_end = MAX(iframe_start, end);
}

bool PlayerCombat::is_exhausted() const {
	return stamina < 1.0;
}

} // namespace avalon
