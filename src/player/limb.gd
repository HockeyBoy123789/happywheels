class_name Limb
extends RigidBody2D
## One breakable ragdoll part. Watches contact impulses and asks the rider to snap joints.

var rider: Node = null
var bone_name := ""
var break_threshold := 8000.0
var lethal_threshold := 1e20
var joints: Array[Joint2D] = []
var broken := false
var is_head := false
var blood_cooldown := 0.0


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	# Full shape CCD on the head (lethal impacts) and the chassis; the other
	# limbs use the much cheaper ray CCD.
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE if is_head else RigidBody2D.CCD_MODE_CAST_RAY
	can_sleep = false
	angular_damp = 0.45
	linear_damp = 0.05


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if broken or rider == null:
		return
	blood_cooldown = maxf(0.0, blood_cooldown - state.step)
	var count := state.get_contact_count()
	for i in count:
		var impulse := state.get_contact_impulse(i).length()
		if impulse < 300.0:
			continue
		var pos := state.get_contact_collider_position(i)
		if is_head and impulse > lethal_threshold:
			broken = true
			rider.call_deferred("die", "head trauma")
			return
		if impulse > break_threshold:
			broken = true
			rider.call_deferred("break_part", self, pos, impulse)
			return
		if impulse > 1800.0 and blood_cooldown <= 0.0:
			blood_cooldown = 0.1
			rider.call_deferred("report_impact", self, pos, impulse)
