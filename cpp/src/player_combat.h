#ifndef AVALON_PLAYER_COMBAT_H
#define AVALON_PLAYER_COMBAT_H

#include <godot_cpp/classes/node.hpp>

namespace avalon {

// Player resource rules: stamina (melee, roll, sprint), focus (magic, bow)
// and the roll's invulnerability window.
class PlayerCombat : public godot::Node {
	GDCLASS(PlayerCombat, godot::Node)

private:
	// Stamina is a brake, not a wall: running is free, swings cost little, and
	// the bar refills fast enough that combat never stops for a refill.
	double max_stamina = 130.0;
	double stamina = 130.0;
	double stamina_regen = 46.0;
	double stamina_delay = 0.22;
	double since_spend = 10.0;

	double max_focus = 100.0;
	double focus = 100.0;
	double focus_regen = 7.0;

	double roll_elapsed = -1.0;
	double iframe_start = 0.04;
	double iframe_end = 0.40;

protected:
	static void _bind_methods();

public:
	void tick(double delta);

	bool try_spend_stamina(double cost);
	void drain_stamina(double amount);
	bool try_spend_focus(double focus_cost, double stamina_cost);

	void start_roll();
	void end_roll();
	bool is_invulnerable() const;

	void refill();

	double get_stamina() const;
	void set_stamina(double value);
	double get_max_stamina() const;
	void set_max_stamina(double value);
	double get_focus() const;
	void set_focus(double value);
	double get_max_focus() const;
	void set_max_focus(double value);
	// Stat-sheet tuning: the level-up screen pushes these on every point spent.
	void set_stamina_regen(double value);
	double get_stamina_regen() const;
	void set_focus_regen(double value);
	double get_focus_regen() const;
	void set_iframes(double start, double end);
	bool is_exhausted() const;
};

} // namespace avalon

#endif
