extends Node
## Stepped ("animating on twos") skeleton playback.
##
## The AnimationPlayer is switched to manual mode and advanced at a fixed,
## lower rate than the screen refreshes, so the character's pose snaps from
## key to key while the camera and the body's motion stay smooth. That is the
## choppy-but-stylised look of Spider-Verse style animation. As a side effect
## the skeleton is evaluated far less often, which saves CPU on a phone.
##
## Usage:  var s := Node.new(); s.set_script(preload("res://scripts/stepped_anim.gd"))
##          add_child(s); s.setup(animation_player, 12.0)

var anim: AnimationPlayer = null
var fps := 12.0
var enabled := true
var _acc := 0.0

func setup(p_anim: AnimationPlayer, p_fps: float = 12.0) -> void:
	anim = p_anim
	fps = maxf(p_fps, 1.0)
	_apply_mode()

func set_fps(p_fps: float) -> void:
	fps = maxf(p_fps, 1.0)

func set_enabled(on: bool) -> void:
	enabled = on
	_apply_mode()

func _apply_mode() -> void:
	if anim == null:
		return
	anim.callback_mode_process = (
		AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if enabled
		else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE)

## Call right after anim.play(): shows the first pose of the new clip at once,
## instead of waiting for the next step (which would add up to 1/fps of input lag).
func kick() -> void:
	if enabled and anim != null:
		anim.advance(0.0)
		_acc = 0.0

func _process(delta: float) -> void:
	if not enabled or anim == null:
		return
	# A parked actor (distance LOD disables its AnimationPlayer) must stay parked.
	if not anim.can_process():
		return
	_acc += delta
	if _acc >= 1.0 / fps:
		anim.advance(_acc)
		_acc = 0.0
