#ifndef AVALON_FOOT_IK_H
#define AVALON_FOOT_IK_H

#include <godot_cpp/classes/node.hpp>

namespace avalon {

// Two-probe foot planting. The caller raycasts the ground under each foot and
// hands the heights in; the solver returns how far the whole model has to drop
// (so the lower foot lands on the floor and never floats over stairs) and how
// far each foot has to lift to meet its own step.
//
// Only the player and the boss own one of these: regular enemies keep their
// baked animation and cost nothing.
class FootIk : public godot::Node {
	GDCLASS(FootIk, godot::Node)

	float reach = 0.65f; // how far below the pelvis a foot can find ground
	float max_lift = 0.32f; // largest correction, metres
	float smooth = 12.0f; // exponential approach, 1/s
	bool enabled = true;
	float offset = 0.0f; // current (smoothed) model drop, metres

protected:
	static void _bind_methods();

public:
	FootIk() = default;
	~FootIk() = default;

	void configure(float p_reach, float p_max_lift, float p_smooth);
	void set_enabled(bool p_enabled);
	bool is_enabled() const;
	float get_offset() const;

	// left_y / right_y are the ground heights under each foot in the same space
	// as pelvis_y (world Y works). Returns the new smoothed model offset.
	float solve(float left_y, float right_y, float pelvis_y, float delta);
	void reset();
};

} // namespace avalon

#endif
