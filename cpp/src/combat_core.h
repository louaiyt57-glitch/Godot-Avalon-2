#ifndef AVALON_COMBAT_CORE_H
#define AVALON_COMBAT_CORE_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/character_body3d.hpp>
#include <godot_cpp/variant/variant.hpp>

namespace avalon {

// Pure-C++ damage and stagger model shared by player, enemies and the boss.
// Lives in GDExtension so combat maths run natively on phone CPUs.
class CombatCore : public godot::Node {
	GDCLASS(CombatCore, godot::Node)

private:
	double poise = 40.0;
	double poise_max = 40.0;
	double poise_regen = 8.0;
	double poise_break_stun = 1.2;
	double stun_left = 0.0;

protected:
	static void _bind_methods();

public:
	void _physics_process(double delta) override;

	// Returns true when the hit breaks poise (target staggers).
	bool apply_hit(double damage, double poise_damage, bool blocked);
	void heal(double amount);
	void reset(double new_poise_max);

	double get_poise() const;
	double get_poise_ratio() const;
	bool is_stunned() const;
	double get_stun_left() const;
	// Staggered targets take bonus damage (punish window).
	double damage_multiplier() const;
};

} // namespace avalon

#endif
