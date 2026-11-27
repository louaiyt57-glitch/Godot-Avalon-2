#ifndef AVALON_TELEPORT_DODGE_H
#define AVALON_TELEPORT_DODGE_H

#include <godot_cpp/classes/node.hpp>

namespace avalon {

// Charge-gated dodge: three uses back to back, then a 7 s cooldown that
// refills all three at once. Counts down in real time.
class TeleportDodge : public godot::Node {
	GDCLASS(TeleportDodge, godot::Node)

private:
	int max_charges = 3;
	int charges = 3;
	double cooldown = 7.0;
	double cd_left = 0.0;

protected:
	static void _bind_methods();

public:
	TeleportDodge();
	void _process(double delta) override;

	bool try_use();
	int get_charges() const;
	int get_max_charges() const;
	double get_cooldown_left() const;
	bool is_ready() const;
	void reset();
	void set_cooldown(double seconds);
	void tick(double delta);
};

} // namespace avalon

#endif
