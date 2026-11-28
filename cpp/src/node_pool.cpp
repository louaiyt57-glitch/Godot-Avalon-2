#include "node_pool.h"

#include <godot_cpp/classes/collision_object3d.hpp>
#include <godot_cpp/core/class_db.hpp>

using namespace godot;

namespace avalon {

void NodePool::_bind_methods() {
	ClassDB::bind_method(D_METHOD("configure", "scene", "prewarm"), &NodePool::configure);
	ClassDB::bind_method(D_METHOD("acquire"), &NodePool::acquire);
	ClassDB::bind_method(D_METHOD("release", "node"), &NodePool::release);
	ClassDB::bind_method(D_METHOD("get_free_count"), &NodePool::free_count);
	ClassDB::bind_method(D_METHOD("get_created_count"), &NodePool::created_count);
}

void NodePool::park(Node *node) {
	if (node == nullptr) {
		return;
	}
	if (node->has_method("on_pool_release")) {
		node->call("on_pool_release");
	}
	if (CollisionObject3D *body = Object::cast_to<CollisionObject3D>(node)) {
		node->set_meta("pool_layer", body->get_collision_layer());
		body->set_collision_layer(0);
	}
	Node3D *n3 = Object::cast_to<Node3D>(node);
	if (n3 != nullptr) {
		n3->hide();
	}
	node->set_process(false);
	node->set_physics_process(false);
	node->set_process_unhandled_input(false);
}

void NodePool::configure(const Ref<PackedScene> &p_scene, int prewarm) {
	scene = p_scene;
	for (int i = 0; i < prewarm; i++) {
		if (scene.is_valid()) {
			// instantiate a copy and park it, so the first real acquire is free
			Node *n = scene->instantiate();
			if (n != nullptr) {
				add_child(n);
				created++;
				park(n);
				parked.push_back(n);
			}
		}
	}
}

Node3D *NodePool::acquire() {
	Node *node = nullptr;
	while (!parked.is_empty()) {
		Node *candidate = parked[parked.size() - 1];
		parked.remove_at(parked.size() - 1);
		if (candidate != nullptr && ObjectDB::get_instance(candidate->get_instance_id()) == candidate && candidate->is_inside_tree()) {
			node = candidate;
			break;
		}
	}
	bool fresh = false;
	if (node == nullptr) {
		if (!scene.is_valid()) {
			return nullptr;
		}
		node = scene->instantiate();
		if (node == nullptr) {
			return nullptr;
		}
		add_child(node);
		created++;
		fresh = true;
	}
	if (!fresh) {
		if (CollisionObject3D *body = Object::cast_to<CollisionObject3D>(node)) {
			body->set_collision_layer((uint32_t)(int)node->get_meta("pool_layer", 1));
		}
		Node3D *n3 = Object::cast_to<Node3D>(node);
		if (n3 != nullptr) {
			n3->show();
		}
		node->set_process(true);
		node->set_physics_process(true);
		node->set_process_unhandled_input(true);
	}
	if (node->has_method("on_pool_acquire")) {
		node->call("on_pool_acquire");
	}
	return Object::cast_to<Node3D>(node);
}

void NodePool::release(Node *node) {
	if (node == nullptr || ObjectDB::get_instance(node->get_instance_id()) != node || !node->is_inside_tree()) {
		return;
	}
	if (node->get_parent() != this) {
		node->reparent(this, false);
	}
	if (created >= hard_cap && parked.size() > hard_cap) {
		node->queue_free();
		return;
	}
	park(node);
	parked.push_back(node);
}

int NodePool::free_count() const {
	return parked.size();
}

int NodePool::created_count() const {
	return created;
}

} // namespace avalon
