#include "hitbox_pool.h"

#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

void HitboxPool::_bind_methods() {
	ClassDB::bind_method(D_METHOD("arm", "slot", "center", "facing", "reach", "dot_min", "damage", "heavy"), &HitboxPool::arm);
	ClassDB::bind_method(D_METHOD("disarm", "slot"), &HitboxPool::disarm);
	ClassDB::bind_method(D_METHOD("disarm_all"), &HitboxPool::disarm_all);
	ClassDB::bind_method(D_METHOD("is_armed", "slot"), &HitboxPool::is_armed);
	ClassDB::bind_method(D_METHOD("get_active_count"), &HitboxPool::get_active_count);
	ClassDB::bind_method(D_METHOD("get_damage", "slot"), &HitboxPool::get_damage);
	ClassDB::bind_method(D_METHOD("is_heavy", "slot"), &HitboxPool::is_heavy);
	ClassDB::bind_method(D_METHOD("test", "slot", "positions"), &HitboxPool::test);
}

void HitboxPool::arm(int p_slot, const Vector3 &p_center, const Vector3 &p_facing, float p_reach, float p_dot_min, float p_damage, bool p_heavy) {
	if (p_slot < 0 || p_slot >= MAX_SLOTS) {
		return;
	}
	Slot &s = slots[p_slot];
	if (!s.armed) {
		active++;
	}
	s.center = p_center;
	s.facing = p_facing.length() > 0.0f ? p_facing.normalized() : Vector3(0, 0, 1);
	s.reach = MAX(p_reach, 0.0f);
	s.dot_min = CLAMP(p_dot_min, -1.0f, 1.0f);
	s.damage = p_damage;
	s.heavy = p_heavy;
	s.armed = true;
	s.hit_mask = 0;
}

void HitboxPool::disarm(int p_slot) {
	if (p_slot < 0 || p_slot >= MAX_SLOTS) {
		return;
	}
	if (slots[p_slot].armed) {
		active = MAX(active - 1, 0);
	}
	slots[p_slot].armed = false;
	slots[p_slot].hit_mask = 0;
}

void HitboxPool::disarm_all() {
	for (int i = 0; i < MAX_SLOTS; i++) {
		slots[i].armed = false;
		slots[i].hit_mask = 0;
	}
	active = 0;
}

bool HitboxPool::is_armed(int p_slot) const {
	if (p_slot < 0 || p_slot >= MAX_SLOTS) {
		return false;
	}
	return slots[p_slot].armed;
}

int HitboxPool::get_active_count() const {
	return active;
}

float HitboxPool::get_damage(int p_slot) const {
	if (p_slot < 0 || p_slot >= MAX_SLOTS) {
		return 0.0f;
	}
	return slots[p_slot].damage;
}

bool HitboxPool::is_heavy(int p_slot) const {
	if (p_slot < 0 || p_slot >= MAX_SLOTS) {
		return false;
	}
	return slots[p_slot].heavy;
}

PackedInt32Array HitboxPool::test(int p_slot, const PackedVector3Array &p_positions) {
	PackedInt32Array out;
	if (p_slot < 0 || p_slot >= MAX_SLOTS) {
		return out;
	}
	Slot &s = slots[p_slot];
	if (!s.armed) {
		return out;
	}
	const int count = p_positions.size();
	for (int i = 0; i < count && i < 64; i++) {
		const uint64_t bit = 1ULL << i;
		if (s.hit_mask & bit) {
			continue;
		}
		const Vector3 to = p_positions[i] - s.center;
		Vector3 flat(to.x, 0.0f, to.z);
		const float len = flat.length();
		if (len > s.reach) {
			continue;
		}
		if (len > 0.0001f) {
			const Vector3 dir = flat / len;
			if (dir.dot(Vector3(s.facing.x, 0.0f, s.facing.z)) < s.dot_min) {
				continue;
			}
		}
		if (ABS(to.y) > 1.6f) {
			continue;
		}
		s.hit_mask |= bit;
		out.push_back(i);
	}
	return out;
}

} // namespace avalon
