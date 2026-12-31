class_name GroundMark
extends Decal
## A round mark on the ground. It is projected, so that it lies on slopes, steps and floors
## alike, and only ground and buildings take it, never grass or anyone standing there.

## The render layer of everything that can be marked.
const RECEIVERS: int = 1 << 1
## How far up and down the mark reaches, as a share of its radius.
const DEPTH: float = 0.9
const TEXTURE_SIZE: int = 256

static var _warning: ImageTexture
static var _patch: ImageTexture

var _color: Color
var _glow: float


## A clear ring with a faint middle: here something is about to land.
static func create_warning(radius: float, color: Color) -> GroundMark:
	if not _warning:
		_warning = _paint(func(share: float, _angle: Vector2) -> float:
			var ring := smoothstep(0.86, 0.93, share) * smoothstep(1.0, 0.97, share)
			return maxf(ring, 0.45 * smoothstep(0.98, 0.9, share)))
	return _create(_warning, radius, color, 1.1)


## Ground that something has soaked into, with an uneven edge.
static func create_patch(radius: float, color: Color, glow: float) -> GroundMark:
	if not _patch:
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 1.6
		_patch = _paint(func(share: float, at: Vector2) -> float:
			var edge := 0.93 + 0.12 * noise.get_noise_2dv(at * 1.7)
			return smoothstep(edge, edge - 0.13, share) * (0.78 + 0.35 * noise.get_noise_2dv(at * 3.0 + Vector2(9, 4))))
	return _create(_patch, radius, color, glow)


## How plainly the mark shows, from 0 to 1.
func set_strength(strength: float) -> void:
	modulate = Color(_color, strength)
	# The glow does not follow the colour's alpha.
	emission_energy = _glow * strength


static func _create(texture: ImageTexture, radius: float, color: Color, glow: float) -> GroundMark:
	var mark := GroundMark.new()
	mark._color = color
	mark._glow = glow
	mark.texture_albedo = texture
	mark.texture_emission = texture
	mark.size = Vector3(radius * 2.0, maxf(radius * DEPTH * 2.0, 2.0), radius * 2.0)
	mark.cull_mask = RECEIVERS
	mark.upper_fade = 0.05
	mark.lower_fade = 0.05
	mark.set_strength(0.0)
	return mark


## `get_cover` gives the strength at a share of the radius, and the place from -1 to 1.
static func _paint(get_cover: Callable) -> ImageTexture:
	var image := Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / TEXTURE_SIZE * 2.0 - Vector2.ONE
			var cover := clampf(get_cover.call(at.length(), at), 0.0, 1.0) if at.length() < 1.0 else 0.0
			# Dark where there is nothing, because the glow is read from the same picture.
			image.set_pixel(x, y, Color(cover, cover, cover, cover))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
