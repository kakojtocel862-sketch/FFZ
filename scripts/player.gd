extends CharacterBody3D
class_name FpsPlayer

const WeaponDefs = preload("res://scripts/weapons.gd")
const Sfx = preload("res://scripts/sfx.gd")
const GrenadeScript = preload("res://scripts/grenade.gd")

signal died

const HIP_POS := Vector3(0.3, -0.26, -0.5)
const ADS_POS := Vector3(0.0, -0.14, -0.34)
const GRAVITY := 26.0

var game: Node = null
var hud: Node = null
var active := false

var yaw := 0.0
var pitch := 0.0
var recoil_pitch := 0.0
var recoil_yaw := 0.0
var shake := 0.0
var view_kick := 0.0

var head: Node3D
var camera: Camera3D
var viewmodel: Node3D
var gun_root: Node3D
var muzzle_light: OmniLight3D
var muzzle_mesh: MeshInstance3D
var flash_t := 0.0
var flashlight: SpotLight3D
var flashlight_on := false

var max_health := 100.0
var health := 100.0
var max_armor := 100.0
var armor := 0.0
var stamina := 100.0
var grenades := 3
var damage_mult := 1.0
var sensitivity := 0.0024
var base_fov := 84.0

var weapons: Array = []
var owned: Dictionary = {}
var current := 0
var reloading := false
var reload_t := 0.0
var reload_dur := 0.0
var fire_cd := 0.0
var melee_cd := 0.0
var ads := false
var ads_amount := 0.0
var crouching := false
var crouch_amount := 0.0
var sprinting := false
var bob_t := 0.0
var alive := true

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(50.0)
	add_to_group("player")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	head = Node3D.new()
	head.position.y = 1.6
	add_child(head)
	camera = Camera3D.new()
	camera.fov = base_fov
	camera.near = 0.02
	head.add_child(camera)
	var fill := OmniLight3D.new()
	fill.light_energy = 0.7
	fill.omni_range = 3.0
	fill.position = Vector3(0.2, 0.3, 0.2)
	camera.add_child(fill)
	flashlight = SpotLight3D.new()
	flashlight.light_energy = 4.0
	flashlight.spot_range = 26.0
	flashlight.spot_angle = 30.0
	flashlight.rotation_degrees = Vector3(-90, 0, 0)
	flashlight.position = Vector3(0.1, -0.05, 0.0)
	flashlight.visible = false
	camera.add_child(flashlight)
	viewmodel = Node3D.new()
	viewmodel.position = HIP_POS
	camera.add_child(viewmodel)
	gun_root = Node3D.new()
	viewmodel.add_child(gun_root)
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 6.0
	muzzle_light.light_color = Color(1.0, 0.75, 0.35)
	viewmodel.add_child(muzzle_light)
	muzzle_mesh = MeshInstance3D.new()
	var mz := SphereMesh.new()
	mz.radius = 0.06
	mz.height = 0.12
	muzzle_mesh.mesh = mz
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.8, 0.4)
	mmat.emission_enabled = true
	mmat.emission = Color(1.0, 0.7, 0.25)
	mmat.emission_energy_multiplier = 4.0
	muzzle_mesh.material_override = mmat
	muzzle_mesh.visible = false
	viewmodel.add_child(muzzle_mesh)
	_build_weapons()
	_setup_actions()
	equip_index(0, true)
	_update_hud()

func _setup_actions() -> void:
	var keys := {
		"move_forward": KEY_W, "move_back": KEY_S,
		"move_left": KEY_A, "move_right": KEY_D,
		"jump": KEY_SPACE, "sprint": KEY_SHIFT, "crouch": KEY_CTRL,
		"reload": KEY_R, "melee": KEY_F, "grenade": KEY_G,
		"flashlight": KEY_L, "pause": KEY_ESCAPE,
		"weapon_1": KEY_1, "weapon_2": KEY_2, "weapon_3": KEY_3,
		"weapon_4": KEY_4, "weapon_5": KEY_5,
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = keys[action]
		InputMap.action_add_event(action, ev)
	var mouses := {
		"shoot": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT,
		"next_weapon": MOUSE_BUTTON_WHEEL_DOWN, "prev_weapon": MOUSE_BUTTON_WHEEL_UP,
	}
	for action in mouses:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var ev := InputEventMouseButton.new()
		ev.button_index = mouses[action]
		InputMap.action_add_event(action, ev)

func _build_weapons() -> void:
	weapons.clear()
	owned.clear()
	for d in WeaponDefs.LIST:
		weapons.append({"def": d, "mag": int(d.mag), "reserve": int(d.reserve)})
		if bool(d.start_owned):
			owned[d.id] = true

func current_def() -> Dictionary:
	return weapons[current]["def"]

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * sensitivity
		pitch = clampf(pitch - event.relative.y * sensitivity, -1.45, 1.45)

func _physics_process(delta: float) -> void:
	fire_cd = maxf(0.0, fire_cd - delta)
	melee_cd = maxf(0.0, melee_cd - delta)
	recoil_pitch = lerpf(recoil_pitch, 0.0, minf(1.0, delta * 9.0))
	recoil_yaw = lerpf(recoil_yaw, 0.0, minf(1.0, delta * 9.0))
	shake = move_toward(shake, 0.0, delta * 2.5)
	view_kick = lerpf(view_kick, 0.0, minf(1.0, delta * 12.0))
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0:
			muzzle_light.light_energy = 0.0
			muzzle_mesh.visible = false
	if not active or not alive:
		velocity = Vector3.ZERO
		return
	_handle_move(delta)
	_handle_actions(delta)
	_update_camera(delta)
	_update_viewmodel(delta)

func _handle_move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := global_transform.basis * Vector3(input.x, 0.0, input.y)
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	crouching = Input.is_action_pressed("crouch")
	ads = Input.is_action_pressed("aim") and not reloading
	var want_sprint := Input.is_action_pressed("sprint") and not crouching and not ads and input.length() > 0.1
	if want_sprint and stamina > 1.0:
		sprinting = true
		stamina = maxf(0.0, stamina - 24.0 * delta)
	else:
		sprinting = false
		stamina = minf(100.0, stamina + 15.0 * delta)
	crouch_amount = move_toward(crouch_amount, 1.0 if crouching else 0.0, delta * 6.0)
	var speed := 6.2
	if crouching:
		speed = 3.2
	elif ads:
		speed = 3.9
	elif sprinting:
		speed = 9.4
	velocity.x = move_toward(velocity.x, dir.x * speed, delta * 55.0)
	velocity.z = move_toward(velocity.z, dir.z * speed, delta * 55.0)
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = 7.2
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	if global_position.y < -25.0:
		global_position = Vector3(0.0, 1.2, 0.0)
		velocity = Vector3.ZERO
	_update_hud_meters()

func _handle_actions(delta: float) -> void:
	for i in 5:
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			equip_index(i)
	if Input.is_action_just_pressed("next_weapon"):
		_cycle_weapon(1)
	if Input.is_action_just_pressed("prev_weapon"):
		_cycle_weapon(-1)
	if Input.is_action_just_pressed("reload"):
		start_reload()
	if Input.is_action_just_pressed("melee"):
		melee_attack()
	if Input.is_action_just_pressed("grenade"):
		throw_grenade()
	if Input.is_action_just_pressed("flashlight"):
		flashlight_on = not flashlight_on
		flashlight.visible = flashlight_on
		Sfx.play(self, "empty", -10.0)
	if reloading:
		reload_t += delta
		if reload_t >= reload_dur:
			_finish_reload()
		return
	var def := current_def()
	if bool(def.auto):
		if Input.is_action_pressed("shoot"):
			try_fire()
	else:
		if Input.is_action_just_pressed("shoot"):
			try_fire()

func try_fire() -> void:
	if not active or not alive or reloading or fire_cd > 0.0:
		return
	var def := current_def()
	var st: Dictionary = weapons[current]
	if int(st.mag) <= 0:
		Sfx.play(self, "empty", -8.0)
		start_reload()
		return
	st.mag = int(st.mag) - 1
	fire_cd = 60.0 / maxf(1.0, float(def.rpm))
	var spread := float(def.ads_spread) if ads else float(def.spread)
	if not ads:
		var spd := Vector2(velocity.x, velocity.z).length()
		spread += clampf(spd / 9.0, 0.0, 1.0) * float(def.spread) * 0.8
	for i in int(def.pellets):
		_shoot_ray(def, spread)
	recoil_pitch += deg_to_rad(float(def.recoil))
	recoil_yaw += deg_to_rad(randf_range(-float(def.recoil), float(def.recoil)) * 0.5)
	view_kick = 0.08
	shake = maxf(shake, float(def.recoil) * 0.02)
	flash_t = 0.05
	muzzle_light.light_energy = 6.0
	muzzle_mesh.visible = true
	muzzle_mesh.position = Vector3(0.0, 0.05, -float(def.len) * 1.2)
	Sfx.play(self, String(def.id), -4.0)
	_update_hud()

func _shoot_ray(def: Dictionary, spread: float) -> void:
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var basis := camera.global_transform.basis
	var dir := -basis.z
	var a := deg_to_rad(spread)
	dir = dir.rotated(basis.x, randf_range(-a, a)).rotated(basis.y, randf_range(-a, a)).normalized()
	var to := from + dir * float(def.range)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1 | 4
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var col = hit.collider
	if col != null and col.has_method("take_damage"):
		var is_head := false
		if col.has_method("is_headshot"):
			is_head = bool(col.is_headshot(hit.position))
		col.take_damage(float(def.damage) * damage_mult, hit.position, is_head, dir)
		if hud != null:
			hud.show_hit(is_head)
		Sfx.play(self, "headshot" if is_head else "hit", -6.0)
		if game != null:
			game.spawn_blood(hit.position, dir)
	else:
		if game != null:
			game.spawn_spark(hit.position, hit.normal)

func start_reload() -> void:
	if reloading or not alive:
		return
	var def := current_def()
	var st: Dictionary = weapons[current]
	if int(st.mag) >= int(def.mag) or int(st.reserve) <= 0:
		return
	reloading = true
	reload_t = 0.0
	reload_dur = float(def.reload)
	Sfx.play(self, "reload", -4.0)
	_update_hud()

func _finish_reload() -> void:
	reloading = false
	var def := current_def()
	var st: Dictionary = weapons[current]
	var need := int(def.mag) - int(st.mag)
	var take := mini(need, int(st.reserve))
	st.mag = int(st.mag) + take
	st.reserve = int(st.reserve) - take
	_update_hud()

func equip_index(i: int, silent: bool = false) -> void:
	if i < 0 or i >= weapons.size():
		return
	var def: Dictionary = weapons[i]["def"]
	if not owned.has(def.id):
		return
	if i == current and not silent:
		return
	current = i
	reloading = false
	_build_viewmodel(def)
	if not silent:
		Sfx.play(self, "reload", -8.0)
	_update_hud()

func _cycle_weapon(step: int) -> void:
	var order: Array[int] = []
	for i in weapons.size():
		if owned.has(weapons[i]["def"].id):
			order.append(i)
	if order.is_empty():
		return
	var at := order.find(current)
	if at < 0:
		at = 0
	at = (at + step + order.size()) % order.size()
	equip_index(order[at])

func _build_viewmodel(def: Dictionary) -> void:
	for c in gun_root.get_children():
		c.queue_free()
	var thick := float(def.thick)
	var length := float(def.len)
	var col: Color = def.color
	var root := Node3D.new()
	gun_root.add_child(root)
	_box(root, Vector3(thick * 1.3, thick * 1.2, length * 0.7), col, Vector3(0, 0, -length * 0.35))
	_box(root, Vector3(thick * 0.55, thick * 0.55, length * 0.8), col.darkened(0.25), Vector3(0, 0.01, -length * 0.95))
	_box(root, Vector3(thick * 0.9, thick * 1.5, thick * 0.9), col.darkened(0.1), Vector3(0, -thick * 1.1, -length * 0.1), Vector3(-0.25, 0, 0))
	_box(root, Vector3(thick * 0.8, thick * 1.1, thick * 0.7), col.darkened(0.2), Vector3(0, -thick * 0.9, -length * 0.35))
	_box(root, Vector3(thick * 0.35, thick * 0.35, thick * 0.6), Color(0.05, 0.05, 0.05), Vector3(0, thick * 0.8, -length * 0.35))
	muzzle_light.position = Vector3(0, 0.02, -length * 1.25)
	muzzle_mesh.position = muzzle_light.position

func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.5
	mat.roughness = 0.45
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func melee_attack() -> void:
	if melee_cd > 0.0:
		return
	melee_cd = 0.5
	Sfx.play(self, "swing", -6.0)
	shake = maxf(shake, 0.03)
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var dir := -camera.global_transform.basis.z
	var to := from + dir * 2.8
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 4
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var col = hit.collider
	if col != null and col.has_method("take_damage"):
		col.take_damage(65.0 * damage_mult, hit.position, false, dir)
		if hud != null:
			hud.show_hit(false)
		if game != null:
			game.spawn_blood(hit.position, dir)

func throw_grenade() -> void:
	if grenades <= 0:
		return
	grenades -= 1
	var g = GrenadeScript.new()
	g.game = game
	get_parent().add_child(g)
	g.global_position = camera.global_position + (-camera.global_transform.basis.z) * 0.6
	g.linear_velocity = -camera.global_transform.basis.z * 19.0 + Vector3.UP * 4.5
	g.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	Sfx.play(self, "swing", -4.0)
	_update_hud()

func _update_camera(delta: float) -> void:
	ads_amount = move_toward(ads_amount, 1.0 if ads else 0.0, delta * 8.0)
	camera.fov = lerpf(base_fov, float(current_def().zoom), ads_amount)
	var target_head_y := lerpf(1.6, 1.0, crouch_amount)
	head.position.y = lerpf(head.position.y, target_head_y, minf(1.0, delta * 10.0))
	head.position.x = lerpf(head.position.x, randf_range(-shake, shake) * 0.05, minf(1.0, delta * 20.0))
	head.position.z = lerpf(head.position.z, randf_range(-shake, shake) * 0.05, minf(1.0, delta * 20.0))
	rotation.y = yaw
	head.rotation.x = clampf(pitch + recoil_pitch + randf_range(-shake, shake), -1.5, 1.5)
	head.rotation.y = recoil_yaw
	head.rotation.z = randf_range(-shake, shake) * 0.4
	var spread_px := 7.0 + float(current_def().spread) * 3.0 + Vector2(velocity.x, velocity.z).length() * 0.8
	if hud != null:
		hud.set_crosshair(spread_px * (1.0 - ads_amount * 0.7), ads_amount > 0.5)

func _update_viewmodel(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and spd > 0.5:
		bob_t += delta * (9.0 if sprinting else 6.5)
	var bob := Vector3(sin(bob_t) * 0.012, absf(cos(bob_t)) * 0.01, 0.0) * (1.0 - ads_amount * 0.85)
	var target := HIP_POS.lerp(ADS_POS, ads_amount) + bob
	target.z += view_kick
	viewmodel.position = viewmodel.position.lerp(target, minf(1.0, delta * 14.0))
	viewmodel.rotation.z = lerpf(viewmodel.rotation.z, sin(bob_t) * 0.02 * (1.0 - ads_amount), minf(1.0, delta * 10.0))

func _update_hud() -> void:
	if hud == null:
		return
	var st: Dictionary = weapons[current]
	hud.set_health(health, max_health, armor)
	hud.set_stamina(stamina)
	hud.set_weapon(String(current_def().name), int(st.mag), int(st.reserve), grenades)
	if reloading:
		hud.set_reloading(true)

func _update_hud_meters() -> void:
	if hud == null:
		return
	hud.set_health(health, max_health, armor)
	hud.set_stamina(stamina)

func take_damage(amount: float) -> void:
	if not alive:
		return
	var left := amount
	if armor > 0.0:
		var absorbed := minf(armor, left * 0.6)
		armor -= absorbed
		left -= absorbed
	health = maxf(0.0, health - left)
	shake = maxf(shake, 0.16)
	Sfx.play(self, "hurt", -5.0)
	if hud != null:
		hud.damage_flash()
		_update_hud()
	if health <= 0.0:
		die()

func die() -> void:
	if not alive:
		return
	alive = false
	active = false
	ads = false
	Sfx.play(self, "zdie", -2.0)
	died.emit()

func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	_update_hud()

func add_armor(amount: float) -> void:
	armor = minf(max_armor, armor + amount)
	_update_hud()

func add_ammo(amount: int) -> void:
	var st: Dictionary = weapons[current]
	st.reserve = int(st.reserve) + amount
	_update_hud()

func refill_all_ammo() -> void:
	for i in weapons.size():
		var st: Dictionary = weapons[i]
		if owned.has(st.def.id):
			st.mag = int(st.def.mag)
			st.reserve = int(st.def.reserve)
	_update_hud()

func add_grenades(n: int) -> void:
	grenades += n
	_update_hud()

func unlock_weapon(id: String) -> void:
	owned[id] = true
	for i in weapons.size():
		if String(weapons[i].def.id) == id:
			weapons[i].mag = int(weapons[i].def.mag)
			weapons[i].reserve = int(weapons[i].def.reserve)
			equip_index(i, true)
			break

func pickup(kind: String, amount: int) -> bool:
	match kind:
		"health":
			if health >= max_health:
				return false
			heal(float(amount))
		"armor":
			if armor >= max_armor:
				return false
			add_armor(float(amount))
		"ammo":
			add_ammo(amount)
		"grenade":
			add_grenades(amount)
		_:
			return false
	if hud != null:
		hud.toast(kind.to_upper() + " +" + str(amount))
	return true

func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)

func set_active(v: bool) -> void:
	active = v
	if not v:
		velocity = Vector3.ZERO
		ads = false
		sprinting = false
	if v and hud != null:
		_update_hud()

func reset_at(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	yaw = 0.0
	pitch = 0.0
	recoil_pitch = 0.0
	recoil_yaw = 0.0
	shake = 0.0
	max_health = 100.0
	health = 100.0
	armor = 0.0
	stamina = 100.0
	grenades = 3
	damage_mult = 1.0
	alive = true
	reloading = false
	flashlight_on = false
	if flashlight != null:
		flashlight.visible = false
	_build_weapons()
	equip_index(0, true)
	_update_hud()
	set_active(false)

func debug_fire() -> void:
	try_fire()
