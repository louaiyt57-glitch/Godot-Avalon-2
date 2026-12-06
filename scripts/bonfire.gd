extends Node3D
## Bonfire: restores HP, stamina, mana and estus when the player approaches.

var restocked := false
## Kindle: a short, hot flare when souls are burned at the fire.
var flames: CPUParticles3D
var light: OmniLight3D
var base_amount := 26
var flare_t := 0.0

func _ready() -> void:
	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 2.2, 0.12)
	blade.mesh = bm
	blade.position.y = 1.1
	blade.rotation_degrees = Vector3(0.3, 0, 0.25)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.24, 0.22)
	m.metallic = 0.8
	m.roughness = 0.4
	blade.material_override = m
	add_child(blade)

	flames = CPUParticles3D.new()
	flames.position.y = 0.3
	flames.amount = 26
	Quality.cap_particles(flames, 26, true)
	flames.lifetime = 0.9
	flames.emitting = true
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.initial_velocity_min = 1.2
	flames.initial_velocity_max = 2.4
	flames.gravity = Vector3(0, 1.4, 0)
	flames.scale_amount_min = 0.15
	flames.scale_amount_max = 0.4
	var col := Gradient.new()
	col.set_color(0, Color(1.0, 0.75, 0.25))
	col.set_color(1, Color(0.9, 0.25, 0.02))
	flames.color_ramp = col
	add_child(flames)

	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.omni_range = 9.0
	light.light_energy = 1.6
	light.position.y = 1.0
	add_child(light)

## White-hot for a second after souls are burned: more flames, more light,
## then everything settles back to the resting fire.
func flare() -> void:
	flare_t = 1.4
	if flames != null:
		flames.amount = base_amount * 3
		flames.initial_velocity_max = 3.6
	if light != null:
		light.light_energy = 4.2

func _process(_delta: float) -> void:
	if flare_t > 0.0:
		flare_t -= _delta
		if flare_t <= 0.0:
			if flames != null:
				flames.amount = base_amount
				flames.initial_velocity_max = 2.4
			if light != null:
				light.light_energy = 1.6
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p: Node3D = players[0]
	if global_position.distance_to(p.global_position) < 4.0 and not restocked:
		restocked = true
		p.hp = p.max_hp
		p.stamina = p.max_stamina
		p.mana = p.max_mana
		p.estus = int(p.get("estus_max"))
		# resting also calls the knights back to their posts (not the boss)
		var game := get_parent()
		if game != null and game.has_method("_respawn_enemies"):
			game._respawn_enemies()
		if game != null and game.quests != null:
			game.quests.on_bonfire()
		# resting is the checkpoint: write the run to disk right here
		if game != null and game.has_method("save_run"):
			game.save_run()
	elif global_position.distance_to(p.global_position) > 8.0:
		restocked = false
