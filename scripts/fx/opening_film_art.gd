extends Node
## Opening-only film treatment; install after the player has started.
## The current player has no visual API: the adapter below touches only its visual fields.
const FONT_SC := preload("res://assets/fonts/IMFellEnglishSC-Regular.ttf")
const FONT_BODY := preload("res://assets/fonts/IMFellEnglish-Regular.ttf")
const GRADE_SHADER := '''shader_type canvas_item;
render_mode unshaded;
uniform sampler2D source_screen : hint_screen_texture, filter_linear;
uniform vec3 tint : source_color = vec3(0.94,0.97,1.0);
uniform float strength = 0.14;
uniform float vignette = 0.16;
void fragment() {
 vec3 source = texture(source_screen, SCREEN_UV).rgb;
 float lum = dot(source, vec3(0.2126,0.7152,0.0722));
 vec3 graded = mix(source, source * tint + vec3(lum * 0.012), strength);
 vec2 p = (SCREEN_UV - vec2(0.5)) * vec2(1.05, 1.0);
 float edge = smoothstep(0.23, 0.77, length(p));
 COLOR = vec4(graded * (1.0 - vignette * edge), 1.0);
}'''
const BACKING_SHADER := '''shader_type canvas_item;
render_mode unshaded;
void fragment() {
 float top = smoothstep(0.0, 0.58, UV.y);
 float sides = smoothstep(0.0, 0.16, UV.x) * smoothstep(0.0, 0.16, 1.0-UV.x);
 COLOR = vec4(0.014,0.015,0.017,0.68 * top * sides);
}'''
var player: Node
var stage: Node3D
var grade: CanvasLayer
var panel: ColorRect
var title_rule: ColorRect
var grade_material: ShaderMaterial
var original_marks: Array = []
var _styles: Array[Dictionary] = []

static func install(on_stage: Node3D, scene_player: Node) -> Node:
 if not is_instance_valid(on_stage) or not is_instance_valid(scene_player): return null
 var old := on_stage.get_node_or_null("OpeningFilm")
 if old: return old
 var film: Node = load("res://scripts/fx/opening_film_art.gd").new()
 film.name = "OpeningFilm"
 on_stage.add_child(film)
 film._attach(on_stage, scene_player)
 return film

func _attach(on_stage: Node3D, scene_player: Node) -> void:
 stage = on_stage
 player = scene_player
 player.shot_started.connect(_shot)
 _build_grade()
 _style_text()
 _shot(int(player.index))

func _build_grade() -> void:
 grade = CanvasLayer.new()
 grade.name = "OpeningFilmGrade"
 grade.layer = 89
 add_child(grade)
 var rect := ColorRect.new()
 rect.name = "CinematicGrade"
 rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var shader := Shader.new()
 shader.code = GRADE_SHADER
 grade_material = ShaderMaterial.new()
 grade_material.shader = shader
 rect.material = grade_material
 grade.add_child(rect)

func _save_label(label: Label) -> void:
 _styles.append({"node":label, "font":label.get_theme_font("font"), "size":label.get_theme_font_size("font_size"), "color":label.get_theme_color("font_color"), "shadow":label.get_theme_color("font_shadow_color"), "outline":label.get_theme_constant("shadow_outline_size"), "font_override":label.has_theme_font_override("font"), "size_override":label.has_theme_font_size_override("font_size"), "color_override":label.has_theme_color_override("font_color"), "shadow_override":label.has_theme_color_override("font_shadow_color"), "outline_override":label.has_theme_constant_override("shadow_outline_size")})

func _style_text() -> void:
 var words: Label = player.get("_words")
 var speaker: Label = player.get("_speaker")
 var middle: Label = player.get("_middle")
 var big: Label = player.get("_big")
 for label in [words,speaker,middle,big]: _save_label(label)
 words.add_theme_font_override("font", FONT_BODY)
 words.add_theme_font_size_override("font_size", 30)
 words.add_theme_color_override("font_color", Color("e8dec6"))
 words.add_theme_color_override("font_shadow_color", Color(0,0,0,0.88))
 words.add_theme_constant_override("shadow_outline_size", 5)
 speaker.add_theme_font_override("font", FONT_SC)
 speaker.add_theme_font_size_override("font_size", 19)
 speaker.add_theme_color_override("font_color", Color("c9aa70"))
 middle.add_theme_font_override("font", FONT_SC)
 middle.add_theme_font_size_override("font_size", 39)
 middle.add_theme_color_override("font_color", Color("dcd0b7"))
 big.add_theme_font_override("font", FONT_SC)
 big.add_theme_font_size_override("font_size", 84)
 big.add_theme_color_override("font_color", Color("e2d5bc"))
 var root: Control = words.get_parent().get_parent()
 panel = ColorRect.new()
 panel.name = "OpeningSubtitleShade"
 panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
 panel.offset_left = 120
 panel.offset_right = -120
 panel.offset_top = -250
 panel.offset_bottom = -84
 panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var shader := Shader.new()
 shader.code = BACKING_SHADER
 var material := ShaderMaterial.new()
 material.shader = shader
 panel.material = material
 root.add_child(panel)
 root.move_child(panel, player.get("_words_box").get_index())
 title_rule = ColorRect.new()
 title_rule.name = "OpeningTitleRule"
 title_rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 title_rule.offset_left = -52
 title_rule.offset_right = 52
 title_rule.offset_top = 53
 title_rule.offset_bottom = 55
 title_rule.color = Color("8d754d")
 title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
 root.add_child(title_rule)

func _shot(index: int) -> void:
 if not is_instance_valid(player): return
 # Signal fires after the player resolves the mark and before it updates the camera.
 # This is a temporary adapter until the scene player exposes a per-shot mark hook.
 if index == 3:
  original_marks = player.get("_cam_marks").duplicate(true)
  player.set("_cam_marks", [
   [Vector3(60.0,2.5,57.0), Vector3(63.5,1.0,55.8), 52.0],
   [Vector3(60.0,2.5,58.8), Vector3(64.8,1.05,58.7), 48.0]])
 if grade_material:
  var day := index in [7,8,9]
  grade_material.set_shader_parameter("tint", Color("e5ded2") if day else Color("a8c0ce"))
  grade_material.set_shader_parameter("strength", 0.12 if day else 0.18)
  grade_material.set_shader_parameter("vignette", 0.13 if day else 0.17)
 if panel: panel.visible = index not in [0,7,11]
 if title_rule: title_rule.visible = index in [0,7,11]

func _process(_delta: float) -> void:
 if not is_instance_valid(player): return
 if panel: panel.modulate.a = (player.get("_words_box") as Control).modulate.a
 if title_rule:
  var label: Label = player.get("_big") if int(player.index) == 11 else player.get("_middle")
  title_rule.modulate.a = label.modulate.a

func _exit_tree() -> void:
 if is_instance_valid(player):
  if player.shot_started.is_connected(_shot): player.shot_started.disconnect(_shot)
  if int(player.index) == 3 and not original_marks.is_empty(): player.set("_cam_marks", original_marks)
 for record in _styles:
  var label: Label = record.node
  if not is_instance_valid(label): continue
  if record.font_override: label.add_theme_font_override("font", record.font)
  else: label.remove_theme_font_override("font")
  if record.size_override: label.add_theme_font_size_override("font_size", record.size)
  else: label.remove_theme_font_size_override("font_size")
  if record.color_override: label.add_theme_color_override("font_color", record.color)
  else: label.remove_theme_color_override("font_color")
  if record.shadow_override: label.add_theme_color_override("font_shadow_color", record.shadow)
  else: label.remove_theme_color_override("font_shadow_color")
  if record.outline_override: label.add_theme_constant_override("shadow_outline_size", record.outline)
  else: label.remove_theme_constant_override("shadow_outline_size")
 if is_instance_valid(panel): panel.queue_free()
 if is_instance_valid(title_rule): title_rule.queue_free()
