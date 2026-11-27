#include "teleport_dodge.h"

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

TeleportDodge::TeleportDodge() {
	set_process(true);
}

void TeleportDodge::_bind_methods() {
	ClassDB::bind_method(D_METHOD("try_use"), &TeleportDodge::try_use);
	ClassDB::bind_method(D_METHOD("get_charges"), &TeleportDodge::get_charges);
	ClassDB::bind_method(D_METHOD("get_max_charges"), &TeleportDodge::get_max_charges);
	ClassDB::bind_method(D_METHOD("get_cooldown_left"), &TeleportDodge::get_cooldown_left);
	ClassDB::bind_method(D_METHOD("is_ready"), &TeleportDodge::is_ready);
	ClassDB::bind_method(D_METHOD("reset"), &TeleportDodge::reset);
	ClassDB::bind_method(D_METHOD("set_cooldown", "seconds"), &TeleportDodge::set_cooldown);
	ClassDB::bind_method(D_METHOD("tick", "delta"), &TeleportDodge::tick);
}

void TeleportDodge::tick(double delta) {
	_process(delta);
}

void TeleportDodge::_process(double delta) {
	if (cd_left <= 0.0) {
		return;
	}
	cd_left -= delta;
	if (cd_left <= 0.0) {
		cd_left = 0.0;
		charges = max_charges; // all three refill together
	}
}

bool TeleportDodge::try_use() {
	if (charges <= 0) {
		return false;
	}
	charges -= 1;
	if (charges == 0) {
		cd_left = cooldown;
	}
	return true;
}

int TeleportDodge::get_charges() const { return charges; }
int TeleportDodge::get_max_charges() const { return max_charges; }
double TeleportDodge::get_cooldown_left() const { return cd_left; }
bool TeleportDodge::is_ready() const { return charges > 0; }

void TeleportDodge::set_cooldown(double seconds) {
	cooldown = seconds;
}

void TeleportDodge::reset() {
	charges = max_charges;
	cd_left = 0.0;
}

} // namespace avalon
