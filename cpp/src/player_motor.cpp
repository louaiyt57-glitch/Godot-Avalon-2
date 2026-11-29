#include "player_motor.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/classes/world3d.hpp>
#include <godot_cpp/classes/camera3d.hpp>
#include <godot_cpp/classes/physics_direct_space_state3d.hpp>
#include <godot_cpp/classes/physics_ray_query_parameters3d.hpp>
#include <cmath>
#include <random>

static double avalon_rand_shake() {
	static std::mt19937 rng(1337u);
	std::uniform_real_distribution<double> d(-1.0, 1.0);
	return d(rng);
}

using namespace godot;

namespace avalon {

void PlayerMotor::_bind_methods() {
	ClassDB::bind_method(D_METHOD("bind_nodes", "body", "model", "cam_pivot", "cam_rig"), &PlayerMotor::bind_nodes);
	ClassDB::bind_method(D_METHOD("tick", "delta", "input", "sprinting", "lock_target"), &PlayerMotor::tick);
	ClassDB::bind_method(D_METHOD("tick_forced", "delta", "forced_vel"), &PlayerMotor::tick_forced);
	ClassDB::bind_method(D_METHOD("update_camera", "delta", "lock_target"), &PlayerMotor::update_camera);
	ClassDB::bind_method(D_METHOD("basis_yaw_vector", "input"), &PlayerMotor::basis_yaw_vector);
	ClassDB::bind_method(D_METHOD("add_shake", "amount"), &PlayerMotor::add_shake);
	ClassDB::bind_method(D_METHOD("add_camera_delta", "dx", "dy", "sens"), &PlayerMotor::add_camera_delta);
	ClassDB::bind_method(D_METHOD("face_toward", "target_pos"), &PlayerMotor::face_toward);
	ClassDB::bind_method(D_METHOD("face_velocity"), &PlayerMotor::face_velocity);
	ClassDB::bind_method(D_METHOD("set_speed_scale", "scale"), &PlayerMotor::set_speed_scale);
	ClassDB::bind_method(D_METHOD("get_speed_scale"), &PlayerMotor::get_speed_scale);
	ClassDB::bind_method(D_METHOD("get_yaw"), &PlayerMotor::get_yaw);
	ClassDB::bind_method(D_METHOD("get_pitch"), &PlayerMotor::get_pitch);
	ClassDB::bind_method(D_METHOD("set_yaw", "yaw"), &PlayerMotor::set_yaw);
}

void PlayerMotor::bind_nodes(CharacterBody3D *p_body, Node3D *p_model, Node3D *p_cam_pivot, Node3D *p_cam_rig) {
	body = p_body;
	model = p_model;
	cam_pivot = p_cam_pivot;
	cam_rig = p_cam_rig;
}

Vector3 PlayerMotor::basis_yaw_vector(const Vector2 &input) const {
	return Vector3(input.x, 0.0, input.y).rotated(Vector3(0, 1, 0), (float)yaw);
}

double PlayerMotor::tick(double delta, const Vector2 &input, bool sprinting, Node3D *lock_target) {
	if (body == nullptr) {
		return 0.0;
	}
	Vector3 vel = body->get_velocity();
	const bool on_floor = body->is_on_floor();

	if (on_floor) {
		vel.y = -2.0;
	} else {
		const double g = vel.y >= 0.0 ? GRAVITY : GRAVITY * FALL_GRAVITY_MULT;
		vel.y = MAX(vel.y - g * delta, -TERMINAL_FALL);
	}
	const double accel = on_floor ? ACCEL_GROUND : ACCEL_AIR;

	const double speed = (sprinting ? SPRINT_SPEED : WALK_SPEED) * speed_scale;
	Vector3 dir = Vector3(0, 0, 0);
	if (input.length_squared() > 0.0) {
		dir = basis_yaw_vector(input);
		dir.y = 0.0;
		dir = dir.normalized() * speed;
	}
	const double step = accel * delta * speed;
	vel.x = Math::move_toward((double)vel.x, (double)dir.x, step);
	vel.z = Math::move_toward((double)vel.z, (double)dir.z, step);
	body->set_velocity(vel);
	body->move_and_slide();

	if (model != nullptr) {
		if (lock_target != nullptr) {
			face_toward(lock_target->get_global_position());
		} else if (input.length_squared() > 0.0) {
			Vector3 v = body->get_velocity();
			if (Vector2(v.x, v.z).length() > 0.1) {
				// The player mesh's front is -Z, so yaw aims -Z at the direction.
				const double target = Math::atan2(-v.x, -v.z);
				const double cur = (double)model->get_rotation().y;
				double diff = Math::wrapf(target - cur, -Math_PI, Math_PI);
				model->set_rotation(Vector3(0, cur + diff * (float)MIN(1.0, delta * 12.0), 0));
			}
		}
	}
	const Vector3 after = body->get_velocity();
	return Vector2(after.x, after.z).length();
}

void PlayerMotor::tick_forced(double delta, const Vector3 &forced_vel) {
	if (body == nullptr) {
		return;
	}
	Vector3 vel = forced_vel;
	if (body->is_on_floor()) {
		vel.y = -2.0;
	} else {
		const double g = vel.y >= 0.0 ? GRAVITY : GRAVITY * FALL_GRAVITY_MULT;
		vel.y = MAX(vel.y - g * delta, -TERMINAL_FALL);
	}
	body->set_velocity(vel);
	body->move_and_slide();
}

void PlayerMotor::update_camera(double delta, Node3D *lock_target) {
	if (cam_pivot == nullptr || body == nullptr) {
		return;
	}
	// Occlusion: pull the camera in front of geometry between it and the player.
	if (cam_rig != nullptr) {
		Camera3D *cam = Object::cast_to<Camera3D>(cam_pivot->get_child(0));
		if (cam != nullptr) {
			const Vector3 cam_base_local = Vector3(0, 0.6, 3.6);
			Vector3 desired = cam_base_local;
			const Vector3 origin = cam_rig->get_global_position();
			const Vector3 target_global = origin + cam_pivot->get_global_transform().basis.xform(cam_base_local);
			Ref<PhysicsRayQueryParameters3D> q = PhysicsRayQueryParameters3D::create(origin, target_global);
			q->set_exclude(Array());
			const Dictionary hit = body->get_world_3d()->get_direct_space_state()->intersect_ray(q);
			if (hit.has("position")) {
				const Vector3 hp = hit["position"];
				const double dist = origin.distance_to(hp);
				const double full = origin.distance_to(target_global);
				if (dist < full) {
					desired.z = Math::clamp(cam_base_local.z * (dist / full) * 0.92, 1.2, 3.6);
				}
			}
			// smooth pull-in / release
			const Vector3 cur = cam->get_position();
			cam->set_position(cur.lerp(desired, (float)MIN(1.0, delta * 10.0)));
		}
	}
	if (lock_target != nullptr) {
		Vector3 look = lock_target->get_global_position() - body->get_global_position();
		yaw = Math::atan2(-look.x, -look.z);
	}
	cam_pivot->set_rotation(Vector3((float)pitch, (float)yaw, 0.0));
	if (shake > 0.0) {
		shake = MAX(0.0, shake - delta * 2.0);
		Vector3 jitter(
			avalon_rand_shake() * shake * 0.12,
			avalon_rand_shake() * shake * 0.12,
			0.0);
		cam_pivot->set_position(jitter);
	} else {
		cam_pivot->set_position(Vector3(0, 0, 0));
	}
}

void PlayerMotor::add_shake(double amount) {
	shake = MIN(shake + amount, 1.0);
}

void PlayerMotor::add_camera_delta(double dx, double dy, double sens) {
	yaw -= dx * sens;
	pitch = Math::clamp(pitch - dy * sens, -0.9, 0.9);
}

void PlayerMotor::face_toward(const Vector3 &target_pos) {
	if (model == nullptr || body == nullptr) {
		return;
	}
	Vector3 d = target_pos - body->get_global_position();
	model->set_rotation(Vector3(0, Math::atan2(-d.x, -d.z), 0));
}

void PlayerMotor::face_velocity() {
	if (model == nullptr || body == nullptr) {
		return;
	}
	Vector3 v = body->get_velocity();
	if (Vector2(v.x, v.z).length() > 0.1) {
		model->set_rotation(Vector3(0, Math::atan2(-v.x, -v.z), 0));
	}
}

double PlayerMotor::get_yaw() const {
	return yaw;
}

double PlayerMotor::get_pitch() const {
	return pitch;
}

void PlayerMotor::set_yaw(double p_yaw) {
	yaw = p_yaw;
}

void PlayerMotor::set_speed_scale(double p_scale) {
	speed_scale = CLAMP(p_scale, 0.5, 2.0);
}

double PlayerMotor::get_speed_scale() const {
	return speed_scale;
}

} // namespace avalon
