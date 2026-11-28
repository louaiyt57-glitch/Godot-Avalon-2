#include "light_probe_grid.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>

using namespace godot;

namespace avalon {

void LightProbeGrid::_bind_methods() {
	ClassDB::bind_method(D_METHOD("add_probe", "position", "color", "energy"), &LightProbeGrid::add_probe);
	ClassDB::bind_method(D_METHOD("clear_probes"), &LightProbeGrid::clear_probes);
	ClassDB::bind_method(D_METHOD("sample", "position"), &LightProbeGrid::sample);
	ClassDB::bind_method(D_METHOD("sample_energy", "position"), &LightProbeGrid::sample_energy);
	ClassDB::bind_method(D_METHOD("get_count"), &LightProbeGrid::get_count);
}

void LightProbeGrid::add_probe(const Vector3 &pos, const Color &color, float energy) {
	if (count >= MAX_PROBES) {
		return;
	}
	Probe &p = probes[count++];
	p.x = pos.x;
	p.y = pos.y;
	p.z = pos.z;
	p.r = color.r;
	p.g = color.g;
	p.b = color.b;
	p.energy = energy;
}

void LightProbeGrid::clear_probes() {
	count = 0;
}

Color LightProbeGrid::sample(const Vector3 &pos) const {
	if (count == 0) {
		return Color(1, 1, 1);
	}
	float wr = 0.0f, wg = 0.0f, wb = 0.0f, wsum = 0.0f;
	for (int i = 0; i < count; i++) {
		const Probe &p = probes[i];
		const float dx = p.x - pos.x;
		const float dy = p.y - pos.y;
		const float dz = p.z - pos.z;
		const float d2 = dx * dx + dy * dy + dz * dz + 0.25f;
		const float w = (p.energy / d2);
		wr += p.r * w;
		wg += p.g * w;
		wb += p.b * w;
		wsum += w;
	}
	if (wsum <= 0.0001f) {
		return Color(1, 1, 1);
	}
	return Color(wr / wsum, wg / wsum, wb / wsum);
}

float LightProbeGrid::sample_energy(const Vector3 &pos) const {
	if (count == 0) {
		return 0.0f;
	}
	// nearest probe drives the strength: inverse square, clamped
	float nearest = 1e9f;
	for (int i = 0; i < count; i++) {
		const Probe &p = probes[i];
		const float dx = p.x - pos.x;
		const float dy = p.y - pos.y;
		const float dz = p.z - pos.z;
		const float d = Math::sqrt(dx * dx + dy * dy + dz * dz);
		if (d < nearest) {
			nearest = d;
		}
	}
	return Math::clamp(probes[0].energy * 6.0f / (nearest + 0.6f), 0.0f, 1.4f);
}

int LightProbeGrid::get_count() const {
	return count;
}

} // namespace avalon
