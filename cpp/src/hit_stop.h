#ifndef AVALON_HIT_STOP_H
#define AVALON_HIT_STOP_H

#include <godot_cpp/classes/node.hpp>

namespace avalon {

// Freezes game time briefly on impactful hits. Counts down in real time so
// the freeze ends even while Engine.time_scale is near zero.
class HitStop : public godot::Node {
	GDCLASS(HitStop, godot::Node)

private:
	double remaining = 0.0;
	double frozen_scale = 0.02;
	uint64_t last_ticks = 0;

protected:
	static void _bind_methods();

public:
	HitStop();
	void _process(double delta) override;
	void trigger(double seconds);
	bool is_active() const;
};

} // namespace avalon

#endif
