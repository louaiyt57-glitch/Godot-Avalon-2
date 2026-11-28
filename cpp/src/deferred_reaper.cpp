#include "deferred_reaper.h"

#include <godot_cpp/classes/collision_object3d.hpp>
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

void DeferredReaper::_bind_methods() {
	ClassDB::bind_method(D_METHOD("enqueue", "node"), &DeferredReaper::enqueue);
	ClassDB::bind_method(D_METHOD("flush"), &DeferredReaper::flush);
	ClassDB::bind_method(D_METHOD("set_per_frame", "value"), &DeferredReaper::set_per_frame);
	ClassDB::bind_method(D_METHOD("get_per_frame"), &DeferredReaper::get_per_frame);
	ClassDB::bind_method(D_METHOD("get_pending_count"), &DeferredReaper::pending_count);
	ADD_PROPERTY(PropertyInfo(Variant::INT, "per_frame"), "set_per_frame", "get_per_frame");
}

void DeferredReaper::_notification(int p_what) {
	if (p_what == NOTIFICATION_READY) {
		set_process(true);
		return;
	}
	if (p_what != NOTIFICATION_PROCESS) {
		return;
	}
	int freed = 0;
	while (!pending.is_empty() && freed < per_frame) {
		Node *node = pending[pending.size() - 1];
		pending.remove_at(pending.size() - 1);
		freed++;
		if (node != nullptr && ObjectDB::get_instance(node->get_instance_id()) == node) {
			node->queue_free();
		}
	}
	if (pending.is_empty()) {
		set_process(false);
	}
}

void DeferredReaper::enqueue(Node *node) {
	if (node == nullptr || ObjectDB::get_instance(node->get_instance_id()) != node) {
		return;
	}
	if (CollisionObject3D *body = Object::cast_to<CollisionObject3D>(node)) {
		body->set_collision_layer(0);
	}
	Node3D *n3 = Object::cast_to<Node3D>(node);
	if (n3 != nullptr) {
		n3->hide();
	}
	node->set_process(false);
	node->set_physics_process(false);
	pending.push_back(node);
	set_process(true);
}

void DeferredReaper::flush() {
	while (!pending.is_empty()) {
		Node *node = pending[pending.size() - 1];
		pending.remove_at(pending.size() - 1);
		if (node != nullptr && ObjectDB::get_instance(node->get_instance_id()) == node) {
			node->queue_free();
		}
	}
	set_process(false);
}

void DeferredReaper::set_per_frame(int value) {
	per_frame = value < 1 ? 1 : value;
}

int DeferredReaper::get_per_frame() const {
	return per_frame;
}

int DeferredReaper::pending_count() const {
	return pending.size();
}

} // namespace avalon
