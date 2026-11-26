#include "hit_stop.h"

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

void HitStop::_bind_methods() {
	ClassDB::bind_method(D_METHOD("trigger", "seconds"), &HitStop::trigger);
	ClassDB::bind_method(D_METHOD("is_active"), &HitStop::is_active);
}

HitStop::HitStop() {
	set_process_mode(Node::PROCESS_MODE_ALWAYS);
}

void HitStop::_process(double delta) {
	(void)delta;
	if (remaining <= 0.0) {
		return;
	}
	const uint64_t now = Time::get_singleton()->get_ticks_usec();
	const double real_dt = (double)(now - last_ticks) / 1000000.0;
	last_ticks = now;
	remaining -= real_dt;
	if (remaining <= 0.0) {
		remaining = 0.0;
		Engine::get_singleton()->set_time_scale(1.0);
	}
}

void HitStop::trigger(double seconds) {
	const double clamped = CLAMP(seconds, 0.0, 0.2);
	if (clamped <= 0.0) {
		return;
	}
	remaining = MAX(remaining, clamped);
	last_ticks = Time::get_singleton()->get_ticks_usec();
	Engine::get_singleton()->set_time_scale(frozen_scale);
}

bool HitStop::is_active() const {
	return remaining > 0.0;
}

} // namespace avalon
