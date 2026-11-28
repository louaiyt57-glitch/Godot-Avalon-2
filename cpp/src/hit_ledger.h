#ifndef AVALON_HIT_LEDGER_H
#define AVALON_HIT_LEDGER_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/array.hpp>

namespace avalon {

// Hits are collected in a fixed array of plain structs (no Variant, no
// Dictionary, no per-hit heap allocation) and merged per target once a frame.
// Three hits from one swing therefore cost one script call and one damage
// number instead of three.
class HitLedger : public godot::Node {
	GDCLASS(HitLedger, godot::Node)

public:
	struct HitEvent {
		uint64_t target_id;
		float damage;
		bool heavy;
	};

	static const int CAPACITY = 96;

private:
	HitEvent events[CAPACITY];
	int count = 0;
	float total = 0.0f;

protected:
	static void _bind_methods();

public:
	void record(godot::Object *target, float damage, bool heavy);
	// Merged per target: [[Node3D target, float damage, bool heavy], ...]
	godot::Array flush();
	void clear();
	int pending_count() const;
	float get_total_damage() const;
};

} // namespace avalon

#endif
