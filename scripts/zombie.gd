extends CharacterBody3D
class_name Zombie

const Sfx = preload("res://scripts/sfx.gd")

var game: Node = null
var target: Node3D = null
var kind := "walker"
var max_health := 100.0
var health := 100.0
var speed := 2.7
var damage := 12.0
var attack_range := 2.4
var attack_cd := 1.1
var attack_t := 0.0
var reward := 8
var body_scale := 1.0
var head_y := 1.35
var is_dead := false
var mat: StandardMaterial3D
var base_color := Color(0.45, 0.52, 0.36)
var flash_t := 0.0
var growl_t := 3.0
var avoid_side := 1.0
var ranged := false
var is_boss := false

func configure(p_kind: String, p_game: Node, p_target: Node3D, wave: int) -> void:
	kind = p_kind
	game = p_game
	target = p_target
	var scale_hp := 1.0 + float(maxi(0, wave - 1)) * 0.07
	match kind:
		"walker":
			max_health = 100.0
			speed = 2.7
			damage = 12.0
			attack_range = 2.4
			attack_cd = 1.1
			reward = 8
			base_color = Color(0.42, 0.5, 0.34)
		"runner":
			max_health = 60.0
			speed = 6.4
			damage = 9.0
			attack_range = 2.2
			attack_cd = 0.8
			reward = 11
			body_scale = 0.92
			base_color = Color(0.55, 0.4, 0.36)
		"brute":
			max_health = 420.0
			speed = 2.3
			damage = 30.0
			attack_range = 2.8
			attack_cd = 1.4
			reward = 35
			body_scale = 1.5
			base_color = Color(0.3, 0.34, 0.26)
		"spitter":
			max_health = 120.0
			speed = 2.1
			damage = 9.0
			attack_range = 26.0
			attack_cd = 2.4
			reward = 20
			ranged = true
			base_color = Color(0.4, 0.55, 0.25)
		"boss":
			max_health = 3000.0
			speed = 2.7
			damage = 45.0
			attack_range = 3.6
			attack_cd = 1.2
			reward = 300
			body_scale = 2.6
			is_boss = true
			base_color = Color(0.42, 0.24, 0.22)
	max_health *= scale_hp
	health = max_health
	damage *= 1.0 + float(maxi(0, wave - 1)) * 0.03
	head_y = 1.34 * body_scale
	avoid_side = 1.0 if randf() > 0.5 else -1.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	add_to_group("zombies")
	var s := body_scale
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34 * s
	cap.height = 1.8 * s
	col.shape = cap
	col.position.y = 0.9 * s
	add_child(col)
	mat = StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.roughness = 0.95
	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.34 * s
	bm.height = 1.8 * s
	body.mesh = bm
	body.position.y = 0.9 * s
	body.material_override = mat
	add_child(body)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.23 * s
	hm.height = 0.46 * s
	head.mesh = hm
	head.position = Vector3(0, 1.72 * s, -0.02 * s)
	head.material_override = mat
	add_child(head)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1, 0.15, 0.1)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1, 0.1, 0.05)
	eye_mat.emission_energy_multiplier = 3.0
	for sx in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.035 * s
		em.height = 0.07 * s
		eye.mesh = em
		eye.position = Vector3(sx * 0.08 * s, 1.75 * s, -0.19 * s)
		eye.material_override = eye_mat
		add_child(eye)
	for sx in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.13 * s, 0.62 * s, 0.13 * s)
		arm.mesh = am
		arm.position = Vector3(sx * 0.4 * s, 1.15 * s, -0.12 * s)
		arm.rotation = Vector3(deg_to_rad(-35), 0, deg_to_rad(sx * 8))
		arm.material_override = mat
		add_child(arm)

func _physics_process(delta: float) -> void:
	if is_dead or target == null:
		return
	attack_t = maxf(0.0, attack_t - delta)
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0 and mat != null:
			mat.albedo_color = base_color
	growl_t -= delta
	if growl_t <= 0.0:
		growl_t = randf_range(3.0, 7.0)
		Sfx.play_at(self, "growl", -16.0)
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.001 else Vector3.ZERO
	dir = _avoid(dir)
	dir = (dir + _separation() * 1.1).normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	move_and_slide()
	if dir.length() > 0.01:
		var ty := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, ty, minf(1.0, delta * 7.0))
	if attack_t <= 0.0:
		if ranged:
			if dist > 5.0 and dist < attack_range:
				_try_spit(dist)
			elif dist < 2.6:
				_attack()
		elif dist < attack_range:
			_attack()

func _avoid(dir: Vector3) -> Vector3:
	if dir.length() < 0.01:
		return dir
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * (0.9 * body_scale)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 2.4)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		return dir.rotated(Vector3.UP, deg_to_rad(52.0) * avoid_side)
	return dir

func _separation() -> Vector3:
	var push := Vector3.ZERO
	for other in get_tree().get_nodes_in_group("zombies"):
		if other == self:
			continue
		var d: Vector3 = global_position - other.global_position
		d.y = 0.0
		var l := d.length()
		if l > 0.01 and l < 1.3:
			push += d / l * (1.3 - l)
	return push

func _attack() -> void:
	attack_t = attack_cd
	if is_boss:
		if target != null and target.has_method("add_shake"):
			target.add_shake(0.5)
		if game != null:
			game.boss_slam(global_position)
		Sfx.play_at(self, "explosion", -6.0)
		target.take_damage(damage)
		return
	Sfx.play_at(self, "growl", -8.0)
	target.take_damage(damage)

func _try_spit(dist: float) -> void:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * (1.6 * body_scale)
	var to := target.global_position + Vector3.UP * 1.2
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and hit.position.distance_to(from) < dist:
		return
	attack_t = attack_cd
	Sfx.play_at(self, "growl", -6.0)
	if game != null:
		game.spawn_acid(to)
	var timer := get_tree().create_timer(0.4)
	timer.timeout.connect(func():
		if is_instance_valid(target) and target.has_method("take_damage"):
			target.take_damage(damage))

func is_headshot(pos: Vector3) -> bool:
	return pos.y > global_position.y + head_y

func take_damage(amount: float, pos: Vector3, headshot: bool, _dir: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	var mult := 2.0 if headshot else 1.0
	health -= amount * mult
	flash_t = 0.08
	if mat != null:
		mat.albedo_color = Color(1.0, 0.25, 0.2)
	if game != null:
		game.spawn_blood(pos, (pos - global_position).normalized())
	if health <= 0.0:
		_die()

func _die() -> void:
	if is_dead:
		return
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	Sfx.play_at(self, "zdie", -4.0)
	if game != null:
		game.on_zombie_killed(self)
		if randf() < 0.18:
			game.spawn_pickup(global_position + Vector3.UP * 0.7, "ammo")
		elif randf() < 0.1:
			game.spawn_pickup(global_position + Vector3.UP * 0.7, "health")
		elif randf() < 0.05:
			game.spawn_pickup(global_position + Vector3.UP * 0.7, "grenade")
	var fall_rot := Vector3(rotation.x, rotation.y, rotation.z + deg_to_rad(85.0))
	var tw := create_tween()
	tw.tween_property(self, "rotation", fall_rot, 0.45)
	tw.parallel().tween_property(self, "position:y", position.y - 0.25, 0.45)
	tw.tween_interval(1.0)
	tw.tween_property(self, "scale", Vector3(0.02, 0.02, 0.02), 0.5)
	tw.tween_callback(queue_free)
