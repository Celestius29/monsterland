class_name WeaponTrail
extends MeshInstance3D
## The blur that a fast weapon leaves in the air: a thin band between the places its edge
## was in the last moments, which fades within a few frames.

const LIFE: float = 0.12
## Only the outer part of the weapon is fast enough to blur.
const INNER: float = 0.45
## Steps between two looks, so that a swing reads as a curve.
const SMOOTHING: int = 4
const TINT := Color(0.86, 0.89, 0.92)

## How strongly it shows, for a light blow.
var strength: float = 0.20

var _mesh := ImmediateMesh.new()
var _inner: PackedVector3Array
var _outer: PackedVector3Array
var _ages: PackedFloat32Array


func _init() -> void:
	mesh = _mesh
	top_level = true
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = TINT
	material.disable_fog = true
	material_override = material


## Looks at the weapon once more. `is_fast` while it strikes.
func follow(edge: Array[Vector3], is_fast: bool, delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] > LIFE:
		_ages.remove_at(0)
		_inner.remove_at(0)
		_outer.remove_at(0)
	if is_fast:
		_inner.append(edge[0].lerp(edge[1], INNER))
		_outer.append(edge[1])
		_ages.append(0.0)
	_draw()


func _draw() -> void:
	_mesh.clear_surfaces()
	if _ages.size() < 2:
		return
	global_transform = Transform3D.IDENTITY
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _ages.size() - 1:
		for step in SMOOTHING + (1 if i == _ages.size() - 2 else 0):
			var share := float(step) / SMOOTHING
			var shown := strength * (1.0 - clampf(lerpf(_ages[i], _ages[i + 1], share) / LIFE, 0.0, 1.0))
			_mesh.surface_set_color(Color(1.0, 1.0, 1.0, 0.0))
			_mesh.surface_add_vertex(_curve(_inner, i, share))
			_mesh.surface_set_color(Color(1.0, 1.0, 1.0, shown))
			_mesh.surface_add_vertex(_curve(_outer, i, share))
	_mesh.surface_end()


static func _curve(points: PackedVector3Array, i: int, share: float) -> Vector3:
	var before := points[maxi(i - 1, 0)]
	var after := points[mini(i + 2, points.size() - 1)]
	return points[i].cubic_interpolate(points[i + 1], before, after, share)
