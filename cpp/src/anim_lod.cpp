#include "anim_lod.h"

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

void AnimationLod::_bind_methods() {
	ClassDB::bind_method(D_METHOD("configure", "near", "far", "mid"), &AnimationLod::configure, DEFVAL(0.0f));
	ClassDB::bind_method(D_METHOD("get_near_distance"), &AnimationLod::get_near_distance);
	ClassDB::bind_method(D_METHOD("get_mid_distance"), &AnimationLod::get_mid_distance);
	ClassDB::bind_method(D_METHOD("get_far_distance"), &AnimationLod::get_far_distance);
	ClassDB::bind_method(D_METHOD("set_skip_divisor", "divisor"), &AnimationLod::set_skip_divisor);
	ClassDB::bind_method(D_METHOD("get_skip_divisor"), &AnimationLod::get_skip_divisor);
	ClassDB::bind_method(D_METHOD("set_enabled", "enabled"), &AnimationLod::set_enabled);
	ClassDB::bind_method(D_METHOD("is_enabled"), &AnimationLod::is_enabled);
	ClassDB::bind_method(D_METHOD("is_animating"), &AnimationLod::is_animating);
	ClassDB::bind_method(D_METHOD("advance", "distance"), &AnimationLod::advance);
	ClassDB::bind_method(D_METHOD("should_animate", "distance"), &AnimationLod::should_animate);
	ClassDB::bind_method(D_METHOD("reset"), &AnimationLod::reset);
}

void AnimationLod::configure(float p_near, float p_far, float p_mid) {
	near_distance = MAX(p_near, 1.0f);
	far_distance = MAX(p_far, near_distance + 1.0f);
	mid_distance = p_mid > 0.0f ? CLAMP(p_mid, near_distance, far_distance) : (near_distance + far_distance) * 0.5f;
}

float AnimationLod::get_near_distance() const {
	return near_distance;
}

float AnimationLod::get_mid_distance() const {
	return mid_distance;
}

float AnimationLod::get_far_distance() const {
	return far_distance;
}

void AnimationLod::set_skip_divisor(int p_divisor) {
	skip_divisor = MAX(p_divisor, 1);
}

int AnimationLod::get_skip_divisor() const {
	return skip_divisor;
}

void AnimationLod::set_enabled(bool p_enabled) {
	enabled = p_enabled;
	if (!enabled) {
		animating = true;
	}
}

bool AnimationLod::is_enabled() const {
	return enabled;
}

bool AnimationLod::is_animating() const {
	return animating;
}

bool AnimationLod::should_animate(float p_distance) {
	return advance(p_distance) != ADVANCE_PARKED;
}

int AnimationLod::advance(float p_distance) {
	tick++;
	if (!enabled) {
		animating = true;
		return ADVANCE_RUN;
	}
	if (animating) {
		if (p_distance > far_distance) {
			animating = false;
			return ADVANCE_PARKED;
		}
	} else {
		if (p_distance < near_distance) {
			animating = true;
		} else {
			return ADVANCE_PARKED;
		}
	}
	if (p_distance > mid_distance) {
		// Frame skipping: the skeleton is only advanced on every Nth tick, so a
		// mid-distance enemy costs a fraction of the animation work while the
		// animation itself still plays at the right speed.
		return (tick % skip_divisor) == 0 ? ADVANCE_RUN : ADVANCE_SKIP;
	}
	return ADVANCE_RUN;
}

void AnimationLod::reset() {
	animating = true;
	tick = 0;
}

} // namespace avalon
