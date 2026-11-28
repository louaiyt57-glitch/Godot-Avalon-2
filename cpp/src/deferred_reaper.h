#ifndef AVALON_DEFERRED_REAPER_H
#define AVALON_DEFERRED_REAPER_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/templates/vector.hpp>

namespace avalon {

// Godot has no tracing garbage collector, so the equivalent of an incremental
// GC is spreading node destruction over frames instead of freeing everything
// inside the combat frame. Nodes are hidden and disabled immediately, then
// deleted a few per frame (or all at once during a rest / loading screen).
class DeferredReaper : public godot::Node {
	GDCLASS(DeferredReaper, godot::Node)

private:
	godot::Vector<godot::Node *> pending;
	int per_frame = 2;

protected:
	static void _bind_methods();
	void _notification(int p_what);

public:
	void enqueue(godot::Node *node);
	void flush();
	void set_per_frame(int value);
	int get_per_frame() const;
	int pending_count() const;
};

} // namespace avalon

#endif
