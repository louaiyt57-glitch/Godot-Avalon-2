#ifndef AVALON_HITBOX_POOL_H
#define AVALON_HITBOX_POOL_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>

namespace avalon {

// Reusable melee hitboxes: fixed slots, no allocation, and each box only
// exists between arm() and disarm(). A box remembers who it already hit for
// the current swing, so a wide arc never damages the same actor twice.
class HitboxPool : public godot::Node {
	GDCLASS(HitboxPool, godot::Node)

	static constexpr int MAX_SLOTS = 4;

	struct Slot {
		godot::Vector3 center;
		godot::Vector3 facing;
		float reach = 0.0f;
		float dot_min = 0.0f;
		float damage = 0.0f;
		bool heavy = false;
		bool armed = false;
		uint64_t hit_mask = 0; // one bit per tested position, reset on arm()
	};

	Slot slots[MAX_SLOTS];
	int active = 0;

protected:
	static void _bind_methods();

public:
	HitboxPool() = default;
	~HitboxPool() = default;

	void arm(int slot, const godot::Vector3 &center, const godot::Vector3 &facing, float reach, float dot_min, float damage, bool heavy);
	void disarm(int slot);
	void disarm_all();
	bool is_armed(int slot) const;
	int get_active_count() const;
	float get_damage(int slot) const;
	bool is_heavy(int slot) const;

	// Returns the indices of the positions inside the box this call that were
	// not inside it before (a second call for the same swing returns none).
	godot::PackedInt32Array test(int slot, const godot::PackedVector3Array &positions);
};

} // namespace avalon

#endif
