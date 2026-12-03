extends CanvasLayer
## 三张关注卡片（只在网页版出现），点名字去那位作者的 B 站主页。
## - 片尾：「感谢游玩」+ 已达成几个结局 + 这条线的作者 + 全部作者，配了的话再加投票入口
##   （Toy.VOTE_OPUS_ID）和作者们的其他作品（Toy.OTHER_TOYS）。点别的地方（或按空格）继续。
## - 开局前：第一次进游戏弹一次「喜欢的话，可以关注一下我们」，直接点别处就跳过，之后不再弹。
## - 第二条线前：打完一条线、第一次去玩另一条线时弹（每次打开游戏最多一次，已经关注了就不弹）。两页：
##   1. 正中一个大按钮「去关注本2兔」：跳到上传者（Toy.UPLOADER）主页，回来后自动确认关注；
##   2. 确认关注了（或者点过「去关注」又点了「继续」：手机浏览器里查不到关注状态），换成「本期视频的参与者」：
##      另外三位作者的名字，点了去各自主页，底下「继续游戏」。
##   第一页右下角有「先不了，直接玩」，第二页有「继续游戏」。点别处不会关掉，但随时能跳过（Esc 也行）。
## 都不锁内容：Toy 规定不得以锁死基础功能为条件提供附加体验，违反会下架。
## 用法：await ThanksCard.show_on(self, "ben")    await ThanksCard.show_follow_prompt(self)
##       await ThanksCard.show_second_route_prompt(self, "mumu")
## 不在网页上就直接返回。

signal closed

const AuthorLinks := preload("res://Stories/Shared/Web/author_links.gd")
const PIXEL_FONT := preload("res://Assets/Theme/像素字体.ttf")
const Sfx := preload("res://Stories/Phases/Shared/retro_sfx.gd")
const TITLE_COLOR := Color(1.0, 0.93, 0.6)
const DIM := Color(0.5, 0.5, 0.56)
const LINK := Color(0.85, 0.85, 0.9)
const HOVER := Color(1.0, 0.93, 0.6)
## 两条线各自的结局（SaveData.ENDINGS 里的），用来判断「打完了一条线」
const ROUTE_ENDINGS := {"ben": ["ben_love", "ben_tragedy"], "mumu": ["mumu"]}
## 关注卡片上点了「去关注」以后，每隔这么多秒问一次关注了没
const RECHECK_EVERY := 2.0

## 这次打开游戏已经弹过「第二条线」那张了
static var _second_prompted := false

## 片尾卡片是哪条线的（Toy.ROUTE_AUTHORS 的键）；空 = 开局前那张
var route := ""
var opening := false
## 第二条线前那张
var second := false

var _root: Control
var _links: Array[CanvasLayer] = []
var _ready_for_input := false
var _done := false
## 文字、按钮加在这里面；第二条线那张翻页时整个换掉
var _holder: Control
var _buttons: Array[Dictionary] = []   # {node: Control, label: Label, action: Callable, color: Color}
var _hover: Dictionary = {}
# 第二条线那张
var _follow_label: Label
var _skip_label: Label
var _status: Label
var _asked_follow := false
## 第二条线那张翻到了「本期视频的参与者」
var _crew := false
var _recheck := 0.0


static func show_on(host: Node, route_id: String) -> void:
	if not Toy.is_web():
		return
	var card = load("res://Stories/Shared/Web/thanks_card.gd").new()
	card.route = route_id
	host.add_child(card)
	await card.closed


## 第一次进游戏时弹一次；弹过就记在存档里
static func show_follow_prompt(host: Node) -> void:
	if not Toy.is_web() or SaveData.follow_prompted:
		return
	SaveData.set_follow_prompted()
	var card = load("res://Stories/Shared/Web/thanks_card.gd").new()
	card.opening = true
	host.add_child(card)
	await card.closed


## 要开始 route_id 这条线了：要是这条线还没打完过、另一条线打完过（也就是「玩第二个版本」），
## 而且玩家还没关注，就弹一张关注卡片。每次打开游戏最多弹一次。
static func show_second_route_prompt(host: Node, route_id: String) -> void:
	if not Toy.is_web() or _second_prompted or Toy.following:
		return
	if _route_done(route_id) or not _other_route_done(route_id):
		return
	_second_prompted = true
	var card = load("res://Stories/Shared/Web/thanks_card.gd").new()
	card.second = true
	card.route = route_id
	host.add_child(card)
	await card.closed


static func _route_done(route_id: String) -> bool:
	for id in ROUTE_ENDINGS.get(route_id, []):
		if SaveData.has_ending(id):
			return true
	return false


static func _other_route_done(route_id: String) -> bool:
	for other in ROUTE_ENDINGS:
		if other != route_id and _route_done(other):
			return true
	return false


func _ready() -> void:
	layer = 70
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_holder = _root
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.045)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	if second:
		_build_second()
	elif opening:
		_build_opening()
	else:
		_build_ending()

	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.6)
	await tw.finished
	_ready_for_input = true


func _build_opening() -> void:
	var title := _label("喜欢的话，可以关注一下我们", 104.0, 22, TITLE_COLOR)
	title.add_theme_constant_override("outline_size", 5)
	_label("这个游戏是四个人一起做的", 148.0, 13, DIM)
	_add_links(196.0, 18, "-", [])
	_label("点名字去主页  ·  关不关注都能玩", 236.0, 12, DIM)
	_label("点其他地方开始" if TouchPad.active else "点其他地方 / 空格 开始", 318.0, 13, DIM)


func _build_ending() -> void:
	var title := _label("感谢游玩", 92.0, 30, TITLE_COLOR)
	title.add_theme_constant_override("outline_size", 5)
	var got := "已达成结局 %d / %d" % [SaveData.endings.size(), SaveData.ENDINGS.size()]
	_label(got, 138.0, 13, DIM)
	if Toy.ROUTE_AUTHORS.has(route):
		_add_links(186.0, 16, "这条线的作者：", Toy.ROUTE_AUTHORS[route], false)
	_add_links(226.0, 13, "", [])
	if Toy.has_vote():
		_link_row(258.0, 13, [["投票：你更喜欢哪条线？", null], ["去投票 ›", Toy.open_vote]])
	if not Toy.OTHER_TOYS.is_empty():
		var parts: Array = [["作者们的其他作品：", null]]
		for i in Toy.OTHER_TOYS.size():
			var toy: Dictionary = Toy.OTHER_TOYS[i]
			if i > 0:
				parts.append(["  ·  ", null])
			parts.append([str(toy.title), Toy.open_toy.bind(str(toy.slug))])
		_link_row(282.0, 13, parts)
	_label("点其他地方继续" if TouchPad.active else "点其他地方 / 空格 继续", 318.0, 12, DIM)


func _build_second() -> void:
	_holder = _new_page()
	var title := _label("要去另一条线了", 70.0, 22, TITLE_COLOR)
	title.add_theme_constant_override("outline_size", 5)
	_label("另一条线是另外两位作者的故事", 108.0, 13, DIM)
	_label("喜欢的话，关注一下%s再继续吧" % Toy.UPLOADER, 128.0, 13, DIM)
	_follow_label = _big_button("去关注" + Toy.UPLOADER, Rect2(200.0, 166.0, 240.0, 42.0), _on_follow)
	_status = _label("也可以点下面那条栏里的「关注」" if Toy.in_app() else "", 226.0, 12, DIM)
	_skip_label = _corner_button("先不了，直接玩 ›", Rect2(440.0, 318.0, 190.0, 24.0), _on_continue)
	# 进来时可能已经关注了（关注状态在选线界面就问过了，这里再问一次，最新的为准）
	Toy.relation_changed.connect(_on_relation)
	Toy.ask_relation()


## 第二页：本期视频的参与者（除了上传者以外的三位）
func _build_crew() -> void:
	_crew = true
	_clear_page()
	_holder = _new_page()
	var title := _label("谢谢关注！" if Toy.following else "本期视频的参与者", 70.0, 22, TITLE_COLOR)
	title.add_theme_constant_override("outline_size", 5)
	if Toy.following:
		_label("本期视频的参与者", 112.0, 14, DIM)
	var others: Array = []
	for author in Toy.AUTHORS:
		if author != Toy.UPLOADER:
			others.append(author)
	_add_links(150.0, 20, "-", others, false)
	_label("点名字去主页，喜欢的话也关注一下他们", 190.0, 12, DIM)
	_big_button("继续游戏", Rect2(240.0, 236.0, 160.0, 38.0), _close)
	_holder.modulate.a = 0.0
	create_tween().tween_property(_holder, "modulate:a", 1.0, 0.4)


func _new_page() -> Control:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(page)
	return page


func _clear_page() -> void:
	_set_hover({})
	_buttons.clear()
	for links in _links:
		links.queue_free()
	_links.clear()
	if _holder != _root:
		_holder.queue_free()


func _on_follow() -> void:
	Toy.open_author_page()
	_asked_follow = true
	_recheck = RECHECK_EVERY
	_follow_label.text = "关注好了就回来"
	_status.text = "关注以后回到这里会自动继续"
	_skip_label.text = "继续 ›"


## 右下角那个：没点过「去关注」就是直接开始；点过了（可能查不到关注状态）就先翻到参与者那页
func _on_continue() -> void:
	if _asked_follow and not _crew:
		_build_crew()
	else:
		_close()


func _on_relation() -> void:
	if _done or _crew or not Toy.following:
		return
	Sfx.play(self, Sfx.blip(660.0, 1320.0, 0.25, 0.4), -6.0)
	_build_crew()


func _process(delta: float) -> void:
	if not second or not _asked_follow or _crew or _done:
		return
	_recheck -= delta
	if _recheck <= 0.0:
		_recheck = RECHECK_EVERY
		Toy.ask_relation()


func _add_links(y: float, size: int, prefix: String, only: Array, video := true) -> void:
	var links := AuthorLinks.new()
	links.y = y
	links.font_size = size
	links.prefix = prefix
	links.only = only
	links.show_video = video
	links.layer = layer + 1
	add_child(links)
	_links.append(links)


## 一行居中的字，parts 每项 [文字, 点了干什么（null = 只是字）]
func _link_row(y: float, size: int, parts: Array) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(0.0, y)
	row.size = Vector2(640.0, size + 10.0)
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(row)
	for part: Array in parts:
		var lbl := _styled(str(part[0]), size, DIM if typeof(part[1]) == TYPE_NIL else LINK)
		row.add_child(lbl)
		if typeof(part[1]) != TYPE_NIL:
			_buttons.append({node = lbl, label = lbl, action = part[1], color = LINK})


## 正中的大按钮：暖黄边框的框里一行字
func _big_button(text: String, rect: Rect2, action: Callable) -> Label:
	var box := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.13, 0.06)
	sb.border_color = TITLE_COLOR
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	box.add_theme_stylebox_override("panel", sb)
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(box)
	var lbl := _styled(text, 18, TITLE_COLOR)
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(lbl)
	_buttons.append({node = box, label = lbl, action = action, color = TITLE_COLOR})
	return lbl


## 角落里的小字按钮（右对齐）
func _corner_button(text: String, rect: Rect2, action: Callable) -> Label:
	var lbl := _styled(text, 12, DIM)
	lbl.position = rect.position
	lbl.size = rect.size
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_holder.add_child(lbl)
	_buttons.append({node = lbl, label = lbl, action = action, color = DIM})
	return lbl


func _styled(text: String, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


## 指着哪个按钮（四周放宽几像素，手指粗）
func _button_at(pos: Vector2) -> Dictionary:
	for b: Dictionary in _buttons:
		var node: Control = b.node
		if node.is_visible_in_tree() and node.get_global_rect().grow(6.0).has_point(pos):
			return b
	return {}


func _set_hover(b: Dictionary) -> void:
	if b == _hover:
		return
	if not _hover.is_empty():
		_hover.label.add_theme_color_override("font_color", _hover.color)
	_hover = b
	if not _hover.is_empty():
		_hover.label.add_theme_color_override("font_color", Color.WHITE if _hover.color == TITLE_COLOR else HOVER)


## 卡片自己的按钮先处理（点击判定用事件自己的坐标：触屏转来的点击，鼠标位置不一定跟上了）
func _input(event: InputEvent) -> void:
	if not _ready_for_input or _done or _buttons.is_empty():
		return
	if event is InputEventMouseMotion:
		_set_hover(_button_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var b := _button_at(event.position)
		if b.is_empty():
			return
		get_viewport().set_input_as_handled()
		Sfx.play(self, Sfx.blip(880.0, 1320.0, 0.12, 0.4), -6.0)
		var action: Callable = b.action
		action.call()


func _label(text: String, y: float, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.position = Vector2(0.0, y)
	lbl.size = Vector2(640.0, size + 12.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(lbl)
	return lbl


## 名字那几行自己先处理点击（它们在更上层、先收到）；落到这里的点击就是「点别的地方」
func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input or _done:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	if second:
		# 这张点别处不关：回车 / 空格 = 去关注，Esc = 先不了
		if key and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			if _crew:
				_close()
			elif _asked_follow:
				_on_continue()
			else:
				_on_follow()
		elif key and event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close()
		return
	var go: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (key and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE])
	if not go:
		return
	get_viewport().set_input_as_handled()
	_close()


func _close() -> void:
	if _done:
		return
	_done = true
	for links in _links:
		links.visible = false
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.5)
	await tw.finished
	closed.emit()
	queue_free()
