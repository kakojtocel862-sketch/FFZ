extends Area3D
class_name Pickup

const Sfx = preload("res://scripts/sfx.gd")

var kind := "ammo"
var amount := 30
var base_y := 0.0
var t := 0.0
var base_color := Color(0.9, 0.75, 0.2)

func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitoring = true
	base_y = position.y
	match kind:
		"health":
			amount = 30
			base_color = Color(0.2, 0.9, 0.35)
		"ammo":
			amount = 45
			base_color = Color(0.95, 0.75, 0.2)
		"grenade":
			amount = 1
			base_color = Color(0.35, 0.55, 0.3)
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.7
	col.shape = sphere
	add_child(col)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.emission_enabled = true
	mat.emission = base_color
	mat.emission_energy_multiplier = 0.6
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.4, 0.4, 0.4)
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = base_color
	light.light_energy = 1.2
	light.omni_range = 3.0
	add_child(light)
	body_entered.connect(_on_body)
	set_process(true)

func _process(delta: float) -> void:
	t += delta
	rotation.y += delta * 2.0
	position.y = base_y + sin(t * 3.0) * 0.12

func _on_body(body: Node) -> void:
	if body == null or not body.has_method("pickup"):
		return
	if body.pickup(kind, amount):
		set_deferred("monitoring", false)
		Sfx.play(self, "pickup", -3.0)
		queue_free()
