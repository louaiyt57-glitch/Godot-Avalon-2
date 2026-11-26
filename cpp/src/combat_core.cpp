#include "combat_core.h"

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

void avalon::CombatCore::_bind_methods() {
	ClassDB::bind_method(D_METHOD("apply_hit", "damage", "poise_damage", "blocked"), &avalon::CombatCore::apply_hit);
	ClassDB::bind_method(D_METHOD("heal", "amount"), &avalon::CombatCore::heal);
	ClassDB::bind_method(D_METHOD("reset", "new_poise_max"), &avalon::CombatCore::reset);
	ClassDB::bind_method(D_METHOD("get_poise"), &avalon::CombatCore::get_poise);
	ClassDB::bind_method(D_METHOD("get_poise_ratio"), &avalon::CombatCore::get_poise_ratio);
	ClassDB::bind_method(D_METHOD("is_stunned"), &avalon::CombatCore::is_stunned);
	ClassDB::bind_method(D_METHOD("get_stun_left"), &avalon::CombatCore::get_stun_left);
	ClassDB::bind_method(D_METHOD("damage_multiplier"), &avalon::CombatCore::damage_multiplier);
}

double avalon::CombatCore::damage_multiplier() const {
	return stun_left > 0.0 ? 1.5 : 1.0;
}

void avalon::CombatCore::_physics_process(double delta) {
	if (stun_left > 0.0) {
		stun_left -= delta;
		if (stun_left < 0.0) {
			stun_left = 0.0;
		}
	}
	if (poise < poise_max) {
		poise = MIN(poise + poise_regen * delta, poise_max);
	}
}

bool avalon::CombatCore::apply_hit(double damage, double poise_damage, bool blocked) {
	double effective = blocked ? damage * 0.3 : damage;
	(void)effective; // damage application stays in GDScript HP layer for now
	poise -= blocked ? poise_damage * 0.5 : poise_damage;
	if (poise <= 0.0) {
		poise = poise_max * 0.5;
		stun_left = poise_break_stun;
		return true;
	}
	return false;
}

void avalon::CombatCore::heal(double amount) {
	poise = MIN(poise + amount, poise_max);
}

void avalon::CombatCore::reset(double new_poise_max) {
	poise_max = new_poise_max;
	poise = new_poise_max;
	stun_left = 0.0;
}

double avalon::CombatCore::get_poise() const {
	return poise;
}

double avalon::CombatCore::get_poise_ratio() const {
	return poise_max > 0.0 ? poise / poise_max : 0.0;
}

bool avalon::CombatCore::is_stunned() const {
	return stun_left > 0.0;
}

double avalon::CombatCore::get_stun_left() const {
	return stun_left;
}
