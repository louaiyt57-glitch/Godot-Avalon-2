#include "foot_ik.h"

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

void FootIk::_bind_methods() {
	ClassDB::bind_method(D_METHOD("configure", "reach", "max_lift", "smooth"), &FootIk::configure);
	ClassDB::bind_method(D_METHOD("set_enabled", "enabled"), &FootIk::set_enabled);
	ClassDB::bind_method(D_METHOD("is_enabled"), &FootIk::is_enabled);
	ClassDB::bind_method(D_METHOD("get_offset"), &FootIk::get_offset);
	ClassDB::bind_method(D_METHOD("solve", "left_y", "right_y", "pelvis_y", "delta"), &FootIk::solve);
	ClassDB::bind_method(D_METHOD("reset"), &FootIk::reset);
}

void FootIk::configure(float p_reach, float p_max_lift, float p_smooth) {
	reach = MAX(p_reach, 0.05f);
	max_lift = MAX(p_max_lift, 0.0f);
	smooth = MAX(p_smooth, 0.1f);
}

void FootIk::set_enabled(bool p_enabled) {
	enabled = p_enabled;
	if (!enabled) {
		offset = 0.0f;
	}
}

bool FootIk::is_enabled() const {
	return enabled;
}

float FootIk::get_offset() const {
	return offset;
}

float FootIk::solve(float left_y, float right_y, float pelvis_y, float delta) {
	if (!enabled) {
		offset = 0.0f;
		return 0.0f;
	}
	// Ground under the lower foot is the real floor; the pelvis may only move
	// down while that foot is inside reach, which keeps the character from
	// snapping to a floor far below when it jumps.
	const float lower = MIN(left_y, right_y);
	const float drop = pelvis_y - lower;
	float want = 0.0f;
	if (drop > 0.0f && drop < reach) {
		want = -MIN(drop, max_lift);
	}
	// Exponential smoothing, framerate independent.
	const float t = 1.0f - expf(-smooth * MAX(delta, 0.0f));
	offset += (want - offset) * t;
	return offset;
}

void FootIk::reset() {
	offset = 0.0f;
}

} // namespace avalon
