extends Node
## 整合版的入口：选走哪条线。直接复用标题菜单的样子，选完切到那条线自己的 game 场景。
## 两条线打完都会通过 Session.back_to_route_select() 回到这里。
##
## 网页版（B 站 Toy）多几样：第一次进来先弹一次关注卡片（可以直接跳过）；
## 打完一条线、去玩另一条线时再弹一次关注卡片（还没关注才弹，也可以跳过，见 thanks_card.gd）；
## 最底下一行感谢语 + 作者们的主页链接；
## 左上角版本号（玩家反馈时好对版本）；右上角「画质：标准 / 流畅」，点一下切换，立即生效；
## 能全屏的地方（不在 B 站 App 里、不是 iPhone Safari），画质左边再有一个「全屏 / 退出全屏」。

const TitleMenu := preload("res://Stories/Shared/Title/title_menu.gd")
const AuthorLinks := preload("res://Stories/Shared/Web/author_links.gd")
const ThanksCard := preload("res://Stories/Shared/Web/thanks_card.gd")
const Sfx := preload("res://Stories/Phases/Shared/retro_sfx.gd")
const PIXEL_FONT := preload("res://Assets/Theme/像素字体.ttf")
const DIM := Color(0.36, 0.36, 0.42)
const HOVER := Color(1.0, 0.93, 0.6)

## 顺序和下面 ROUTE_SCENES 一一对应
const ROUTE_NAMES: Array[String] = ["本2兔 × 罗马特", "木木 × 小高星"]
const ROUTE_SCENES: Array[String] = [
	"res://Stories/Bentootoo/game.tscn",
	"res://Stories/Shared/game.tscn",
]
## 和 ThanksCard.ROUTE_ENDINGS、Toy.ROUTE_AUTHORS 的键一样
const ROUTE_IDS: Array[String] = ["ben", "mumu"]

var _corner: CanvasLayer
var _links: CanvasLayer
var _quality: Label
var _fullscreen: Label
var _fullscreen_on := false


func _ready() -> void:
	await ThanksCard.show_follow_prompt(self)
	if Toy.is_web():
		_build_corners()
		_links = AuthorLinks.new()
		add_child(_links)
	var menu := TitleMenu.new()
	menu.game_title = "Story Jam"
	menu.subtitle = "选 择 故 事"
	menu.options = ROUTE_NAMES
	# 底下不写每条线讲什么，免得剧透，只留按键说明
	menu.option_hints = []
	menu.locked_from = ROUTE_NAMES.size()
	menu.can_go_back = false
	add_child(menu)
	var route: int = await menu.mode_chosen
	# 关注卡片盖在上面时，底下这行链接和右上角的画质别被点到
	_quality = null
	_fullscreen = null
	for layer_node: CanvasLayer in [_corner, _links]:
		if layer_node != null:
			layer_node.visible = false
	await ThanksCard.show_second_route_prompt(self, ROUTE_IDS[route])
	get_tree().change_scene_to_file(ROUTE_SCENES[route])


func _build_corners() -> void:
	_corner = CanvasLayer.new()
	_corner.layer = 61
	add_child(_corner)
	var version := _corner_label(Toy.version(), 8.0, HORIZONTAL_ALIGNMENT_LEFT)
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quality = _corner_label("", 432.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if Toy.can_fullscreen():
		_fullscreen = _corner_label("", 432.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_refresh_quality()


func _corner_label(text: String, x: float, align: HorizontalAlignment) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", DIM)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.position = Vector2(x, 6.0)
	lbl.size = Vector2(200.0, 22.0)
	lbl.horizontal_alignment = align
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner.add_child(lbl)
	return lbl


func _refresh_quality() -> void:
	_quality.text = "画质：" + ("流畅" if Toy.smooth else "标准")
	_refresh_fullscreen()


## 「全屏」右对齐，紧挨在画质左边
func _refresh_fullscreen() -> void:
	if _fullscreen == null:
		return
	_fullscreen_on = Toy.is_fullscreen()
	_fullscreen.text = "退出全屏" if _fullscreen_on else "全屏"
	_fullscreen.position.x = _quality.position.x - _text_width(_quality) - 16.0


func _process(_delta: float) -> void:
	# 玩家也可能用返回键 / Esc 自己退出全屏：跟着变
	if _fullscreen != null and Toy.is_fullscreen() != _fullscreen_on:
		_refresh_fullscreen()


func _text_width(lbl: Label) -> float:
	return PIXEL_FONT.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x


## 只认字本身那一块（右对齐，框比字宽），四周放宽一点给手指
func _hit(lbl: Label) -> Rect2:
	var w := _text_width(lbl)
	return Rect2(lbl.position + Vector2(lbl.size.x - w, 0.0), Vector2(w, lbl.size.y)).grow(8.0)


func _input(event: InputEvent) -> void:
	if _quality == null:
		return
	for lbl: Label in [_quality, _fullscreen]:
		if lbl == null:
			continue
		var hit := _hit(lbl)
		if event is InputEventMouseMotion:
			lbl.add_theme_color_override("font_color", HOVER if hit.has_point(event.position) else DIM)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and hit.has_point(event.position):
			get_viewport().set_input_as_handled()
			Sfx.play(self, Sfx.blip(600.0, 900.0, 0.06, 0.3), -8.0)
			if lbl == _quality:
				SaveData.set_smooth(not Toy.smooth)
				_refresh_quality()
			else:
				Toy.toggle_fullscreen()
			return
