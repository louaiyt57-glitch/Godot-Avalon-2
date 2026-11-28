#include "hit_ledger.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/typed_array.hpp>

using namespace godot;

namespace avalon {

void HitLedger::_bind_methods() {
	ClassDB::bind_method(D_METHOD("record", "target", "damage", "heavy"), &HitLedger::record);
	ClassDB::bind_method(D_METHOD("flush"), &HitLedger::flush);
	ClassDB::bind_method(D_METHOD("clear"), &HitLedger::clear);
	ClassDB::bind_method(D_METHOD("get_pending_count"), &HitLedger::pending_count);
	ClassDB::bind_method(D_METHOD("get_total_damage"), &HitLedger::get_total_damage);
}

void HitLedger::record(Object *target, float damage, bool heavy) {
	if (target == nullptr) {
		return;
	}
	if (count >= CAPACITY) {
		// keep the newest hits: slide the fixed array left by one slot
		for (int i = 1; i < CAPACITY; i++) {
			events[i - 1] = events[i];
		}
		count = CAPACITY - 1;
	}
	HitEvent &e = events[count++];
	e.target_id = target->get_instance_id();
	e.damage = damage;
	e.heavy = heavy;
	total += damage;
}

Array HitLedger::flush() {
	Array out;
	if (count == 0) {
		return out;
	}
	// merge equal targets in place: O(n^2) on at most 96 POD entries, no alloc
	int merged = 0;
	bool used[CAPACITY] = { false };
	for (int i = 0; i < count; i++) {
		if (used[i]) {
			continue;
		}
		float sum = events[i].damage;
		bool heavy = events[i].heavy;
		for (int j = i + 1; j < count; j++) {
			if (used[j] || events[j].target_id != events[i].target_id) {
				continue;
			}
			sum += events[j].damage;
			heavy = heavy || events[j].heavy;
			used[j] = true;
		}
		Object *target = ObjectDB::get_instance(events[i].target_id);
		if (target == nullptr) {
			continue;
		}
		Array entry;
		entry.push_back(target);
		entry.push_back(sum);
		entry.push_back(heavy);
		out.push_back(entry);
		merged++;
	}
	count = 0;
	return out;
}

void HitLedger::clear() {
	count = 0;
}

int HitLedger::pending_count() const {
	return count;
}

float HitLedger::get_total_damage() const {
	return total;
}

} // namespace avalon
