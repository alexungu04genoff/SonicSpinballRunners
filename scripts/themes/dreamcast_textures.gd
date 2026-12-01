extends RefCounted
## Small original albedos, sharing the existing material layouts and response maps.
const ROOT := "res://assets/textures/dreamcast/"
const SOURCE_ROOT := "res://assets/textures/"
static var textures: Dictionary = {}

static func texture(source_path: String) -> Texture2D:
 var candidate := ROOT + source_path.trim_prefix(SOURCE_ROOT)
 var path := candidate if ResourceLoader.exists(candidate) or FileAccess.file_exists(candidate) else source_path
 if not textures.has(path):
  if OS.has_feature("editor"):
   # Source authoring sees current pixels without an editor import round trip.
   var image := Image.load_from_file(ProjectSettings.globalize_path(path))
   if image == null or image.is_empty(): return null
   image.generate_mipmaps()
   textures[path] = ImageTexture.create_from_image(image)
  else:
   textures[path] = load(path)
 return textures[path]

static func detail(material: StandardMaterial3D, kind: String) -> void:
 if material.emission_enabled or material.albedo_texture != null: return
 material.albedo_texture = texture(SOURCE_ROOT + "shared/" + kind + ".png")
 material.uv1_triplanar = true
 material.uv1_triplanar_sharpness = 8.0
 material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
