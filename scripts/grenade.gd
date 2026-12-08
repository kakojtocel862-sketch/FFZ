extends RigidBody3D
class_name Grenade

const Sfx = preload("res://scripts/sfx.gd")

var game: Node = null
var fuse := 3.0
var exploded := false
var blink_t := 0.0
var mat: StandardMaterial3D
var light: OmniLight3D

func _ready() -> void:
	collision_layer = 16
	collision_mask = 1
	mass = 0.6
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.4
	pm.friction = 0.8
	physics_material_override = pm
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.13
	col.shape = sphere
	add_child(col)
	mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.22, 0.12)
	mat.metallic = 0.4
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.13
	mesh.height = 0.26
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.3, 0.15)
	light.light_energy = 0.0
	light.omni_range = 2.0
	add_child(light)

func _process(delta: float) -> void:
	if exploded:
		return
	fuse -= delta
	blink_t += delta
	if blink_t > 0.12:
		blink_t = 0.0
		light.light_energy = 2.0 - light.light_energy
		mat.emission_enabled = light.light_energy > 0.5
		mat.emission = Color(1.0, 0.2, 0.1)
	if fuse <= 0.0:
		_explode()

func _explode() -> void:
	exploded = true
	if game != null:
		game.explode(global_position)
	Sfx.play(self, "explosion", 2.0)
	queue_free()
