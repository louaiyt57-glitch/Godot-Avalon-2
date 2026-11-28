extends Node3D
## Shared enemy/boss visual: Quaternius CC0 knight with its own AnimationPlayer.

const MODEL := preload("res://assets/enemies/knight.glb")

const STEP_FPS := 15.0  # enemies/boss use the same "on twos" look as the player

var ap: AnimationPlayer = null
var stepper: Node = null

func build(tint: Color, size: float) -> void:
	var inst: Node3D = MODEL.instantiate()
	inst.scale = Vector3.ONE * size
	add_child(inst)
	ap = inst.find_child("AnimationPlayer", true, false)
	if ap != null:
		stepper = Node.new()
		stepper.set_script(preload("res://scripts/stepped_anim.gd"))
		add_child(stepper)
		stepper.setup(ap, STEP_FPS)
	if tint != Color.WHITE:
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			var src: Material = (m as MeshInstance3D).get_active_material(0)
			var mat: StandardMaterial3D
			if src is StandardMaterial3D:
				mat = (src as StandardMaterial3D).duplicate()
			else:
				mat = StandardMaterial3D.new()
			mat.albedo_color = tint
			(m as MeshInstance3D).material_override = mat
	play("HumanArmature|Idle")

func play(clip: String, blend := 0.2, speed := 1.0) -> void:
	if ap != null and ap.has_animation(clip) and ap.current_animation != clip:
		ap.play(clip, blend, speed)
		if stepper != null:
			stepper.kick()
