#ifndef AVALON_LIGHT_PROBE_GRID_H
#define AVALON_LIGHT_PROBE_GRID_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/variant/color.hpp>
#include <godot_cpp/variant/vector3.hpp>

namespace avalon {

// A handful of baked light samples on the floor. Dynamic bodies (the player,
// knights, the boss) sample the nearest probes and get tinted by them, which is
// what light probes do without a GI system. Plain structs, fixed array.
class LightProbeGrid : public godot::Node {
	GDCLASS(LightProbeGrid, godot::Node)

public:
	struct Probe {
		float x, y, z;
		float r, g, b;
		float energy;
	};

	static const int MAX_PROBES = 64;

private:
	Probe probes[MAX_PROBES];
	int count = 0;

protected:
	static void _bind_methods();

public:
	void add_probe(const godot::Vector3 &pos, const godot::Color &color, float energy);
	void clear_probes();
	godot::Color sample(const godot::Vector3 &pos) const;
	float sample_energy(const godot::Vector3 &pos) const;
	int get_count() const;
};

} // namespace avalon

#endif
