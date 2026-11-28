#ifndef AVALON_ANIM_LOD_H
#define AVALON_ANIM_LOD_H

#include <godot_cpp/classes/node.hpp>

namespace avalon {

// Animation level of detail for one actor:
//   near band  -> animate every physics tick
//   mid band   -> advance the skeleton on every second tick (half the rate)
//   far band   -> park the AnimationPlayer completely
// The bands overlap (hysteresis), so an actor standing on a border does not
// flip its animation player on every tick.
class AnimationLod : public godot::Node {
	GDCLASS(AnimationLod, godot::Node)

	enum Advance {
		ADVANCE_RUN = 0,
		ADVANCE_SKIP = 1,
		ADVANCE_PARKED = 2,
	};

	float near_distance = 12.0f;
	float mid_distance = 22.0f;
	float far_distance = 30.0f;
	int skip_divisor = 2;
	bool enabled = true;
	bool animating = true;
	int tick = 0;

protected:
	static void _bind_methods();

public:
	AnimationLod() = default;
	~AnimationLod() = default;

	void configure(float p_near, float p_far, float p_mid = 0.0f);
	float get_near_distance() const;
	float get_mid_distance() const;
	float get_far_distance() const;
	void set_skip_divisor(int p_divisor);
	int get_skip_divisor() const;
	void set_enabled(bool p_enabled);
	bool is_enabled() const;
	bool is_animating() const;

	// Called once per physics tick: 0 = animate, 1 = freeze for this tick,
	// 2 = parked (the animation player can be disabled).
	int advance(float distance);
	bool should_animate(float distance);
	void reset();
};

} // namespace avalon

#endif
