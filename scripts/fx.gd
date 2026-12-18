class_name Fx
extends RefCounted
## "Juice"-effekter som delas av huvudscenen och minispelen.
## Varje effekt sparar sin tween i metadata och dödar den gamla, så snabba dubbeltryck aldrig krockar.


static func _restart(ctrl: Object, key: String) -> Tween:
	if ctrl.has_meta(key):
		var old: Variant = ctrl.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tw: Tween = (ctrl as Node).create_tween()
	ctrl.set_meta(key, tw)
	return tw


static func kill(ctrl: Object, key: String) -> void:
	if ctrl != null and ctrl.has_meta(key):
		var old: Variant = ctrl.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
		ctrl.remove_meta(key)


static func bounce(ctrl: Control, amount: float = 1.2) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw: Tween = _restart(ctrl, "fx_bounce")
	ctrl.scale = Vector2.ONE
	tw.tween_property(ctrl, "scale", Vector2(amount, amount), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


static func wiggle(ctrl: Control) -> void:
	if not is_instance_valid(ctrl):
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	var tw: Tween = _restart(ctrl, "fx_wiggle")
	tw.tween_property(ctrl, "rotation_degrees", -7.0, 0.07)
	tw.tween_property(ctrl, "rotation_degrees", 7.0, 0.1)
	tw.tween_property(ctrl, "rotation_degrees", -4.0, 0.08)
	tw.tween_property(ctrl, "rotation_degrees", 0.0, 0.08)


## Skakar i sidled runt ursprungsläget (som sparas tills skakningen är klar).
static func shake(ctrl: Control, distance: float = 20.0) -> void:
	if not is_instance_valid(ctrl):
		return
	if not ctrl.has_meta("fx_shake_x"):
		ctrl.set_meta("fx_shake_x", ctrl.position.x)
	var origin_x: float = float(ctrl.get_meta("fx_shake_x"))
	var tw: Tween = _restart(ctrl, "fx_shake")
	for i in 5:
		var offset: float = distance if i % 2 == 0 else -distance
		tw.tween_property(ctrl, "position:x", origin_x + offset * (1.0 - i * 0.15), 0.045)
	tw.tween_property(ctrl, "position:x", origin_x, 0.05)
	tw.tween_callback(ctrl.remove_meta.bind("fx_shake_x"))


## Färgblink via self_modulate – rör aldrig modulate.a, så en tonad/inaktiverad knapp förblir tonad.
static func flash(ctrl: CanvasItem, color: Color) -> void:
	if not is_instance_valid(ctrl):
		return
	var tw: Tween = _restart(ctrl, "fx_flash")
	tw.tween_property(ctrl, "self_modulate", Color(color.r, color.g, color.b, 1.0), 0.08)
	tw.tween_property(ctrl, "self_modulate", Color.WHITE, 0.35)


static func confetti(parent: Node, at: Vector2, amount: int = 46, rain: bool = false, width: float = 1080.0) -> void:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.position = at
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95 if not rain else 0.2
	p.lifetime = 1.6 if not rain else 3.0
	p.direction = Vector2(0, -1) if not rain else Vector2(0, 1)
	p.spread = 70.0 if not rain else 25.0
	p.initial_velocity_min = 520.0 if not rain else 120.0
	p.initial_velocity_max = 980.0 if not rain else 320.0
	p.gravity = Vector2(0, 1500) if not rain else Vector2(0, 260)
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.scale_amount_min = 9.0
	p.scale_amount_max = 18.0
	if rain:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(width * 0.5, 10)
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color("e63946"), Color("ffbe0b"), Color("3a86ff"), Color("2bb673"), Color("ff70a6"), Color("9d4edd")])
	p.color_initial_ramp = ramp
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.z_index = 50
	parent.add_child(p)
	p.emitting = true
	p.get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)
