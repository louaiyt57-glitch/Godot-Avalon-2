#ifndef AVALON_NODE_POOL_H
#define AVALON_NODE_POOL_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/packed_scene.hpp>
#include <godot_cpp/templates/vector.hpp>

namespace avalon {

// Recycles scene instances instead of instantiating and freeing them.
// Parked nodes keep their meshes/materials/shaders alive, so re-using one is a
// visibility + process toggle: no allocation, no shader compile, no GC spike.
class NodePool : public godot::Node {
	GDCLASS(NodePool, godot::Node)

private:
	godot::Ref<godot::PackedScene> scene;
	godot::Vector<godot::Node *> parked;
	int created = 0;
	int hard_cap = 96;

	static void park(godot::Node *node);

protected:
	static void _bind_methods();

public:
	void configure(const godot::Ref<godot::PackedScene> &p_scene, int prewarm);
	// Returns a ready, visible node placed under this pool, or null.
	godot::Node3D *acquire();
	void release(godot::Node *node);

	int free_count() const;
	int created_count() const;
};

} // namespace avalon

#endif
