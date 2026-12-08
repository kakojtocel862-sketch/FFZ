extends Node3D
class_name Game

const PlayerScript = preload("res://scripts/player.gd")
const ZombieScript = preload("res://scripts/zombie.gd")
const HudScript = preload("res://scripts/hud.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const Sfx = preload("res://scripts/sfx.gd")

enum State { MENU, PLAYING, SHOP, PAUSED, GAME_OVER }

const SHOP_ITEMS := [
	{ "id": "medkit", "label": "MEDKIT +60 HP", "cost": 50 },
	{ "id": "armor", "label": "KEVLAR +50 ARMOR", "cost": 60 },
	{ "id": "ammo", "label": "AMMO CRATE", "cost": 70 },
	{ "id": "nades", "label": "GRENADES +2", "cost": 60 },
	{ "id": "shotgun", "label": "SHOTGUN", "cost": 150 },
	{ "id": "rifle", "label": "ASSAULT RIFLE", "cost": 220 },
	{ "id": "sniper", "label": "SNIPER", "cost": 320 },
	{ "id": "damage", "label": "DAMAGE +12%", "cost": 200 },
	{ "id": "maxhp", "label": "MAX HP +25", "cost": 180 },
]

var state: int = State.MENU
var prev_state: int = State.PLAYING
var player = null
var hud = null
var zombies: Array = []
var spawn_points: Array[Vector3] = []
var spawn_pos := Vector3(0, 0.5, 8)
var wave := 0
var kills := 0
var score := 0
var cash := 0
var to_spawn := 0
var spawned := 0
var alive_count := 0
var spawn_timer := 0.0
var queue: Array = []
var boss_ref = null

func _ready() -> void:
	randomize()
	_build_world()
	hud = HudScript.new()
	add_child(hud)
	hud.start_pressed.connect(start_game)
	hud.resume_pressed.connect(_resume)
	hud.restart_pressed.connect(restart)
	hud.menu_pressed.connect(main_menu)
	hud.quit_pressed.connect(func(): get_tree().quit())
	hud.next_wave_pressed.connect(next_wave)
	hud.shop_buy.connect(buy)
	player = PlayerScript.new()
	player.game = self
	player.hud = hud
	add_child(player)
	player.died.connect(_on_player_died)
	player.reset_at(spawn_pos)
	hud.sens_slider.value_changed.connect(func(v): player.sensitivity = v * 0.0012)
	hud.fov_slider.value_changed.connect(func(v): player.base_fov = v)
	hud.vol_slider.value_changed.connect(func(v): AudioServer.set_bus_volume_db(0, linear_to_db(clampf(v / 100.0, 0.001, 1.0))))
	hud.show_main_menu()
	_release_mouse()
	state = State.MENU
	if "--autotest" in OS.get_cmdline_user_args():
		call_deferred("_autotest")

func _build_world() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.12, 0.15, 0.24)
	sm.sky_horizon_color = Color(0.62, 0.35, 0.22)
	sm.ground_horizon_color = Color(0.35, 0.24, 0.2)
	sm.ground_bottom_color = Color(0.08, 0.07, 0.08)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.36, 0.36)
	env.fog_density = 0.011
	env.glow_enabled = true
	env.glow_intensity = 0.55
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)
	_static_box(Vector3(0, -1, 0), Vector3(180, 2, 180), Color(0.11, 0.11, 0.12))
	_static_box(Vector3(0, 6, -86), Vector3(176, 12, 4), Color(0.17, 0.17, 0.18))
	_static_box(Vector3(0, 6, 86), Vector3(176, 12, 4), Color(0.17, 0.17, 0.18))
	_static_box(Vector3(-86, 6, 0), Vector3(4, 12, 176), Color(0.17, 0.17, 0.18))
	_static_box(Vector3(86, 6, 0), Vector3(4, 12, 176), Color(0.17, 0.17, 0.18))
	for i in 8:
		var a := TAU * float(i) / 8.0
		spawn_points.append(Vector3(sin(a) * 44.0, 0.4, cos(a) * 44.0))
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		var h := 12.0 + float((i * 7) % 9) * 2.2
		var shade := 0.14 + float(i % 3) * 0.03
		_static_box(Vector3(sin(a) * 62.0, h * 0.5, cos(a) * 62.0), Vector3(14, h, 14), Color(shade, shade, shade + 0.02))
		for j in 2:
			_static_box(Vector3(sin(a) * 62.0 + randf_range(-3, 3), h + 1.0 + j, cos(a) * 62.0 + randf_range(-3, 3)), Vector3(3, 2, 3), Color(0.22, 0.18, 0.14))
	for i in 10:
		var a := TAU * float(i) / 10.0 + 0.3
		var d := 16.0 + float(i % 4) * 5.0
		_static_box(Vector3(sin(a) * d, 1.0, cos(a) * d), Vector3(2.4, 2.0, 2.4), Color(0.24, 0.19, 0.13))
	for i in 14:
		var a := TAU * float(i) / 14.0 + 0.15
		var r2 := 105.0 + float(i % 5) * 8.0
		var hh := 24.0 + float((i * 5) % 7) * 6.0
		_static_box(Vector3(sin(a) * r2, hh * 0.5, cos(a) * r2), Vector3(20, hh, 20), Color(0.09, 0.1, 0.13), false)
	for p in spawn_points:
		_static_box(Vector3(p.x, 2.5, p.z), Vector3(0.4, 5.0, 0.4), Color(0.1, 0.1, 0.11), false)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(p.x, 5.2, p.z)
		lamp.light_color = Color(1.0, 0.65, 0.35)
		lamp.light_energy = 2.2
		lamp.omni_range = 20.0
		add_child(lamp)

func _static_box(pos: Vector3, size: Vector3, color: Color, collide: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.94
	mi.material_override = mat
	add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		add_child(body)
		body.global_position = pos
		mi.global_position = pos
	else:
		mi.global_position = pos
	return mi

func start_game() -> void:
	_clear_zombies()
	score = 0
	kills = 0
	cash = 0
	wave = 0
	player.reset_at(spawn_pos)
	hud.hide_menus()
	start_wave(1)

func start_wave(n: int) -> void:
	wave = n
	state = State.PLAYING
	spawned = 0
	alive_count = 0
	spawn_timer = 0.5
	boss_ref = null
	queue = _build_wave(n)
	to_spawn = queue.size()
	player.set_active(true)
	_capture_mouse()
	hud.hide_menus()
	hud.hide_boss()
	hud.show_banner("WAVE %d" % n, "hold the line")
	hud.set_stats(wave, to_spawn, kills, score, cash)
	Sfx.play(self, "wave", -3.0)

func _build_wave(n: int) -> Array:
	var arr: Array = []
	var count := 6 + n * 5
	for i in count:
		var r := randf()
		if n >= 5 and r < 0.08:
			arr.append("brute")
		elif n >= 4 and r < 0.2:
			arr.append("spitter")
		elif n >= 3 and r < 0.5:
			arr.append("runner")
		else:
			arr.append("walker")
	if n % 5 == 0:
		arr.append("boss")
	arr.shuffle()
	return arr

func _process(delta: float) -> void:
	if state == State.PLAYING:
		spawn_timer -= delta
		var max_alive := mini(20 + wave * 3, 60)
		if spawn_timer <= 0.0 and spawned < to_spawn and alive_count < max_alive:
			spawn_timer = maxf(0.14, 0.5 - float(wave) * 0.02)
			_spawn_next()
	if boss_ref != null and is_instance_valid(boss_ref) and not boss_ref.is_dead:
		hud.set_boss(boss_ref.health / maxf(1.0, boss_ref.max_health), "ABOMINATION")
	elif boss_ref != null:
		boss_ref = null
		hud.hide_boss()

func _spawn_next() -> void:
	if queue.is_empty():
		return
	var kind := String(queue.pop_front())
	var p: Vector3 = spawn_points[randi() % spawn_points.size()]
	p += Vector3(randf_range(-3, 3), 0.2, randf_range(-3, 3))
	var z = ZombieScript.new()
	z.configure(kind, self, player, wave)
	add_child(z)
	z.global_position = p
	zombies.append(z)
	alive_count += 1
	spawned += 1
	if kind == "boss":
		boss_ref = z
		hud.set_boss(1.0, "ABOMINATION")
		hud.show_banner("BOSS INCOMING", "abomination on the field")
		Sfx.play(self, "wave", 0.0)
	hud.set_stats(wave, alive_count + (to_spawn - spawned), kills, score, cash)

func on_zombie_killed(z: Node) -> void:
	if not zombies.has(z):
		return
	zombies.erase(z)
	alive_count = maxi(0, alive_count - 1)
	kills += 1
	score += int(z.reward)
	cash += int(z.reward)
	hud.kill_feed("+$%d  %s" % [int(z.reward), String(z.kind).to_upper()])
	if z == boss_ref:
		boss_ref = null
		cash += 100
		hud.hide_boss()
		hud.show_banner("BOSS DOWN", "+$100")
		Sfx.play(self, "wave", -2.0)
	hud.set_stats(wave, alive_count + (to_spawn - spawned), kills, score, cash)
	call_deferred("_check_wave_cleared")

func _check_wave_cleared() -> void:
	if state != State.PLAYING:
		return
	if spawned >= to_spawn and alive_count <= 0:
		_wave_cleared()

func _wave_cleared() -> void:
	state = State.SHOP
	player.set_active(false)
	_release_mouse()
	var bonus := 40 + wave * 15
	cash += bonus
	score += bonus * 5
	hud.show_banner("WAVE %d CLEARED" % wave, "+$%d" % bonus)
	hud.set_stats(wave, 0, kills, score, cash)
	hud.show_shop(cash, _shop_items(), wave)
	Sfx.play(self, "wave", -4.0)

func _shop_items() -> Array:
	var out: Array = []
	for it in SHOP_ITEMS:
		var d: Dictionary = it.duplicate()
		d.enabled = true
		if it.id in ["shotgun", "rifle", "sniper"] and player.owned.has(it.id):
			d.label = String(it.label) + " (OWNED)"
			d.enabled = false
		out.append(d)
	return out

func buy(id: String) -> void:
	var item: Dictionary = {}
	for it in SHOP_ITEMS:
		if it.id == id:
			item = it
	if item.is_empty():
		return
	var cost := int(item.cost)
	if cash < cost:
		hud.toast("NOT ENOUGH CASH")
		return
	match id:
		"medkit":
			player.heal(60.0)
		"armor":
			player.add_armor(50.0)
		"ammo":
			player.refill_all_ammo()
		"nades":
			player.add_grenades(2)
		"shotgun", "rifle", "sniper":
			player.unlock_weapon(id)
		"damage":
			player.damage_mult *= 1.12
		"maxhp":
			player.max_health += 25.0
			player.heal(25.0)
	cash -= cost
	Sfx.play(self, "buy", -4.0)
	hud.toast("PURCHASED")
	hud.show_shop(cash, _shop_items(), wave)

func next_wave() -> void:
	hud.hide_menus()
	start_wave(wave + 1)

func restart() -> void:
	start_game()

func main_menu() -> void:
	_clear_zombies()
	state = State.MENU
	player.set_active(false)
	_release_mouse()
	hud.show_main_menu()
	hud.hide_boss()

func _clear_zombies() -> void:
	for z in zombies:
		if is_instance_valid(z):
			z.queue_free()
	zombies.clear()
	alive_count = 0
	spawned = 0
	to_spawn = 0
	boss_ref = null
	if hud != null:
		hud.hide_boss()

func _pause() -> void:
	if state != State.PLAYING and state != State.SHOP:
		return
	prev_state = state
	state = State.PAUSED
	player.set_active(false)
	_release_mouse()
	hud.show_pause()

func _resume() -> void:
	if state != State.PAUSED:
		return
	state = prev_state
	hud.hide_menus()
	if state == State.PLAYING:
		player.set_active(true)
		_capture_mouse()
	elif state == State.SHOP:
		hud.show_shop(cash, _shop_items(), wave)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if state == State.PLAYING or state == State.SHOP:
			_pause()
		elif state == State.PAUSED:
			_resume()
		get_viewport().set_input_as_handled()

func _on_player_died() -> void:
	state = State.GAME_OVER
	_release_mouse()
	hud.show_gameover(kills, score, wave)
	hud.hide_boss()

func _capture_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _release_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _burst(pos: Vector3, color: Color, amount: int, dir: Vector3, life: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = 45.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.02
	p.scale_amount_max = 0.06
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 0.08, 0.08)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.6
	mesh.material = mat
	p.mesh = mesh
	p.position = pos
	add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.6).timeout.connect(p.queue_free)

func spawn_blood(pos: Vector3, dir: Vector3) -> void:
	_burst(pos, Color(0.55, 0.03, 0.03), 10, -dir + Vector3.UP * 0.4, 0.5)

func spawn_spark(pos: Vector3, normal: Vector3) -> void:
	_burst(pos, Color(1.0, 0.75, 0.3), 6, normal, 0.3)

func spawn_acid(pos: Vector3) -> void:
	_burst(pos, Color(0.35, 1.0, 0.25), 8, Vector3.UP, 0.45)

func spawn_pickup(pos: Vector3, kind: String) -> void:
	var p = PickupScript.new()
	p.kind = kind
	p.position = pos
	add_child(p)

func explode(pos: Vector3) -> void:
	var radius := 7.0
	for z in zombies.duplicate():
		if is_instance_valid(z) and not z.is_dead:
			var d: float = pos.distance_to(z.global_position)
			if d < radius:
				var dmg := 160.0 * (1.0 - d / radius) + 40.0
				z.take_damage(dmg, z.global_position + Vector3.UP * 1.2, false, (z.global_position - pos).normalized())
	if player != null and player.alive:
		var pd: float = pos.distance_to(player.global_position)
		if pd < radius:
			player.take_damage(45.0 * (1.0 - pd / radius) + 10.0)
		player.add_shake(0.4)
	_burst(pos, Color(1.0, 0.6, 0.15), 26, Vector3.UP, 0.7)
	var light := OmniLight3D.new()
	light.position = pos
	light.light_energy = 9.0
	light.omni_range = 12.0
	light.light_color = Color(1.0, 0.6, 0.25)
	add_child(light)
	var tw := create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.4)
	tw.tween_callback(light.queue_free)

func boss_slam(pos: Vector3) -> void:
	_burst(pos + Vector3.UP, Color(0.55, 0.42, 0.3), 18, Vector3.UP, 0.5)
	if player != null:
		player.add_shake(0.35)

func _autotest() -> void:
	start_game()
	await get_tree().create_timer(0.6).timeout
	var z = ZombieScript.new()
	z.configure("walker", self, player, 1)
	add_child(z)
	z.global_position = player.global_position + Vector3(0, 0, -4)
	zombies.append(z)
	alive_count += 1
	await get_tree().create_timer(0.2).timeout
	for i in 3:
		player.try_fire()
		await get_tree().create_timer(0.1).timeout
	explode(player.global_position + Vector3(1.5, 0, 0))
	spawn_pickup(player.global_position + Vector3(0, 0.5, -0.5), "ammo")
	await get_tree().create_timer(0.3).timeout
	cash = 5000
	for it in SHOP_ITEMS:
		buy(String(it.id))
	await get_tree().create_timer(0.2).timeout
	_clear_zombies()
	start_wave(5)
	await get_tree().create_timer(0.4).timeout
	var boss = ZombieScript.new()
	boss.configure("boss", self, player, 8)
	add_child(boss)
	boss.global_position = player.global_position + Vector3(0, 0, -8)
	zombies.append(boss)
	alive_count += 1
	boss_ref = boss
	await get_tree().create_timer(0.3).timeout
	boss.take_damage(100.0, boss.global_position + Vector3.UP * 2.0, false, Vector3.FORWARD)
	player.take_damage(10.0)
	player.heal(20.0)
	_pause()
	_resume()
	await get_tree().create_timer(0.3).timeout
	print("AUTOTEST OK kills=", kills, " zombies=", zombies.size(), " state=", state, " cash=", cash)
	get_tree().quit()
