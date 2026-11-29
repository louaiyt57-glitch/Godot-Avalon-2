#ifndef AVALON_PLAYER_MOTOR_H
#define AVALON_PLAYER_MOTOR_H

#include <godot_cpp/classes/node.hpp>
#include <godot_cpp/classes/character_body3d.hpp>
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/vector3.hpp>

namespace avalon {

// Native movement + camera controller for the phone build.
// GDScript owns animation/UI; all kinematics, gravity, acceleration and the
// orbit camera run here in C++.
class PlayerMotor : public godot::Node {
	GDCLASS(PlayerMotor, godot::Node)

public:
	static constexpr double WALK_SPEED = 4.4;
	static constexpr double SPRINT_SPEED = 7.4;
	static constexpr double ACCEL_GROUND = 16.0;
	static constexpr double ACCEL_AIR = 4.0;
	static constexpr double GRAVITY = 22.0;
	static constexpr double FALL_GRAVITY_MULT = 1.6;
	static constexpr double TERMINAL_FALL = 45.0;
	static constexpr double ROLL_SPEED = 9.5;

private:
	godot::CharacterBody3D *body = nullptr;
	godot::Node3D *model = nullptr;
	godot::Node3D *cam_pivot = nullptr;
	godot::Node3D *cam_rig = nullptr;

	double yaw = 0.0;
	double pitch = 0.0;
	double shake = 0.0;
	// Agility from the stat sheet: 1.0 is the untrained walk/sprint speed.
	double speed_scale = 1.0;

protected:
	static void _bind_methods();

public:
	void bind_nodes(godot::CharacterBody3D *p_body, godot::Node3D *p_model, godot::Node3D *p_cam_pivot, godot::Node3D *p_cam_rig);

	// Horizontal locomotion + gravity. Returns planar speed after the move.
	double tick(double delta, const godot::Vector2 &input, bool sprinting, godot::Node3D *lock_target);
	// Roll / knockback style forced velocity step (no input acceleration).
	void tick_forced(double delta, const godot::Vector3 &forced_vel);
	// Camera pivot follow + orbit + shake + occlusion pull-in.
	void update_camera(double delta, godot::Node3D *lock_target);
	// Apply a yaw basis rotation to a 2D input vector.
	godot::Vector3 basis_yaw_vector(const godot::Vector2 &input) const;

	void add_shake(double amount);
	void add_camera_delta(double dx, double dy, double sens = 0.006);
	void face_toward(const godot::Vector3 &target_pos);
	void face_velocity();

	double get_yaw() const;
	double get_pitch() const;
	void set_yaw(double p_yaw);
	void set_speed_scale(double p_scale);
	double get_speed_scale() const;
};

} // namespace avalon

#endif
